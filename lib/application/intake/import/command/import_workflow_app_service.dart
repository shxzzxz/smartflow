import 'package:logging/logging.dart';

import '../../../shared/transaction_runner.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/id/id_generator.dart';
import '../../../../core/money/currency.dart';
import '../../../../domain/intake/import/import_error_code.dart';
import '../../../../domain/intake/import/import_models.dart';
import '../../../../domain/intake/import/import_persistence_models.dart';
import '../../../../domain/intake/import/port/import_batch_repository.dart';
import '../../../../domain/intake/import/port/import_ledger_port.dart';
import '../../../../domain/intake/import/port/import_mapping_repository.dart';
import '../../../../domain/intake/import/service/import_target_compatibility.dart';
import '../../../../domain/intake/rules/recognition_rule.dart';
import '../../../../domain/intake/rules/recognition_rule_catalog.dart';
import '../../../../domain/intake/rules/recognition_rule_target.dart';
import '../../../../domain/intake/rules/recognition_target_resolution.dart';
import '../import_workflow_models.dart';
import 'import_account_creation_defaults.dart';

final _logger = Logger('application.intake.import');

abstract interface class ImportWorkflowAppService {
  Future<ImportPlanReview> review(
    ImportParseResult plan, {
    Map<ImportMappingKey, String> temporaryMappings = const {},
    Map<ImportMappingKey, ImportMappingCreation> plannedCreations = const {},
    Map<int, Map<ImportMappingKey, String>> groupMappingOverrides = const {},
  });

  Future<ImportCommitResult> commit(ImportCommitCommand command);

  Future<List<ImportBatch>> listBatches({ImportSource? source});

  Future<List<ImportBatchItem>> findBatchItems(String batchId);

  Future<ImportBatch> revertBatch(String batchId, {DateTime? revertedAt});
}

class ImportWorkflowAppServiceImpl implements ImportWorkflowAppService {
  ImportWorkflowAppServiceImpl({
    required this.baseCurrency,
    required ImportMappingRepository mappings,
    required ImportBatchRepository batches,
    required ImportLedgerPort ledger,
    required TransactionRunner transactionRunner,
    required IdGenerator idGenerator,
    Future<RecognitionRuleCatalog> Function()? loadRules,
    ImportAccountCreationDefaults accountCreationDefaults =
        const ImportAccountCreationDefaults(),
    DateTime Function()? now,
  }) : _mappings = mappings,
       _batches = batches,
       _ledger = ledger,
       _transactionRunner = transactionRunner,
       _idGenerator = idGenerator,
       _loadRules = loadRules,
       _accountCreationDefaults = accountCreationDefaults,
       _now = now ?? DateTime.now;

  final Currency baseCurrency;

  final ImportMappingRepository _mappings;
  final ImportBatchRepository _batches;
  final ImportLedgerPort _ledger;
  final TransactionRunner _transactionRunner;
  final IdGenerator _idGenerator;
  final Future<RecognitionRuleCatalog> Function()? _loadRules;
  final ImportAccountCreationDefaults _accountCreationDefaults;
  final DateTime Function() _now;

  @override
  Future<ImportPlanReview> review(
    ImportParseResult plan, {
    Map<ImportMappingKey, String> temporaryMappings = const {},
    Map<ImportMappingKey, ImportMappingCreation> plannedCreations = const {},
    Map<int, Map<ImportMappingKey, String>> groupMappingOverrides = const {},
  }) async {
    _ensurePlanCanBeReviewed(plan);
    final stored = await _mappings.findBySource(plan.source);
    final defaults = {
      for (final mapping in stored)
        ImportMappingKey(
          source: mapping.source,
          entityKind: mapping.entityKind,
          sourceEntityKey: mapping.sourceEntityKey,
        ): mapping.targetAccountId,
    };
    final compatibleTargetDescriptors = _compatibleTargetDescriptors(plan);
    final ghostMappingKeys = _ghostMappingKeys(plan);
    final activeTargets = await _ledger.listTargets();
    final targets = [...activeTargets];
    final loadedTargetIds = {for (final target in targets) target.id};
    for (final targetId in {...defaults.values, ...temporaryMappings.values}) {
      if (loadedTargetIds.contains(targetId)) continue;
      final target = await _ledger.findTarget(targetId);
      if (target != null) {
        targets.add(target);
        loadedTargetIds.add(target.id);
      }
    }
    final effective = <ImportMappingKey, String>{
      ...defaults,
      ...temporaryMappings,
    }..removeWhere((key, _) => plannedCreations.containsKey(key));
    _removeUnavailableMappings(
      plan: plan,
      effectiveMappings: effective,
      targets: targets,
      compatibleTargetDescriptors: compatibleTargetDescriptors,
    );
    await _applyGhostPlaceholderMappings(
      plan: plan,
      effectiveMappings: effective,
      targets: targets,
      loadedTargetIds: loadedTargetIds,
      compatibleTargetDescriptors: compatibleTargetDescriptors,
    );
    final suggestions = _suggestMappings(
      plan: plan,
      rules:
          await _loadRules?.call() ?? RecognitionRuleCatalog(rules: const []),
      effectiveMappings: effective,
      targets: targets,
      compatibleTargetDescriptors: compatibleTargetDescriptors,
      excludedKeys: plannedCreations.keys.toSet(),
    );
    final resolvedCreations = _resolveCreationPlans(
      plan: plan,
      requestedCreations: plannedCreations,
      effectiveMappings: effective,
      compatibleTargetDescriptors: compatibleTargetDescriptors,
    );
    effective.removeWhere((key, _) => resolvedCreations.containsKey(key));
    final currentFingerprints = _fingerprintCounts(plan.groups);
    final duplicateKeyIndexes = _duplicateOperationKeyIndexes(plan);
    final reviewPlaceholders = {
      for (final entity in plan.sourceEntities)
        if (entity.isReviewPlaceholder) entity.sourceEntityKey: entity,
    };
    final sourceEntitiesBySourceKey = {
      for (final entity in plan.sourceEntities) entity.sourceEntityKey: entity,
    };
    final duplicateMatches = await _duplicateMatchesForPlan(plan);
    final targetCache = <String, ImportLedgerTarget?>{
      for (final target in targets) target.id: target,
    };
    final reviews = <ImportGroupReview>[];
    final fallbackKeys = {
      for (final suggestion in suggestions)
        if (suggestion.isFallback) suggestion.key,
    };
    for (var index = 0; index < plan.groups.length; index++) {
      final group = plan.groups[index];
      final issues = [...group.issues];
      for (final draft in group.transactions) {
        final category = draft.categoryReference;
        if (category != null &&
            category.isInferred &&
            fallbackKeys.contains(
              ImportMappingKey.fromCategory(plan.source, category),
            )) {
          issues.add(
            const ImportIssue(
              code: 'category_fallback',
              message: '分类未命中关键词，使用“其他”分类建议，请核对。',
              severity: ImportIssueSeverity.warning,
            ),
          );
        }
      }
      final groupSourceEntityKeys = group.transactions
          .expand((draft) => draft.sourceEntityKeys)
          .toSet();
      for (final sourceEntityKey in groupSourceEntityKeys) {
        final entity = sourceEntitiesBySourceKey[sourceEntityKey];
        if (entity?.hasTargetDescriptorConflict == true &&
            !issues.any(
              (issue) =>
                  issue.code == 'source_entity_target_descriptor_conflict',
            )) {
          issues.add(
            ImportIssue(
              code: 'source_entity_target_descriptor_conflict',
              message: '${entity!.displayName} 在不同来源记录中的目标账户画像要求互相冲突。',
              severity: ImportIssueSeverity.blocking,
            ),
          );
        }
      }
      if (duplicateKeyIndexes.contains(index) &&
          !issues.any(
            (issue) => issue.code == 'duplicate_source_operation_key',
          )) {
        issues.add(
          const ImportIssue(
            code: 'duplicate_source_operation_key',
            message: '资料包内存在重复的来源操作键。',
            severity: ImportIssueSeverity.blocking,
          ),
        );
      }
      final groupMappings = <ImportMappingKey, String>{
        ...effective,
        ...?groupMappingOverrides[index],
      };
      issues.removeWhere(
        (issue) => _mappingRepairsParserIssue(
          source: plan.source,
          issue: issue,
          group: group,
          placeholders: reviewPlaceholders,
          mappings: groupMappings,
          plannedCreations: resolvedCreations,
        ),
      );
      try {
        await _validateGroup(
          group,
          index,
          _ResolutionContext(
            source: plan.source,
            mappings: groupMappings,
            plannedCreations: resolvedCreations,
            ghostMappingKeys: ghostMappingKeys,
            sourceEntities: {
              for (final entity in plan.sourceEntities)
                ImportMappingKey.fromEntity(entity): entity,
            },
            ledger: _ledger,
            targetCache: targetCache,
          ),
        );
      } on ImportWorkflowException catch (exception) {
        issues.add(
          ImportIssue(
            code: exception.code,
            message: exception.message,
            severity: ImportIssueSeverity.blocking,
          ),
        );
      }
      final duplicates = duplicateMatches[index]!;
      final exact = duplicates.hasExactMatch;
      final inPlanFingerprintDuplicate =
          currentFingerprints[_fingerprintKey(group)]! > 1;
      reviews.add(
        ImportGroupReview(
          index: index,
          group: group,
          issues: issues,
          isExactDuplicate: exact,
          isSuspectedDuplicate:
              !exact &&
              (duplicates.hasFingerprintMatch || inPlanFingerprintDuplicate),
          effectiveMappings: groupMappings,
          compatibleTargetDescriptors: _compatibleTargetDescriptorsForGroup(
            group,
            source: plan.source,
          ),
        ),
      );
    }
    return ImportPlanReview(
      plan: plan,
      defaultMappings: defaults,
      effectiveMappings: effective,
      suggestions: suggestions,
      plannedCreations: resolvedCreations,
      targets: targets.map(_mapTarget).toList(growable: false),
      compatibleTargetDescriptors: compatibleTargetDescriptors,
      groupMappingOverrides: groupMappingOverrides,
      groups: reviews,
      mappingItems: _buildMappingItems(
        plan: plan,
        effectiveMappings: effective,
        plannedCreations: resolvedCreations,
        targets: targets,
        compatibleTargetDescriptors: compatibleTargetDescriptors,
      ),
    );
  }

  ImportMappingTarget _mapTarget(ImportLedgerTarget target) {
    return ImportMappingTarget(
      id: target.id,
      name: target.name,
      displayPath: target.displayPath,
      descriptor: target.descriptor,
      isArchived: target.isArchived,
      iconKey: target.iconKey,
      parentId: target.parentId,
    );
  }

  @override
  Future<ImportCommitResult> commit(ImportCommitCommand command) async {
    _ensurePlanCanBeReviewed(command.plan);
    try {
      final result = await _transactionRunner.run(() async {
        final plan = command.plan;
        final currentFingerprints = _fingerprintCounts(plan.groups);
        final duplicateKeyIndexes = _duplicateOperationKeyIndexes(plan);
        final ghostMappingKeys = _ghostMappingKeys(plan);
        final reviewPlaceholders = {
          for (final entity in plan.sourceEntities)
            if (entity.isReviewPlaceholder) entity.sourceEntityKey: entity,
        };
        final duplicateMatches = await _duplicateMatchesForPlan(plan);
        final ledgerTargets = await _ledger.listTargets();
        final targetCache = <String, ImportLedgerTarget?>{
          for (final target in ledgerTargets) target.id: target,
        };
        final importIndexes = <int>[];

        for (var index = 0; index < plan.groups.length; index++) {
          final group = plan.groups[index];
          final selected = command.selectedGroupIndexes.contains(index);
          if (!selected) continue;
          if (duplicateKeyIndexes.contains(index)) {
            throw ImportWorkflowException(
              ImportErrorCode.selectedGroupBlocked,
              message: '资料包内存在重复的来源操作键。',
              groupIndex: index,
            );
          }
          final groupMappings = <ImportMappingKey, String>{
            ...command.mappings,
            ...?command.groupMappingOverrides[index],
          };
          final hasUnresolvedBlockingIssue = group.issues.any(
            (issue) =>
                issue.isBlocking &&
                !_mappingRepairsParserIssue(
                  source: plan.source,
                  issue: issue,
                  group: group,
                  placeholders: reviewPlaceholders,
                  mappings: groupMappings,
                  plannedCreations: command.plannedCreations,
                ),
          );
          if (hasUnresolvedBlockingIssue) {
            throw ImportWorkflowException(
              ImportErrorCode.selectedGroupBlocked,
              groupIndex: index,
            );
          }
          final duplicates = duplicateMatches[index]!;
          if (duplicates.hasExactMatch &&
              !command.confirmedExactDuplicateIndexes.contains(index)) {
            continue;
          }
          final suspected =
              duplicates.hasFingerprintMatch ||
              currentFingerprints[_fingerprintKey(group)]! > 1;
          final hasWarning = group.issues.any((issue) => issue.isWarning);
          final warningConfirmed =
              command.confirmedWarningIndexes.contains(index) ||
              command.confirmedSuspectedDuplicateIndexes.contains(index) ||
              command.confirmedExactDuplicateIndexes.contains(index);
          if ((suspected || hasWarning) && !warningConfirmed) {
            continue;
          }
          await _validateGroup(
            group,
            index,
            _ResolutionContext(
              source: plan.source,
              mappings: groupMappings,
              plannedCreations: command.plannedCreations,
              ghostMappingKeys: ghostMappingKeys,
              sourceEntities: {
                for (final entity in plan.sourceEntities)
                  ImportMappingKey.fromEntity(entity): entity,
              },
              ledger: _ledger,
              targetCache: targetCache,
            ),
          );
          importIndexes.add(index);
        }

        if (importIndexes.isEmpty) {
          return ImportCommitResult(
            batch: null,
            skippedGroupCount: plan.groups.length,
          );
        }

        final resolvedMappings = Map<ImportMappingKey, String>.of(
          command.mappings,
        );
        final createdMappings = <ImportMappingKey, String>{};
        final targetPathIndex = <String, String>{};
        for (final target in ledgerTargets) {
          if (target.isArchived) continue;
          targetPathIndex[_targetPathKey(target)] = target.id;
        }
        for (final entry in command.plannedCreations.entries) {
          if (!_creationIsUsed(
            key: entry.key,
            importIndexes: importIndexes,
            plan: plan,
            mappings: command.mappings,
            groupMappingOverrides: command.groupMappingOverrides,
          )) {
            continue;
          }
          final targetId = await _createPlannedTarget(
            entry.value,
            targetPathIndex,
          );
          resolvedMappings[entry.key] = targetId;
          createdMappings[entry.key] = targetId;
        }

        final importedAt = command.importedAt ?? _now();
        final batchId = _idGenerator.newId();
        final items = <ImportBatchItem>[];
        var createdTransactionCount = 0;
        for (final index in importIndexes) {
          final group = plan.groups[index];
          try {
            final topLevelId = await _createGroup(
              group,
              index,
              _ResolutionContext(
                bookId: command.bookId,
                source: plan.source,
                mappings: {
                  ...resolvedMappings,
                  ...?command.groupMappingOverrides[index],
                },
                ghostMappingKeys: ghostMappingKeys,
                sourceEntities: {
                  for (final entity in plan.sourceEntities)
                    ImportMappingKey.fromEntity(entity): entity,
                },
                ledger: _ledger,
                targetCache: targetCache,
              ),
            );
            createdTransactionCount += group.transactions.length;
            items.add(
              ImportBatchItem(
                id: _idGenerator.newId(),
                batchId: batchId,
                sourceOperationKey: group.sourceOperationKey,
                sourceOperationFingerprint: group.sourceOperationFingerprint,
                fingerprintVersion: group.fingerprintVersion,
                topLevelTransactionId: topLevelId,
              ),
            );
          } on BusinessException catch (error, stackTrace) {
            throw ImportWorkflowException(
              ImportErrorCode.commitFailed,
              message: '第 ${index + 1} 个交易组创建失败，所有更改已回滚。',
              cause: error,
              stackTrace: error.stackTrace ?? stackTrace,
              groupIndex: index,
            );
          }
        }

        if (command.saveMappingConfiguration) {
          for (final entity in plan.sourceEntities) {
            if (entity.isMissingAccountPlaceholder) continue;
            final targetId =
                resolvedMappings[ImportMappingKey.fromEntity(entity)];
            if (targetId != null) {
              await _saveDefaultMappingRecord(entity, targetId);
            }
          }
        }

        final batch = ImportBatch(
          id: batchId,
          source: plan.source,
          status: ImportBatchStatus.imported,
          importedGroupCount: items.length,
          createdTransactionCount: createdTransactionCount,
          skippedGroupCount: plan.groups.length - items.length,
          importedAt: importedAt,
        );
        await _batches.saveImportedBatch(batch: batch, items: items);
        return ImportCommitResult(
          batch: batch,
          skippedGroupCount: batch.skippedGroupCount,
          createdMappings: createdMappings,
        );
      });
      final batch = result.batch;
      if (batch == null) {
        _logger.info(
          'Import commit selected no groups: '
          'source=${command.plan.source.name}, '
          'skipped=${result.skippedGroupCount}.',
        );
      } else {
        _logger.info(
          'Import batch committed: source=${batch.source.name}, '
          'batch=${batch.id}, groups=${batch.importedGroupCount}, '
          'transactions=${batch.createdTransactionCount}, '
          'skipped=${batch.skippedGroupCount}.',
        );
      }
      return result;
    } on AppException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw InfrastructureException(
        ImportErrorCode.commitFailed,
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<List<ImportBatch>> listBatches({ImportSource? source}) {
    return _batches.list(source: source);
  }

  @override
  Future<List<ImportBatchItem>> findBatchItems(String batchId) {
    return _batches.findItems(batchId);
  }

  @override
  Future<ImportBatch> revertBatch(
    String batchId, {
    DateTime? revertedAt,
  }) async {
    try {
      final batch = await _transactionRunner.run(() async {
        final batch = await _batches.findById(batchId);
        if (batch == null) {
          throw ImportWorkflowException(ImportErrorCode.batchNotFound);
        }
        if (batch.status == ImportBatchStatus.reverted) return batch;

        final items = await _batches.findItems(batchId);
        for (final item in items) {
          if (await _ledger.transactionExists(item.topLevelTransactionId)) {
            await _ledger.deleteTopLevelTransaction(item.topLevelTransactionId);
          }
        }
        final actualRevertedAt = revertedAt ?? _now();
        await _batches.markReverted(
          batchId: batchId,
          revertedAt: actualRevertedAt,
        );
        return ImportBatch(
          id: batch.id,
          source: batch.source,
          status: ImportBatchStatus.reverted,
          importedGroupCount: batch.importedGroupCount,
          createdTransactionCount: batch.createdTransactionCount,
          skippedGroupCount: batch.skippedGroupCount,
          importedAt: batch.importedAt,
          revertedAt: actualRevertedAt,
        );
      });
      _logger.info(
        'Import batch revert completed: batch=$batchId, '
        'source=${batch.source.name}.',
      );
      return batch;
    } on AppException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw InfrastructureException(
        ImportErrorCode.revertFailed,
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  void _ensurePlanCanBeReviewed(ImportParseResult plan) {
    if (plan.hasFatalIssues) {
      throw ImportWorkflowException(ImportErrorCode.fatalPlan);
    }
  }

  Set<int> _duplicateOperationKeyIndexes(ImportParseResult plan) {
    final indexesByKey = <String, List<int>>{};
    for (var index = 0; index < plan.groups.length; index++) {
      final key = plan.groups[index].sourceOperationKey;
      if (key == null) continue;
      indexesByKey.putIfAbsent(key, () => []).add(index);
    }
    return {
      for (final indexes in indexesByKey.values)
        if (indexes.length > 1) ...indexes,
    };
  }

  Set<ImportMappingKey> _ghostMappingKeys(ImportParseResult plan) {
    return {
      for (final entity in plan.sourceEntities)
        if (entity.isMissingAccountPlaceholder)
          ImportMappingKey.fromEntity(entity),
    };
  }

  List<ImportMappingSuggestion> _suggestMappings({
    required ImportParseResult plan,
    required RecognitionRuleCatalog rules,
    required Map<ImportMappingKey, String> effectiveMappings,
    required List<ImportLedgerTarget> targets,
    required Map<ImportMappingKey, Set<ImportTargetDescriptor>>
    compatibleTargetDescriptors,
    Set<ImportMappingKey> excludedKeys = const {},
  }) {
    final result = <ImportMappingSuggestion>[];
    for (final entity in plan.sourceEntities) {
      if (entity.isMissingAccountPlaceholder) continue;
      final key = ImportMappingKey.fromEntity(entity);
      if (effectiveMappings.containsKey(key) || excludedKeys.contains(key)) {
        continue;
      }
      final allowed = compatibleTargetDescriptors[key];
      final candidates = targets
          .where(
            (target) =>
                !target.isArchived &&
                _targetSupportsEntity(target, entity) &&
                (allowed == null || allowed.contains(target.descriptor)),
          )
          .toList();
      String? targetId;
      if (entity.kind == ImportEntityKind.account) {
        targetId =
            IntakeTargetResolver(
              rules: rules,
              targets: candidates.map(_recognitionTarget).toList(),
            ).resolveAccount(
              accountName: entity.displayName,
              matchingText: entity.displayName,
              source: _recognitionSource(plan.source),
            );
      } else {
        final normalized = normalizeRecognitionText(entity.displayName);
        final exact = candidates
            .where(
              (target) =>
                  normalizeRecognitionText(target.displayPath) == normalized ||
                  normalizeRecognitionText(target.name) == normalized,
            )
            .toList();
        if (exact.length == 1) targetId = exact.single.id;
      }
      if (targetId != null) {
        effectiveMappings[key] = targetId;
        result.add(
          ImportMappingSuggestion(key: key, targetAccountId: targetId),
        );
      }
    }
    for (final category in plan.inferredCategories) {
      final key = ImportMappingKey.fromCategory(plan.source, category);
      if (effectiveMappings.containsKey(key)) continue;
      final allowed = compatibleTargetDescriptors[key];
      final candidates = targets
          .where(
            (target) =>
                !target.isArchived &&
                (allowed == null || allowed.contains(target.descriptor)),
          )
          .map(_recognitionTarget)
          .toList();
      final match = IntakeTargetResolver(rules: rules, targets: candidates)
          .resolveCategory(
            matchingText: category.matchingText,
            direction: category.kind,
            source: _recognitionSource(plan.source),
          );
      final targetId = match?.targetAccountId;
      if (targetId != null) {
        effectiveMappings[key] = targetId;
        result.add(
          ImportMappingSuggestion(
            key: key,
            targetAccountId: targetId,
            isFallback: match!.isFallback,
          ),
        );
      }
    }
    return result;
  }

  RecognitionRuleSource? _recognitionSource(ImportSource source) =>
      switch (source) {
        ImportSource.wechat => RecognitionRuleSource.wechat,
        ImportSource.alipay => RecognitionRuleSource.alipay,
        ImportSource.yimu || ImportSource.jd => null,
      };

  RecognitionRuleTarget _recognitionTarget(ImportLedgerTarget target) {
    final direction = switch (target.descriptor) {
      ImportTargetDescriptor.incomeCategory => ImportCategoryKind.income,
      ImportTargetDescriptor.expenseCategory => ImportCategoryKind.expense,
      _ => null,
    };
    return RecognitionRuleTarget(
      id: target.id,
      currency: target.currency,
      kind: direction == null
          ? RecognitionRuleKind.account
          : RecognitionRuleKind.category,
      direction: direction,
      path: direction == null
          ? [target.name]
          : target.displayPath.split('/').map((part) => part.trim()).toList(),
      iconKey: target.iconKey,
      parentId: target.parentId,
    );
  }

  void _removeUnavailableMappings({
    required ImportParseResult plan,
    required Map<ImportMappingKey, String> effectiveMappings,
    required List<ImportLedgerTarget> targets,
    required Map<ImportMappingKey, Set<ImportTargetDescriptor>>
    compatibleTargetDescriptors,
  }) {
    final entities = {
      for (final entity in plan.sourceEntities)
        ImportMappingKey.fromEntity(entity): entity,
    };
    final categories = {
      for (final category in plan.inferredCategories)
        ImportMappingKey.fromCategory(plan.source, category): category,
    };
    final targetsById = {for (final target in targets) target.id: target};
    effectiveMappings.removeWhere((key, targetId) {
      final entity = entities[key];
      final target = targetsById[targetId];
      if (target == null || target.isArchived) return true;
      if (entity == null) {
        if (!categories.containsKey(key)) return true;
      } else {
        if (entity.hasTargetDescriptorConflict) return true;
        if (!_targetSupportsEntity(target, entity)) return true;
      }
      final allowed = compatibleTargetDescriptors[key];
      return allowed != null && !allowed.contains(target.descriptor);
    });
  }

  Map<ImportMappingKey, ImportMappingCreation> _resolveCreationPlans({
    required ImportParseResult plan,
    required Map<ImportMappingKey, ImportMappingCreation> requestedCreations,
    required Map<ImportMappingKey, String> effectiveMappings,
    required Map<ImportMappingKey, Set<ImportTargetDescriptor>>
    compatibleTargetDescriptors,
  }) {
    final result = Map<ImportMappingKey, ImportMappingCreation>.of(
      requestedCreations,
    );
    final entitiesByKey = {
      for (final entity in plan.sourceEntities)
        ImportMappingKey.fromEntity(entity): entity,
    };
    result.removeWhere((key, creation) {
      final entity = entitiesByKey[key];
      if (entity == null ||
          entity.hasTargetDescriptorConflict ||
          entity.hasCurrencyConflict) {
        return true;
      }
      final allowedDescriptors = compatibleTargetDescriptors[key];
      if (allowedDescriptors != null &&
          !allowedDescriptors.contains(creation.descriptor)) {
        return true;
      }
      return !_creationSupportsEntity(creation, entity);
    });
    for (final entity in plan.sourceEntities) {
      if (entity.isMissingAccountPlaceholder) continue;
      if (entity.hasTargetDescriptorConflict || entity.hasCurrencyConflict) {
        continue;
      }
      final key = ImportMappingKey.fromEntity(entity);
      if (effectiveMappings.containsKey(key) || result.containsKey(key)) {
        continue;
      }
      final allowedDescriptors = compatibleTargetDescriptors[key];
      if (allowedDescriptors != null && allowedDescriptors.isEmpty) continue;
      final descriptor = _defaultCreationDescriptor(entity, allowedDescriptors);
      if (descriptor == null) continue;
      final currency = entity.currency;
      if (currency == null) continue;
      result[key] = ImportMappingCreation(
        name: entity.displayName,
        descriptor: descriptor,
        currency: currency,
        pathSegments: entity.kind == ImportEntityKind.category
            ? entity.displayName
                  .split('/')
                  .map((segment) => segment.trim())
                  .where((segment) => segment.isNotEmpty)
                  .toList(growable: false)
            : const [],
        defaultParametersHint:
            descriptor == ImportTargetDescriptor.creditAccount
            ? '账单日和还款日使用导入默认值，可在导入后编辑。'
            : null,
      );
    }
    return result;
  }

  bool _creationSupportsEntity(
    ImportMappingCreation creation,
    ImportSourceEntity entity,
  ) {
    return ImportTargetCompatibilityPolicy.supportsEntity(
      entity,
      creation.descriptor,
      targetCurrency: creation.currency,
    );
  }

  List<ImportMappingReviewItem> _buildMappingItems({
    required ImportParseResult plan,
    required Map<ImportMappingKey, String> effectiveMappings,
    required Map<ImportMappingKey, ImportMappingCreation> plannedCreations,
    required List<ImportLedgerTarget> targets,
    required Map<ImportMappingKey, Set<ImportTargetDescriptor>>
    compatibleTargetDescriptors,
  }) {
    final targetById = {for (final target in targets) target.id: target};
    final result = <ImportMappingReviewItem>[];
    var missingAccountItemAdded = false;
    for (final entity in plan.sourceEntities) {
      if (entity.isMissingAccountPlaceholder) {
        final key = ImportMappingKey.fromEntity(entity);
        final mappedId = effectiveMappings[key];
        final target = mappedId == null ? null : targetById[mappedId];
        if (target?.descriptor == ImportTargetDescriptor.ghostAccount) {
          if (missingAccountItemAdded) continue;
          missingAccountItemAdded = true;
          result.add(
            ImportMappingReviewItem(
              key: key,
              sourceName: '缺失账户',
              sourceDescription: '账户',
              action: ImportMappingAction.map,
              targetId: mappedId,
              targetName: '无账户',
              targetPath: '无账户',
              targetDescription: importTargetDescription(
                ImportTargetDescriptor.ghostAccount,
              ),
              existingTargetOptions: const [],
              creationOptions: const [],
              issues: const [],
              decision: ExistingTargetDecision(mappedId!),
            ),
          );
          continue;
        }
      }
      final key = ImportMappingKey.fromEntity(entity);
      final mappedId = effectiveMappings[key];
      final creation = plannedCreations[key];
      final target = mappedId == null ? null : targetById[mappedId];
      final allowed = compatibleTargetDescriptors[key];
      final hasCompatibilityConflict = allowed != null && allowed.isEmpty;
      final options = targets
          .where(
            (candidate) =>
                !candidate.isArchived &&
                _targetSupportsEntity(candidate, entity) &&
                (allowed == null || allowed.contains(candidate.descriptor)),
          )
          .map(_mapTarget)
          .toList(growable: false);
      final creationOptions = _creationOptions(entity, allowed);
      result.add(
        ImportMappingReviewItem(
          key: key,
          sourceName: entity.displayName,
          sourceDescription: importSourceDescription(entity),
          action: target != null
              ? ImportMappingAction.map
              : creation != null
              ? ImportMappingAction.create
              : ImportMappingAction.unresolved,
          targetName: target?.name ?? creation?.name,
          targetId: mappedId,
          targetPath:
              target?.displayPath ??
              (creation == null
                  ? null
                  : creation.pathSegments.isEmpty
                  ? creation.name
                  : creation.pathSegments.join(' / ')),
          targetDescription: target == null
              ? creation == null
                    ? null
                    : importTargetDescription(creation.descriptor)
              : importTargetDescription(target.descriptor),
          existingTargetOptions: options,
          creationOptions: creationOptions,
          issues:
              entity.hasTargetDescriptorConflict ||
                  entity.hasCurrencyConflict ||
                  hasCompatibilityConflict
              ? [
                  ImportIssue(
                    code: entity.hasCurrencyConflict
                        ? 'import_account_currency_conflict'
                        : entity.hasTargetDescriptorConflict
                        ? 'source_entity_target_descriptor_conflict'
                        : 'mapping_target_descriptor_conflict',
                    message: entity.hasCurrencyConflict
                        ? '${entity.displayName} 在不同交易中的币种不一致。'
                        : entity.hasTargetDescriptorConflict
                        ? '${entity.displayName} 的目标账户画像要求互相冲突。'
                        : '${entity.displayName} 在不同交易中的目标角色要求互相冲突。',
                    severity: ImportIssueSeverity.blocking,
                  ),
                ]
              : const [],
          decision: target != null
              ? ExistingTargetDecision(target.id)
              : creation != null
              ? PlannedCreationDecision(creation)
              : const UnresolvedDecision('当前映射尚未完成。'),
        ),
      );
    }
    for (final category in plan.inferredCategories) {
      final key = ImportMappingKey.fromCategory(plan.source, category);
      final mappedId = effectiveMappings[key];
      final target = mappedId == null ? null : targetById[mappedId];
      final descriptor = category.kind == ImportCategoryKind.income
          ? ImportTargetDescriptor.incomeCategory
          : ImportTargetDescriptor.expenseCategory;
      final options = targets
          .where(
            (candidate) =>
                !candidate.isArchived && candidate.descriptor == descriptor,
          )
          .map(_mapTarget)
          .toList();
      result.add(
        ImportMappingReviewItem(
          key: key,
          sourceName: category.matchingText.trim().isEmpty
              ? '未提供分类'
              : category.matchingText.split(RegExp(r'[\r\n]+')).join(' · '),
          sourceDescription: category.kind == ImportCategoryKind.income
              ? '收入分类建议'
              : '支出分类建议',
          action: target == null
              ? ImportMappingAction.unresolved
              : ImportMappingAction.map,
          targetId: mappedId,
          targetName: target?.name,
          targetPath: target?.displayPath,
          targetDescription: target == null
              ? null
              : importTargetDescription(target.descriptor),
          existingTargetOptions: options,
          decision: target == null
              ? const UnresolvedDecision('请选择本次导入使用的分类。')
              : ExistingTargetDecision(target.id),
        ),
      );
    }
    return result;
  }

  List<ImportMappingCreation> _creationOptions(
    ImportSourceEntity entity,
    Set<ImportTargetDescriptor>? allowed,
  ) {
    final currency = entity.currency;
    if (entity.hasTargetDescriptorConflict ||
        entity.hasCurrencyConflict ||
        currency == null) {
      return const [];
    }
    final descriptors = entity.kind == ImportEntityKind.category
        ? [
            switch (entity.categoryKind) {
              ImportCategoryKind.income =>
                ImportTargetDescriptor.incomeCategory,
              ImportCategoryKind.expense =>
                ImportTargetDescriptor.expenseCategory,
              null => ImportTargetDescriptor.unsupported,
            },
          ]
        : const [
            ImportTargetDescriptor.fundAccount,
            ImportTargetDescriptor.advanceAccount,
            ImportTargetDescriptor.receivableAccount,
            ImportTargetDescriptor.payableAccount,
            ImportTargetDescriptor.creditAccount,
            ImportTargetDescriptor.loanAccount,
          ];
    return [
      for (final descriptor in descriptors)
        if (descriptor != ImportTargetDescriptor.unsupported &&
            (allowed == null || allowed.contains(descriptor)))
          ImportMappingCreation(
            name: entity.displayName,
            descriptor: descriptor,
            currency: currency,
            pathSegments: entity.kind == ImportEntityKind.category
                ? entity.displayName
                      .split('/')
                      .map((segment) => segment.trim())
                      .where((segment) => segment.isNotEmpty)
                      .toList(growable: false)
                : const [],
            defaultParametersHint:
                descriptor == ImportTargetDescriptor.creditAccount
                ? '账单日和还款日使用导入默认值，可在导入后编辑。'
                : null,
          ),
    ];
  }

  ImportTargetDescriptor? _defaultCreationDescriptor(
    ImportSourceEntity entity,
    Set<ImportTargetDescriptor>? allowedDescriptors,
  ) {
    if (entity.hasTargetDescriptorConflict || entity.hasCurrencyConflict) {
      return null;
    }
    if (allowedDescriptors != null && allowedDescriptors.isEmpty) return null;
    final allowed = allowedDescriptors;
    if (entity.kind == ImportEntityKind.category) {
      final descriptor = switch (entity.categoryKind) {
        ImportCategoryKind.income => ImportTargetDescriptor.incomeCategory,
        ImportCategoryKind.expense => ImportTargetDescriptor.expenseCategory,
        null => null,
      };
      return descriptor == null ||
              (allowed != null && !allowed.contains(descriptor))
          ? null
          : descriptor;
    }
    final preferred = entity.preferredTargetDescriptor;
    if (preferred != null && (allowed == null || allowed.contains(preferred))) {
      return preferred;
    }
    const order = [
      ImportTargetDescriptor.advanceAccount,
      ImportTargetDescriptor.receivableAccount,
      ImportTargetDescriptor.fundAccount,
      ImportTargetDescriptor.payableAccount,
      ImportTargetDescriptor.creditAccount,
      ImportTargetDescriptor.loanAccount,
    ];
    for (final descriptor in order) {
      if (allowed == null || allowed.contains(descriptor)) return descriptor;
    }
    return null;
  }

  bool _isAssetTargetDescriptor(ImportTargetDescriptor descriptor) {
    return switch (descriptor) {
      ImportTargetDescriptor.fundAccount ||
      ImportTargetDescriptor.advanceAccount ||
      ImportTargetDescriptor.receivableAccount => true,
      _ => false,
    };
  }

  bool _isLiabilityTargetDescriptor(ImportTargetDescriptor descriptor) {
    return switch (descriptor) {
      ImportTargetDescriptor.payableAccount ||
      ImportTargetDescriptor.creditAccount ||
      ImportTargetDescriptor.loanAccount => true,
      _ => false,
    };
  }

  Future<void> _applyGhostPlaceholderMappings({
    required ImportParseResult plan,
    required Map<ImportMappingKey, String> effectiveMappings,
    required List<ImportLedgerTarget> targets,
    required Set<String> loadedTargetIds,
    required Map<ImportMappingKey, Set<ImportTargetDescriptor>>
    compatibleTargetDescriptors,
  }) async {
    String? ghostId;
    for (final entity in plan.sourceEntities) {
      if (!entity.isMissingAccountPlaceholder) {
        continue;
      }
      if (entity.hasTargetDescriptorConflict) continue;
      final key = ImportMappingKey.fromEntity(entity);
      if (effectiveMappings.containsKey(key)) continue;
      final allowedDescriptors = compatibleTargetDescriptors[key];
      final supportsGhost =
          allowedDescriptors != null &&
          allowedDescriptors.any(_isAssetTargetDescriptor) &&
          allowedDescriptors.any(_isLiabilityTargetDescriptor);
      if (!supportsGhost) continue;
      ghostId ??= await _ledger.resolveGhostAccountId();
      effectiveMappings[key] = ghostId;
      if (loadedTargetIds.add(ghostId)) {
        final ghost = await _ledger.findTarget(ghostId);
        if (ghost != null) targets.add(ghost);
      }
    }
  }

  bool _mappingRepairsParserIssue({
    required ImportSource source,
    required ImportIssue issue,
    required ImportTransactionGroupDraft group,
    required Map<String, ImportSourceEntity> placeholders,
    required Map<ImportMappingKey, String> mappings,
    Map<ImportMappingKey, ImportMappingCreation> plannedCreations = const {},
  }) {
    final entityKind = switch (issue.code) {
      'account_missing' ||
      'account_explicit_none_not_allowed' => ImportEntityKind.account,
      'category_missing' => ImportEntityKind.category,
      _ => null,
    };
    if (entityKind == null) return false;
    if (entityKind == ImportEntityKind.category) {
      final inferred = group.transactions
          .map((draft) => draft.categoryReference)
          .whereType<ImportCategoryReference>()
          .where((category) => category.isInferred)
          .toList();
      if (inferred.isNotEmpty) {
        return inferred.every(
          (category) => mappings.containsKey(
            ImportMappingKey.fromCategory(source, category),
          ),
        );
      }
    }
    final groupKeys = group.transactions
        .expand((draft) => draft.sourceEntityKeys)
        .toSet();
    final repairEntities = placeholders.values.where(
      (entity) =>
          entity.kind == entityKind &&
          groupKeys.contains(entity.sourceEntityKey),
    );
    if (repairEntities.isEmpty) return false;
    return repairEntities.every((entity) {
      final key = ImportMappingKey.fromEntity(entity);
      return mappings.containsKey(key) || plannedCreations.containsKey(key);
    });
  }

  Future<void> _saveDefaultMappingRecord(
    ImportSourceEntity entity,
    String targetAccountId,
  ) async {
    final now = _now();
    await _mappings.upsert(
      ImportEntityMapping(
        id: _idGenerator.newId(),
        source: entity.source,
        entityKind: entity.kind,
        sourceEntityKey: entity.sourceEntityKey,
        targetAccountId: targetAccountId,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  bool _creationIsUsed({
    required ImportMappingKey key,
    required List<int> importIndexes,
    required ImportParseResult plan,
    required Map<ImportMappingKey, String> mappings,
    required Map<int, Map<ImportMappingKey, String>> groupMappingOverrides,
  }) {
    if (mappings.containsKey(key)) return false;
    return importIndexes.any((index) {
      if (groupMappingOverrides[index]?.containsKey(key) ?? false) {
        return false;
      }
      return _compatibleTargetDescriptorsForGroup(
        plan.groups[index],
        source: plan.source,
      ).containsKey(key);
    });
  }

  ImportLedgerTargetCreation _mapCreation(ImportMappingCreation creation) {
    final descriptor = creation.descriptor;
    final isCredit = descriptor == ImportTargetDescriptor.creditAccount;
    return ImportLedgerTargetCreation(
      name: creation.name,
      descriptor: descriptor,
      currency: creation.currency,
      pathSegments: creation.pathSegments,
      billingDay: isCredit ? _accountCreationDefaults.creditBillingDay : null,
      repaymentDay: isCredit
          ? _accountCreationDefaults.creditRepaymentDay
          : null,
      billingDayToNext: isCredit
          ? _accountCreationDefaults.creditBillingDayToNext
          : true,
    );
  }

  Future<String> _createPlannedTarget(
    ImportMappingCreation creation,
    Map<String, String> targetPathIndex,
  ) async {
    final descriptor = creation.descriptor;
    final isCategory =
        descriptor == ImportTargetDescriptor.incomeCategory ||
        descriptor == ImportTargetDescriptor.expenseCategory;
    if (!isCategory) {
      return _ledger.createTarget(_mapCreation(creation));
    }
    final segments =
        (creation.pathSegments.isEmpty
                ? creation.name.split('/')
                : creation.pathSegments)
            .map((segment) => segment.trim())
            .where((segment) => segment.isNotEmpty)
            .toList(growable: false);
    if (segments.isEmpty) {
      return _ledger.createTarget(_mapCreation(creation));
    }
    String? parentId;
    var path = <String>[];
    for (final segment in segments) {
      path = [...path, segment];
      final key = _targetPathKeyFromParts(descriptor, path);
      final existing = targetPathIndex[key];
      if (existing != null) {
        parentId = existing;
        continue;
      }
      final id = await _ledger.createTarget(
        ImportLedgerTargetCreation(
          name: segment,
          descriptor: descriptor,
          currency: creation.currency,
          pathSegments: path,
          parentTargetId: parentId,
        ),
      );
      targetPathIndex[key] = id;
      parentId = id;
    }
    return parentId!;
  }

  String _targetPathKey(ImportLedgerTarget target) {
    return _targetPathKeyFromParts(
      target.descriptor,
      target.displayPath.split('/'),
    );
  }

  String _targetPathKeyFromParts(
    ImportTargetDescriptor descriptor,
    Iterable<String> parts,
  ) {
    return '${descriptor.name}:${parts.map(_normalizeName).join('/')}';
  }

  Map<ImportMappingKey, Set<ImportTargetDescriptor>>
  _compatibleTargetDescriptors(ImportParseResult plan) {
    final result = <ImportMappingKey, Set<ImportTargetDescriptor>>{};
    final entities = {
      for (final entity in plan.sourceEntities)
        ImportMappingKey.fromEntity(entity): entity,
    };
    for (final group in plan.groups) {
      final groupDescriptors = _compatibleTargetDescriptorsForGroup(
        group,
        source: plan.source,
      );
      for (final entry in groupDescriptors.entries) {
        final previous = result[entry.key];
        if (previous == null) {
          result[entry.key] = {...entry.value};
        } else {
          previous.retainAll(entry.value);
        }
      }
    }
    for (final entry in result.entries) {
      final entity = entities[entry.key];
      if (entity?.hasTargetDescriptorConflict == true) {
        entry.value.clear();
        continue;
      }
      final allowed = entity?.allowedTargetDescriptors ?? const {};
      if (allowed.isNotEmpty) entry.value.retainAll(allowed);
    }
    for (final entity in plan.sourceEntities) {
      final key = ImportMappingKey.fromEntity(entity);
      if (entity.hasTargetDescriptorConflict) {
        result[key] = <ImportTargetDescriptor>{};
      } else if (entity.allowedTargetDescriptors.isNotEmpty &&
          !result.containsKey(key)) {
        result[key] = {...entity.allowedTargetDescriptors};
      }
    }
    return result;
  }

  Map<ImportMappingKey, Set<ImportTargetDescriptor>>
  _compatibleTargetDescriptorsForGroup(
    ImportTransactionGroupDraft group, {
    required ImportSource source,
  }) {
    final result = <ImportMappingKey, Set<ImportTargetDescriptor>>{};
    for (final draft in group.transactions) {
      for (final requirement
          in ImportTargetCompatibilityPolicy.requirementsForDraft(draft)) {
        final key = ImportMappingKey(
          source: source,
          entityKind: requirement.entityKind,
          sourceEntityKey: requirement.sourceEntityKey,
          isInferredCategory: requirement.isInferredCategory,
        );
        final previous = result[key];
        if (previous == null) {
          result[key] = {...requirement.descriptors};
        } else {
          previous.retainAll(requirement.descriptors);
        }
      }
    }
    return result;
  }

  bool _targetSupportsEntity(
    ImportLedgerTarget target,
    ImportSourceEntity entity,
  ) {
    return ImportTargetCompatibilityPolicy.supportsEntity(
      entity,
      target.descriptor,
      targetCurrency: target.currency,
    );
  }

  String _normalizeName(String value) {
    return value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  Map<String, int> _fingerprintCounts(
    List<ImportTransactionGroupDraft> groups,
  ) {
    final counts = <String, int>{};
    for (final group in groups) {
      final key = _fingerprintKey(group);
      counts[key] = (counts[key] ?? 0) + 1;
    }
    return counts;
  }

  Future<Map<int, ImportDuplicateMatch>> _duplicateMatchesForPlan(
    ImportParseResult plan,
  ) async {
    final activeItems = await _batches.findActiveItems(plan.source);
    final exactByOperationKey = <String, ImportBatchItem>{};
    final byFingerprint = <String, List<ImportBatchItem>>{};
    for (final item in activeItems) {
      final operationKey = item.sourceOperationKey;
      if (operationKey != null) {
        exactByOperationKey.putIfAbsent(operationKey, () => item);
      }
      byFingerprint
          .putIfAbsent(
            '${item.fingerprintVersion}:${item.sourceOperationFingerprint}',
            () => [],
          )
          .add(item);
    }
    return {
      for (var index = 0; index < plan.groups.length; index++)
        index: ImportDuplicateMatch(
          exactItem: switch (plan.groups[index].sourceOperationKey) {
            final operationKey? => exactByOperationKey[operationKey],
            null => null,
          },
          fingerprintItems:
              byFingerprint[_fingerprintKey(plan.groups[index])] ?? const [],
        ),
    };
  }

  String _fingerprintKey(ImportTransactionGroupDraft group) {
    return '${group.fingerprintVersion}:${group.sourceOperationFingerprint}';
  }

  Future<void> _validateGroup(
    ImportTransactionGroupDraft group,
    int groupIndex,
    _ResolutionContext context,
  ) async {
    await _validateTopLevel(group.topLevel, groupIndex, context);
    for (final child in group.children) {
      await _validateChild(child, groupIndex, context);
    }
  }

  Future<void> _validateTopLevel(
    ImportTransactionDraft draft,
    int groupIndex,
    _ResolutionContext context,
  ) async {
    _validateDraftValues(draft, groupIndex);
    switch (draft) {
      case ImportExpenseDraft draft:
        await context.account(
          draft.paidFrom,
          _TargetUsage.settlement,
          groupIndex: groupIndex,
          allowExplicitNone: true,
        );
        await context.category(draft.category, groupIndex: groupIndex);
      case ImportIncomeDraft draft:
        await context.account(
          draft.receiveAccount,
          _TargetUsage.settlement,
          groupIndex: groupIndex,
          allowExplicitNone: true,
        );
        await context.category(draft.category, groupIndex: groupIndex);
      case ImportTransferDraft draft:
        await context.account(
          draft.fromAccount,
          _TargetUsage.fund,
          groupIndex: groupIndex,
        );
        await context.account(
          draft.toAccount,
          _TargetUsage.fund,
          groupIndex: groupIndex,
        );
      case ImportAdvanceDraft draft:
        await context.account(
          draft.receivableAccount,
          _TargetUsage.advance,
          groupIndex: groupIndex,
        );
        await context.account(
          draft.paidFrom,
          _TargetUsage.settlement,
          groupIndex: groupIndex,
          allowExplicitNone: true,
        );
        await context.category(draft.category, groupIndex: groupIndex);
      case ImportRepaymentDraft draft:
        await context.account(
          draft.liabilityAccount,
          _TargetUsage.liability,
          groupIndex: groupIndex,
        );
        await context.account(
          draft.paidFrom,
          _TargetUsage.fund,
          groupIndex: groupIndex,
        );
      case ImportInterestExpenseDraft draft:
        await context.account(
          draft.paidFrom,
          _TargetUsage.fund,
          groupIndex: groupIndex,
        );
      case ImportBorrowingDraft draft:
        await context.account(
          draft.liabilityAccount,
          _TargetUsage.liability,
          groupIndex: groupIndex,
        );
        await context.account(
          draft.receiveAccount,
          _TargetUsage.fund,
          groupIndex: groupIndex,
        );
      case ImportLendingDraft draft:
        await context.account(
          draft.receivableAccount,
          _TargetUsage.receivable,
          groupIndex: groupIndex,
        );
        await context.account(
          draft.paidFrom,
          _TargetUsage.fund,
          groupIndex: groupIndex,
        );
      case ImportReceivableCollectionDraft draft:
        await context.account(
          draft.receivableAccount,
          _TargetUsage.receivable,
          groupIndex: groupIndex,
        );
        await context.account(
          draft.receiveAccount,
          _TargetUsage.fund,
          groupIndex: groupIndex,
        );
      case ImportOpeningBalanceDraft draft:
        await context.account(
          draft.account,
          draft.accountKind == ImportOpeningBalanceAccountKind.receivable
              ? _TargetUsage.receivable
              : _TargetUsage.liability,
          groupIndex: groupIndex,
        );
      case ImportRefundDraft() ||
          ImportAdvanceCollectionDraft() ||
          ImportAdvanceSettlementDraft():
        throw ImportWorkflowException(
          ImportErrorCode.invalidDraftStructure,
          message: '子交易行为不能作为顶层交易。',
          groupIndex: groupIndex,
        );
    }
  }

  Future<void> _validateChild(
    ImportTransactionDraft draft,
    int groupIndex,
    _ResolutionContext context,
  ) async {
    _validateDraftValues(draft, groupIndex);
    switch (draft) {
      case ImportRefundDraft draft:
        await context.account(
          draft.refundTo,
          _TargetUsage.settlement,
          groupIndex: groupIndex,
          allowExplicitNone: true,
        );
      case ImportAdvanceCollectionDraft draft:
        await context.account(
          draft.receivableAccount,
          _TargetUsage.advance,
          groupIndex: groupIndex,
        );
        await context.account(
          draft.receiveAccount,
          _TargetUsage.settlement,
          groupIndex: groupIndex,
        );
      case ImportAdvanceSettlementDraft draft:
        await context.account(
          draft.receivableAccount,
          _TargetUsage.advance,
          groupIndex: groupIndex,
        );
        if (draft.actualReceivedAmount.minorUnits > 0) {
          await context.account(
            draft.receiveAccount,
            _TargetUsage.settlement,
            groupIndex: groupIndex,
          );
        }
      case ImportExpenseDraft() ||
          ImportIncomeDraft() ||
          ImportTransferDraft() ||
          ImportAdvanceDraft() ||
          ImportRepaymentDraft() ||
          ImportInterestExpenseDraft() ||
          ImportBorrowingDraft() ||
          ImportLendingDraft() ||
          ImportReceivableCollectionDraft() ||
          ImportOpeningBalanceDraft():
        throw ImportWorkflowException(
          ImportErrorCode.invalidDraftStructure,
          message: '该账务行为不能作为导入子交易。',
          groupIndex: groupIndex,
        );
    }
  }

  void _validateDraftValues(ImportTransactionDraft draft, int groupIndex) {
    final currencies = <Currency>{draft.amount.currency};
    switch (draft) {
      case ImportTransferDraft(:final feeAmount?):
        currencies.add(feeAmount.currency);
      case ImportRepaymentDraft(:final interest, :final fee, :final discount):
        if (interest != null) currencies.add(interest.currency);
        if (fee != null) currencies.add(fee.currency);
        if (discount != null) currencies.add(discount.currency);
      case ImportReceivableCollectionDraft(:final interest?):
        currencies.add(interest.currency);
      default:
        break;
    }
    if (currencies.length != 1) {
      throw ImportWorkflowException(
        ImportErrorCode.invalidDraftValue,
        message: '一笔导入交易中的金额必须使用同一币种。',
        groupIndex: groupIndex,
      );
    }
    final currency = currencies.single;
    final rates = draft.bookingRates;
    if (rates.baseCurrency != baseCurrency) {
      throw ImportWorkflowException(
        ImportErrorCode.invalidDraftValue,
        message: '导入汇率的本位币与账务配置不一致。',
        groupIndex: groupIndex,
      );
    }
    if (!rates.rates.containsKey(currency)) {
      throw ImportWorkflowException(
        ImportErrorCode.invalidDraftValue,
        message: '缺少 ${currency.code}→${baseCurrency.code} 入账汇率。',
        groupIndex: groupIndex,
      );
    }
    final invalid = switch (draft) {
      ImportAdvanceSettlementDraft draft =>
        draft.actualReceivedAmount.minorUnits < 0,
      ImportRepaymentDraft draft =>
        draft.principal.minorUnits <= 0 ||
            (draft.interest?.minorUnits ?? 0) < 0 ||
            (draft.fee?.minorUnits ?? 0) < 0 ||
            (draft.discount?.minorUnits ?? 0) < 0,
      ImportTransferDraft draft =>
        draft.amount.minorUnits <= 0 || (draft.feeAmount?.minorUnits ?? 0) < 0,
      _ => draft.amount.minorUnits <= 0,
    };
    if (invalid) {
      throw ImportWorkflowException(
        ImportErrorCode.invalidDraftValue,
        message: '交易金额必须符合该账务行为的正数或非负数规则。',
        groupIndex: groupIndex,
      );
    }
  }

  Future<String> _createGroup(
    ImportTransactionGroupDraft group,
    int groupIndex,
    _ResolutionContext context,
  ) async {
    final topLevelId = await _createTopLevel(
      group.topLevel,
      groupIndex,
      context,
    );
    final gapExpenseCategoryId = switch (group.topLevel) {
      ImportAdvanceDraft draft => await context.category(
        draft.category,
        groupIndex: groupIndex,
      ),
      _ => null,
    };
    for (final child in group.children) {
      await _createChild(
        child,
        topLevelId,
        groupIndex,
        context,
        gapExpenseCategoryId: gapExpenseCategoryId,
      );
    }
    return topLevelId;
  }

  Future<String> _createTopLevel(
    ImportTransactionDraft draft,
    int groupIndex,
    _ResolutionContext context,
  ) async {
    return switch (draft) {
      ImportExpenseDraft draft => _ledger.createExpense(
        bookId: context.bookId,
        bookingRates: draft.bookingRates,
        amount: draft.amount,
        paidFromAccountId: await context.account(
          draft.paidFrom,
          _TargetUsage.settlement,
          groupIndex: groupIndex,
          allowExplicitNone: true,
        ),
        expenseCategoryId: await context.category(
          draft.category,
          groupIndex: groupIndex,
        ),
        occurredAt: draft.occurredAt,
        postedAt: draft.postedAt,
        note: draft.note,
        isExcludedFromStats: draft.isExcludedFromStats,
        isExcludedFromBudget: draft.isExcludedFromBudget,
      ),
      ImportIncomeDraft draft => _ledger.createIncome(
        bookId: context.bookId,
        bookingRates: draft.bookingRates,
        amount: draft.amount,
        receiveAccountId: await context.account(
          draft.receiveAccount,
          _TargetUsage.settlement,
          groupIndex: groupIndex,
          allowExplicitNone: true,
        ),
        incomeCategoryId: await context.category(
          draft.category,
          groupIndex: groupIndex,
        ),
        occurredAt: draft.occurredAt,
        postedAt: draft.postedAt,
        note: draft.note,
        isExcludedFromStats: draft.isExcludedFromStats,
        isExcludedFromBudget: draft.isExcludedFromBudget,
      ),
      ImportTransferDraft draft => _ledger.createTransfer(
        bookId: context.bookId,
        bookingRates: draft.bookingRates,
        amount: draft.amount,
        fromAccountId: await context.account(
          draft.fromAccount,
          _TargetUsage.fund,
          groupIndex: groupIndex,
        ),
        toAccountId: await context.account(
          draft.toAccount,
          _TargetUsage.fund,
          groupIndex: groupIndex,
        ),
        occurredAt: draft.occurredAt,
        postedAt: draft.postedAt,
        feeAmount: draft.feeAmount,
        note: draft.note,
      ),
      ImportAdvanceDraft draft => _ledger.createAdvance(
        bookId: context.bookId,
        bookingRates: draft.bookingRates,
        amount: draft.amount,
        receivableAccountId: await context.account(
          draft.receivableAccount,
          _TargetUsage.advance,
          groupIndex: groupIndex,
        ),
        paidFromAccountId: await context.account(
          draft.paidFrom,
          _TargetUsage.settlement,
          groupIndex: groupIndex,
          allowExplicitNone: true,
        ),
        expenseCategoryId: await context.category(
          draft.category,
          groupIndex: groupIndex,
        ),
        occurredAt: draft.occurredAt,
        postedAt: draft.postedAt,
        note: draft.note,
        isExcludedFromStats: draft.isExcludedFromStats,
        isExcludedFromBudget: draft.isExcludedFromBudget,
      ),
      ImportRepaymentDraft draft => _ledger.createRepayment(
        bookId: context.bookId,
        bookingRates: draft.bookingRates,
        principal: draft.principal,
        liabilityAccountId: await context.account(
          draft.liabilityAccount,
          _TargetUsage.liability,
          groupIndex: groupIndex,
        ),
        paidFromAccountId: await context.account(
          draft.paidFrom,
          _TargetUsage.fund,
          groupIndex: groupIndex,
        ),
        occurredAt: draft.occurredAt,
        postedAt: draft.postedAt,
        interest: draft.interest,
        fee: draft.fee,
        discount: draft.discount,
        note: draft.note,
      ),
      ImportInterestExpenseDraft draft => _ledger.createInterestExpense(
        bookId: context.bookId,
        bookingRates: draft.bookingRates,
        amount: draft.amount,
        paidFromAccountId: await context.account(
          draft.paidFrom,
          _TargetUsage.fund,
          groupIndex: groupIndex,
        ),
        occurredAt: draft.occurredAt,
        postedAt: draft.postedAt,
        note: draft.note,
      ),
      ImportBorrowingDraft draft => _ledger.createBorrowing(
        bookId: context.bookId,
        bookingRates: draft.bookingRates,
        amount: draft.amount,
        liabilityAccountId: await context.account(
          draft.liabilityAccount,
          _TargetUsage.liability,
          groupIndex: groupIndex,
        ),
        receiveAccountId: await context.account(
          draft.receiveAccount,
          _TargetUsage.fund,
          groupIndex: groupIndex,
        ),
        occurredAt: draft.occurredAt,
        postedAt: draft.postedAt,
        note: draft.note,
      ),
      ImportLendingDraft draft => _ledger.createLending(
        bookId: context.bookId,
        bookingRates: draft.bookingRates,
        amount: draft.amount,
        receivableAccountId: await context.account(
          draft.receivableAccount,
          _TargetUsage.receivable,
          groupIndex: groupIndex,
        ),
        paidFromAccountId: await context.account(
          draft.paidFrom,
          _TargetUsage.fund,
          groupIndex: groupIndex,
        ),
        occurredAt: draft.occurredAt,
        postedAt: draft.postedAt,
        note: draft.note,
      ),
      ImportReceivableCollectionDraft draft =>
        _ledger.createReceivableCollection(
          bookId: context.bookId,
          bookingRates: draft.bookingRates,
          principal: draft.principal,
          interest: draft.interest,
          receivableAccountId: await context.account(
            draft.receivableAccount,
            _TargetUsage.receivable,
            groupIndex: groupIndex,
          ),
          receiveAccountId: await context.account(
            draft.receiveAccount,
            _TargetUsage.fund,
            groupIndex: groupIndex,
          ),
          occurredAt: draft.occurredAt,
          postedAt: draft.postedAt,
          note: draft.note,
        ),
      ImportOpeningBalanceDraft draft => _ledger.createOpeningBalance(
        bookId: context.bookId,
        bookingRates: draft.bookingRates,
        amount: draft.amount,
        accountId: await context.account(
          draft.account,
          draft.accountKind == ImportOpeningBalanceAccountKind.receivable
              ? _TargetUsage.receivable
              : _TargetUsage.liability,
          groupIndex: groupIndex,
        ),
        occurredAt: draft.occurredAt,
        postedAt: draft.postedAt,
        note: draft.note,
      ),
      _ => throw ImportWorkflowException(
        ImportErrorCode.invalidDraftStructure,
        groupIndex: groupIndex,
      ),
    };
  }

  Future<String> _createChild(
    ImportTransactionDraft draft,
    String topLevelId,
    int groupIndex,
    _ResolutionContext context, {
    String? gapExpenseCategoryId,
  }) async {
    return switch (draft) {
      ImportRefundDraft draft => _ledger.createRefund(
        bookId: context.bookId,
        bookingRates: draft.bookingRates,
        topLevelTransactionId: topLevelId,
        amount: draft.amount,
        refundToAccountId: await context.account(
          draft.refundTo,
          _TargetUsage.settlement,
          groupIndex: groupIndex,
          allowExplicitNone: true,
        ),
        occurredAt: draft.occurredAt,
        postedAt: draft.postedAt,
        note: draft.note,
      ),
      ImportAdvanceCollectionDraft draft => _ledger.createAdvanceCollection(
        bookId: context.bookId,
        bookingRates: draft.bookingRates,
        topLevelTransactionId: topLevelId,
        amount: draft.amount,
        receivableAccountId: await context.account(
          draft.receivableAccount,
          _TargetUsage.advance,
          groupIndex: groupIndex,
        ),
        receiveAccountId: await context.account(
          draft.receiveAccount,
          _TargetUsage.settlement,
          groupIndex: groupIndex,
        ),
        occurredAt: draft.occurredAt,
        postedAt: draft.postedAt,
        note: draft.note,
      ),
      ImportAdvanceSettlementDraft draft => _ledger.settleAdvance(
        bookId: context.bookId,
        bookingRates: draft.bookingRates,
        topLevelTransactionId: topLevelId,
        actualReceivedAmount: draft.actualReceivedAmount,
        receivableAccountId: await context.account(
          draft.receivableAccount,
          _TargetUsage.advance,
          groupIndex: groupIndex,
        ),
        receiveAccountId: draft.actualReceivedAmount.minorUnits == 0
            ? await context.account(
                draft.receivableAccount,
                _TargetUsage.advance,
                groupIndex: groupIndex,
              )
            : await context.account(
                draft.receiveAccount,
                _TargetUsage.settlement,
                groupIndex: groupIndex,
              ),
        gapExpenseCategoryId: gapExpenseCategoryId,
        occurredAt: draft.occurredAt,
        postedAt: draft.postedAt,
        note: draft.note,
      ),
      _ => throw ImportWorkflowException(
        ImportErrorCode.invalidDraftStructure,
        groupIndex: groupIndex,
      ),
    };
  }
}

typedef _TargetUsage = ImportTargetUsage;

class _ResolutionContext {
  _ResolutionContext({
    this.bookId,
    required this.source,
    required this.mappings,
    this.plannedCreations = const {},
    this.ghostMappingKeys = const {},
    this.sourceEntities = const {},
    required this.ledger,
    Map<String, ImportLedgerTarget?>? targetCache,
  }) : _targets = targetCache ?? {};

  final String? bookId;
  final ImportSource source;
  final Map<ImportMappingKey, String> mappings;
  final Map<ImportMappingKey, ImportMappingCreation> plannedCreations;
  final Set<ImportMappingKey> ghostMappingKeys;
  final Map<ImportMappingKey, ImportSourceEntity> sourceEntities;
  final ImportLedgerPort ledger;
  final Map<String, ImportLedgerTarget?> _targets;
  String? _ghostAccountId;

  Future<String> account(
    ImportAccountReference reference,
    _TargetUsage usage, {
    required int groupIndex,
    bool allowExplicitNone = false,
  }) async {
    if (reference.isExplicitNone) {
      if (!allowExplicitNone) {
        throw ImportWorkflowException(
          ImportErrorCode.mappingMissing,
          message: '该交易所需账户不能使用“无账户”。',
          groupIndex: groupIndex,
        );
      }
      final ghostId = _ghostAccountId ??= await ledger.resolveGhostAccountId();
      final ghost = await _target(ghostId);
      if (ghost == null || ghost.isArchived) {
        throw ImportWorkflowException(
          ImportErrorCode.mappingTargetUnavailable,
          message: '幽灵账户不可用。',
          groupIndex: groupIndex,
        );
      }
      return ghostId;
    }
    final sourceEntityKey = reference.sourceEntityKey;
    if (sourceEntityKey == null) {
      throw ImportWorkflowException(
        ImportErrorCode.mappingMissing,
        message: '来源账户缺失、未解析或尚未映射。',
        groupIndex: groupIndex,
      );
    }
    return _mappedTarget(
      ImportMappingKey(
        source: source,
        entityKind: ImportEntityKind.account,
        sourceEntityKey: sourceEntityKey,
      ),
      usage,
      groupIndex,
    );
  }

  Future<String> category(
    ImportCategoryReference reference, {
    required int groupIndex,
  }) {
    return _mappedTarget(
      ImportMappingKey.fromCategory(source, reference),
      switch (reference.kind) {
        ImportCategoryKind.income => _TargetUsage.incomeCategory,
        ImportCategoryKind.expense => _TargetUsage.expenseCategory,
      },
      groupIndex,
    );
  }

  Future<String> _mappedTarget(
    ImportMappingKey key,
    _TargetUsage usage,
    int groupIndex,
  ) async {
    final targetId = mappings[key];
    if (targetId == null) {
      final creation = plannedCreations[key];
      if (creation != null) {
        if (!_creationSupports(creation, usage)) {
          throw ImportWorkflowException(
            ImportErrorCode.mappingTargetRoleInvalid,
            message: '${creation.name} 与该交易的账户角色不兼容。',
            groupIndex: groupIndex,
          );
        }
        final entity = sourceEntities[key];
        if (entity != null && entity.hasCurrencyConflict) {
          throw ImportWorkflowException(
            ImportErrorCode.mappingTargetRoleInvalid,
            message: '${entity.displayName} 在来源记录中的币种不一致。',
            groupIndex: groupIndex,
          );
        }
        if (entity != null && entity.hasTargetDescriptorConflict) {
          throw ImportWorkflowException(
            ImportErrorCode.mappingTargetRoleInvalid,
            message: '${entity.displayName} 的目标账户画像要求互相冲突。',
            groupIndex: groupIndex,
          );
        }
        if (entity != null &&
            !ImportTargetCompatibilityPolicy.supportsEntity(
              entity,
              creation.descriptor,
              targetCurrency: creation.currency,
            )) {
          throw ImportWorkflowException(
            ImportErrorCode.mappingTargetRoleInvalid,
            message: '${creation.name} 与来源账户画像约束不兼容。',
            groupIndex: groupIndex,
          );
        }
        return 'planned:${key.entityKind.name}:${key.sourceEntityKey}';
      }
      throw ImportWorkflowException(
        ImportErrorCode.mappingMissing,
        groupIndex: groupIndex,
      );
    }
    final target = await _target(targetId);
    if (target == null || target.isArchived) {
      throw ImportWorkflowException(
        ImportErrorCode.mappingTargetUnavailable,
        groupIndex: groupIndex,
      );
    }
    if (!_supports(target, usage, key)) {
      throw ImportWorkflowException(
        ImportErrorCode.mappingTargetRoleInvalid,
        message: '${target.displayPath} 与该交易的账户角色不兼容。',
        groupIndex: groupIndex,
      );
    }
    return targetId;
  }

  bool _creationSupports(ImportMappingCreation creation, _TargetUsage usage) {
    return ImportTargetCompatibilityPolicy.supportsUsage(
      creation.descriptor,
      usage,
    );
  }

  Future<ImportLedgerTarget?> _target(String id) async {
    if (_targets.containsKey(id)) return _targets[id];
    final target = await ledger.findTarget(id);
    _targets[id] = target;
    return target;
  }

  bool _supports(
    ImportLedgerTarget target,
    _TargetUsage usage,
    ImportMappingKey key,
  ) {
    final entity = sourceEntities[key];
    final descriptor = target.descriptor;
    if (descriptor == ImportTargetDescriptor.ghostAccount) {
      return usage == _TargetUsage.settlement && ghostMappingKeys.contains(key);
    }
    if (!ImportTargetCompatibilityPolicy.supportsUsage(descriptor, usage)) {
      return false;
    }
    return entity == null ||
        ImportTargetCompatibilityPolicy.supportsEntity(
          entity,
          descriptor,
          targetCurrency: target.currency,
        );
  }
}
