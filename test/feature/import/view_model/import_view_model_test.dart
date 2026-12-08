import 'package:smartflow/core/money/currency.dart';
import '../../../helper/booking_context_fixtures.dart';
import '../../../helper/ledger_configuration_override.dart';
import '../../../helper/book_selection_override.dart';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/app/provider.dart';
import 'package:smartflow/application/intake/intake_import_api.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/patch/patch.dart';
import 'package:smartflow/domain/intake/import/import_models.dart'
    show applyImportDraftEdit;
import 'package:smartflow/feature/import/view_model/import_view_model.dart';

void main() {
  group('ImportViewModel', () {
    test('forwards the selected source to file picking and parsing', () async {
      final plan = _plan(groupCount: 1).copyWith(source: ImportSource.alipay);
      final picker = _FakeImportFilePicker(_bundle());
      final planService = _FakeImportPlanAppService(plan);
      final workflow = _FakeImportWorkflowAppService(
        reviewBuilder:
            (
              reviewPlan,
              temporaryMappings,
              plannedCreations,
              groupMappingOverrides,
            ) => _review(
              reviewPlan,
              temporaryMappings: temporaryMappings,
              plannedCreations: plannedCreations,
              groups: [
                ImportGroupReview(
                  index: 0,
                  group: reviewPlan.groups.single,
                  issues: const [],
                  isExactDuplicate: false,
                  isSuspectedDuplicate: false,
                ),
              ],
            ),
      );
      final container = _container(
        planService: planService,
        workflow: workflow,
        picker: picker,
      );
      final viewModel = container.read(importViewModelProvider.notifier);

      await viewModel.pickFiles(source: ImportSource.alipay);
      await viewModel.parseSelectedFiles(source: ImportSource.alipay);

      expect(picker.pickedSource, ImportSource.alipay);
      expect(planService.parsedSource, ImportSource.alipay);
    });

    test(
      'keeps same-name files so the parser can report duplicate roles',
      () async {
        final plan = _plan(groupCount: 1);
        final workflow = _FakeImportWorkflowAppService(
          reviewBuilder:
              (
                reviewPlan,
                temporaryMappings,
                plannedCreations,
                groupMappingOverrides,
              ) => _review(
                reviewPlan,
                temporaryMappings: temporaryMappings,
                plannedCreations: plannedCreations,
                groups: [
                  ImportGroupReview(
                    index: 0,
                    group: reviewPlan.groups.single,
                    issues: const [],
                    isExactDuplicate: false,
                    isSuspectedDuplicate: false,
                  ),
                ],
              ),
        );
        final bundle = _bundle();
        final container = _container(
          planService: _FakeImportPlanAppService(plan),
          workflow: workflow,
          picker: _SequenceImportFilePicker([bundle, bundle]),
        );
        final viewModel = container.read(importViewModelProvider.notifier);

        await viewModel.pickFiles(source: ImportSource.yimu);
        await viewModel.pickFiles(source: ImportSource.yimu, append: true);

        expect(
          container.read(importViewModelProvider).selectedBundle?.files,
          hasLength(2),
        );
      },
    );

    test(
      'automatically matches known targets and plans unmatched targets',
      () async {
        final base = _plan(groupCount: 1);
        const categoryEntity = ImportSourceEntity(
          source: ImportSource.yimu,
          kind: ImportEntityKind.category,
          sourceEntityKey: 'category:expense:new-food',
          displayName: '新餐饮',
          categoryKind: ImportCategoryKind.expense,
        );
        final plan = base.copyWith(
          sourceEntities: [...base.sourceEntities, categoryEntity],
        );
        const categoryKey = ImportMappingKey(
          source: ImportSource.yimu,
          entityKind: ImportEntityKind.category,
          sourceEntityKey: 'category:expense:new-food',
        );
        final workflow = _FakeImportWorkflowAppService(
          reviewBuilder:
              (
                reviewPlan,
                temporaryMappings,
                plannedCreations,
                groupMappingOverrides,
              ) {
                final effectiveMappings = <ImportMappingKey, String>{
                  ...temporaryMappings,
                  if (!temporaryMappings.containsKey(_mappingKey))
                    _mappingKey: 'cash',
                };
                final resolvedCreations =
                    <ImportMappingKey, ImportMappingCreation>{
                      ...plannedCreations,
                      if (!plannedCreations.containsKey(categoryKey))
                        categoryKey: const ImportMappingCreation(
                          name: '新餐饮',
                          descriptor: ImportTargetDescriptor.expenseCategory,
                          currency: Currency.cny,
                        ),
                    };
                return _review(
                  reviewPlan,
                  temporaryMappings: temporaryMappings,
                  effectiveMappings: effectiveMappings,
                  plannedCreations: resolvedCreations,
                  suggestions: temporaryMappings.containsKey(_mappingKey)
                      ? const []
                      : const [
                          ImportMappingSuggestion(
                            key: _mappingKey,
                            targetAccountId: 'cash',
                          ),
                        ],
                  groups: [
                    ImportGroupReview(
                      index: 0,
                      group: reviewPlan.groups.single,
                      issues: const [],
                      isExactDuplicate: false,
                      isSuspectedDuplicate: false,
                    ),
                  ],
                );
              },
        );
        final container = _container(
          planService: _FakeImportPlanAppService(plan),
          workflow: workflow,
          picker: _FakeImportFilePicker(_bundle()),
        );

        final viewModel = container.read(importViewModelProvider.notifier);
        await viewModel.pickFiles(source: ImportSource.yimu);
        await viewModel.parseSelectedFiles(source: ImportSource.yimu);

        final state = container.read(importViewModelProvider);
        expect(state.review?.effectiveMappings[_mappingKey], 'cash');
        expect(
          state.plannedCreations[categoryKey]?.descriptor,
          ImportTargetDescriptor.expenseCategory,
        );
        expect(workflow.reviewCalls, 1);
      },
    );

    test('confirms mappings and builds the preview review once', () async {
      final plan = _plan(groupCount: 1);
      final workflow = _FakeImportWorkflowAppService(
        reviewBuilder:
            (
              reviewPlan,
              temporaryMappings,
              plannedCreations,
              groupMappingOverrides,
            ) => _review(
              reviewPlan,
              temporaryMappings: temporaryMappings,
              plannedCreations: plannedCreations.isEmpty
                  ? {
                      _mappingKey: ImportMappingCreation(
                        name: '现金',
                        descriptor: ImportTargetDescriptor.fundAccount,
                        currency: Currency.cny,
                      ),
                    }
                  : plannedCreations,
              groups: [
                ImportGroupReview(
                  index: 0,
                  group: reviewPlan.groups.single,
                  issues: const [],
                  isExactDuplicate: false,
                  isSuspectedDuplicate: false,
                ),
              ],
            ),
      );
      final container = _container(
        planService: _FakeImportPlanAppService(plan),
        workflow: workflow,
        picker: _FakeImportFilePicker(_bundle()),
      );
      final viewModel = container.read(importViewModelProvider.notifier);
      await viewModel.pickFiles(source: ImportSource.yimu);
      await viewModel.parseSelectedFiles(source: ImportSource.yimu);

      expect(
        container.read(importViewModelProvider).saveMappingConfiguration,
        isTrue,
      );
      viewModel.toggleSaveMappingConfiguration();
      expect(
        container.read(importViewModelProvider).saveMappingConfiguration,
        isFalse,
      );
      viewModel.toggleSaveMappingConfiguration();
      expect(
        container.read(importViewModelProvider).saveMappingConfiguration,
        isTrue,
      );
      final confirmation = await viewModel.confirmMappingConfiguration();

      expect(confirmation, isA<ImportActionSuccess<void>>());
      expect(workflow.reviewCalls, 1);
      expect(container.read(importViewModelProvider).mappingConfirmed, isTrue);
      expect(
        container.read(importViewModelProvider).saveMappingConfiguration,
        isTrue,
      );

      expect(
        await viewModel.preparePreview(),
        isA<ImportActionSuccess<void>>(),
      );
      expect(workflow.reviewCalls, 2);

      await viewModel.commitSelectedGroups();

      final command = workflow.commitCommands.single;
      expect(command.saveMappingConfiguration, isTrue);
      expect(command.plannedCreations, contains(_mappingKey));
    });

    test('passes the selected save option to import commit', () async {
      final plan = _plan(groupCount: 1);
      final workflow = _FakeImportWorkflowAppService(
        reviewBuilder:
            (
              reviewPlan,
              temporaryMappings,
              plannedCreations,
              groupMappingOverrides,
            ) => _review(
              reviewPlan,
              temporaryMappings: {_mappingKey: 'cash', ...temporaryMappings},
              effectiveMappings: {_mappingKey: 'cash', ...temporaryMappings},
              plannedCreations: plannedCreations,
              groups: [
                ImportGroupReview(
                  index: 0,
                  group: reviewPlan.groups.single,
                  issues: const [],
                  isExactDuplicate: false,
                  isSuspectedDuplicate: false,
                ),
              ],
            ),
      );
      final container = _container(
        planService: _FakeImportPlanAppService(plan),
        workflow: workflow,
        picker: _FakeImportFilePicker(_bundle()),
      );
      final viewModel = container.read(importViewModelProvider.notifier);
      await viewModel.pickFiles(source: ImportSource.yimu);
      await viewModel.parseSelectedFiles(source: ImportSource.yimu);

      viewModel.toggleSaveMappingConfiguration();
      final confirmation = await viewModel.confirmMappingConfiguration();

      expect(confirmation, isA<ImportActionSuccess<void>>());
      expect(container.read(importViewModelProvider).mappingConfirmed, isTrue);
      expect(workflow.reviewCalls, 1);

      expect(
        await viewModel.preparePreview(),
        isA<ImportActionSuccess<void>>(),
      );
      expect(workflow.reviewCalls, 2);

      await viewModel.commitSelectedGroups();

      expect(workflow.commitCommands.single.saveMappingConfiguration, isFalse);
    });

    test(
      'requires mapping confirmation again after a mapping override',
      () async {
        final plan = _plan(groupCount: 1);
        final workflow = _FakeImportWorkflowAppService(
          reviewBuilder:
              (
                reviewPlan,
                temporaryMappings,
                plannedCreations,
                groupMappingOverrides,
              ) => _review(
                reviewPlan,
                temporaryMappings: {
                  ...temporaryMappings,
                  ...?groupMappingOverrides[0],
                },
                plannedCreations:
                    plannedCreations.isEmpty && temporaryMappings.isEmpty
                    ? {
                        _mappingKey: ImportMappingCreation(
                          name: '现金',
                          descriptor: ImportTargetDescriptor.fundAccount,
                          currency: Currency.cny,
                        ),
                      }
                    : plannedCreations,
                groups: [
                  ImportGroupReview(
                    index: 0,
                    group: reviewPlan.groups.single,
                    issues: const [],
                    isExactDuplicate: false,
                    isSuspectedDuplicate: false,
                  ),
                ],
              ),
        );
        final container = _container(
          planService: _FakeImportPlanAppService(plan),
          workflow: workflow,
          picker: _FakeImportFilePicker(_bundle()),
        );
        final viewModel = container.read(importViewModelProvider.notifier);
        await viewModel.pickFiles(source: ImportSource.yimu);
        await viewModel.parseSelectedFiles(source: ImportSource.yimu);
        expect(
          await viewModel.confirmMappingConfiguration(),
          isA<ImportActionSuccess<void>>(),
        );
        expect(
          container.read(importViewModelProvider).mappingConfirmed,
          isTrue,
        );

        final reviewsBeforeOverride = workflow.reviewCalls;
        final outcome = await viewModel.setMapping(_mappingKey, 'cash');

        expect(outcome, isA<ImportActionSuccess<void>>());
        expect(workflow.reviewCalls, reviewsBeforeOverride);
        expect(
          container.read(importViewModelProvider).mappingConfirmed,
          isFalse,
        );
        expect(
          container
              .read(importViewModelProvider)
              .review
              ?.effectiveMappings[_mappingKey],
          'cash',
        );
        expect(
          container.read(importViewModelProvider).saveMappingConfiguration,
          isTrue,
        );

        expect(
          await viewModel.confirmMappingConfiguration(),
          isA<ImportActionSuccess<void>>(),
        );
        expect(workflow.reviewCalls, reviewsBeforeOverride);
        expect(
          await viewModel.preparePreview(),
          isA<ImportActionSuccess<void>>(),
        );
        expect(workflow.reviewCalls, reviewsBeforeOverride + 1);
        await viewModel.setGroupMappingOverride(
          groupIndex: 0,
          key: _mappingKey,
          targetAccountId: 'cash',
        );
        expect(
          container.read(importViewModelProvider).mappingConfirmed,
          isFalse,
        );
      },
    );

    test(
      'stores a selected target creation as the current mapping decision',
      () async {
        final plan = _plan(groupCount: 1);
        final workflow = _FakeImportWorkflowAppService(
          reviewBuilder:
              (
                reviewPlan,
                temporaryMappings,
                plannedCreations,
                groupOverrides,
              ) => _review(
                reviewPlan,
                temporaryMappings: temporaryMappings,
                effectiveMappings: temporaryMappings,
                plannedCreations: plannedCreations,
                groups: [
                  ImportGroupReview(
                    index: 0,
                    group: reviewPlan.groups.single,
                    issues: const [],
                    isExactDuplicate: false,
                    isSuspectedDuplicate: false,
                  ),
                ],
              ),
        );
        final container = _container(
          planService: _FakeImportPlanAppService(plan),
          workflow: workflow,
          picker: _FakeImportFilePicker(_bundle()),
        );
        final viewModel = container.read(importViewModelProvider.notifier);
        await viewModel.pickFiles(source: ImportSource.yimu);
        await viewModel.parseSelectedFiles(source: ImportSource.yimu);
        const creation = ImportMappingCreation(
          name: '现金借款',
          descriptor: ImportTargetDescriptor.loanAccount,
          currency: Currency.cny,
        );

        final outcome = await viewModel.setMappingDecision(
          _mappingKey,
          const PlannedCreationDecision(creation),
        );

        expect(outcome, isA<ImportActionSuccess<void>>());
        final state = container.read(importViewModelProvider);
        expect(state.temporaryMappings, isNot(contains(_mappingKey)));
        expect(
          state.plannedCreations[_mappingKey]?.descriptor,
          ImportTargetDescriptor.loanAccount,
        );
        expect(state.mappingConfirmed, isFalse);
      },
    );

    test('does not commit before mapping configuration is confirmed', () async {
      final plan = _plan(groupCount: 1);
      final workflow = _FakeImportWorkflowAppService(
        reviewBuilder:
            (reviewPlan, temporaryMappings, plannedCreations, groupOverrides) =>
                _review(
                  reviewPlan,
                  temporaryMappings: temporaryMappings,
                  effectiveMappings: {
                    _mappingKey: 'cash',
                    ...temporaryMappings,
                  },
                  plannedCreations: plannedCreations,
                  groups: [
                    ImportGroupReview(
                      index: 0,
                      group: reviewPlan.groups.single,
                      issues: const [],
                      isExactDuplicate: false,
                      isSuspectedDuplicate: false,
                    ),
                  ],
                ),
      );
      final container = _container(
        planService: _FakeImportPlanAppService(plan),
        workflow: workflow,
        picker: _FakeImportFilePicker(_bundle()),
      );
      final viewModel = container.read(importViewModelProvider.notifier);
      await viewModel.pickFiles(source: ImportSource.yimu);
      await viewModel.parseSelectedFiles(source: ImportSource.yimu);

      final outcome = await viewModel.commitSelectedGroups();

      expect(outcome, isA<ImportActionFailure<ImportCommitResult>>());
      expect(workflow.commitCommands, isEmpty);
    });

    test(
      'selects normal and reviewable exception groups but never blocked groups',
      () async {
        final plan = _plan(groupCount: 5);
        final workflow = _FakeImportWorkflowAppService(
          reviewBuilder:
              (
                reviewPlan,
                temporaryMappings,
                plannedCreations,
                groupMappingOverrides,
              ) => _review(
                reviewPlan,
                temporaryMappings: temporaryMappings,
                plannedCreations: plannedCreations,
                groups: [
                  for (var index = 0; index < reviewPlan.groups.length; index++)
                    ImportGroupReview(
                      index: index,
                      group: reviewPlan.groups[index],
                      issues: switch (index) {
                        1 => const [
                          ImportIssue(
                            code: 'warning',
                            message: '需要确认。',
                            severity: ImportIssueSeverity.warning,
                          ),
                        ],
                        4 => const [
                          ImportIssue(
                            code: 'blocked',
                            message: '无法导入。',
                            severity: ImportIssueSeverity.blocking,
                          ),
                        ],
                        _ => const [],
                      },
                      isExactDuplicate: index == 3,
                      isSuspectedDuplicate: index == 2,
                    ),
                ],
              ),
        );
        final container = _container(
          planService: _FakeImportPlanAppService(plan),
          workflow: workflow,
          picker: _FakeImportFilePicker(_bundle()),
        );
        final viewModel = container.read(importViewModelProvider.notifier);
        await viewModel.pickFiles(source: ImportSource.yimu);
        await viewModel.parseSelectedFiles(source: ImportSource.yimu);

        expect(container.read(importViewModelProvider).selectedGroupIndexes, {
          0,
        });

        viewModel.selectAllSelectable(true);

        final selected = container.read(importViewModelProvider);
        expect(selected.selectedGroupIndexes, {0, 1, 2, 3});
        expect(selected.confirmedWarningIndexes, {1});
        expect(selected.confirmedSuspectedDuplicateIndexes, {2});
        expect(selected.confirmedExactDuplicateIndexes, {3});
        expect(selected.allSelectableSelected, isTrue);

        viewModel.selectAllSelectable(false);

        final cleared = container.read(importViewModelProvider);
        expect(cleared.selectedGroupIndexes, isEmpty);
        expect(cleared.confirmedWarningIndexes, isEmpty);
        expect(cleared.confirmedSuspectedDuplicateIndexes, isEmpty);
        expect(cleared.confirmedExactDuplicateIndexes, isEmpty);
      },
    );

    test(
      'loads a bundle and selects only importable transaction groups',
      () async {
        final plan = _plan();
        final planService = _FakeImportPlanAppService(plan);
        final workflow = _FakeImportWorkflowAppService(
          reviewBuilder:
              (
                reviewPlan,
                temporaryMappings,
                plannedCreations,
                groupMappingOverrides,
              ) => _review(
                reviewPlan,
                temporaryMappings: temporaryMappings,
                effectiveMappings: {_mappingKey: 'cash', ...temporaryMappings},
                plannedCreations: plannedCreations,
                groups: [
                  ImportGroupReview(
                    index: 0,
                    group: plan.groups[0],
                    issues: const [],
                    isExactDuplicate: false,
                    isSuspectedDuplicate: false,
                  ),
                  ImportGroupReview(
                    index: 1,
                    group: plan.groups[1],
                    issues: const [],
                    isExactDuplicate: true,
                    isSuspectedDuplicate: false,
                  ),
                  ImportGroupReview(
                    index: 2,
                    group: plan.groups[2],
                    issues: const [
                      ImportIssue(
                        code: 'account_missing',
                        message: '来源账户为空。',
                        severity: ImportIssueSeverity.blocking,
                      ),
                    ],
                    isExactDuplicate: false,
                    isSuspectedDuplicate: false,
                  ),
                ],
              ),
        );
        final container = _container(
          planService: planService,
          workflow: workflow,
          picker: _FakeImportFilePicker(_bundle()),
        );

        final pickOutcome = await container
            .read(importViewModelProvider.notifier)
            .pickFiles(source: ImportSource.yimu);

        expect(pickOutcome, isA<ImportActionSuccess<void>>());
        expect(
          container.read(importViewModelProvider).phase,
          ImportPagePhase.idle,
        );
        expect(
          container.read(importViewModelProvider).selectedBundle?.files,
          hasLength(1),
        );
        expect(
          container.read(importViewModelProvider).fileProgress.single.status,
          ImportFileProcessingStatus.waiting,
        );
        expect(planService.parseCalls, 0);

        final parseOutcome = await container
            .read(importViewModelProvider.notifier)
            .parseSelectedFiles(source: ImportSource.yimu);

        expect(parseOutcome, isA<ImportActionSuccess<void>>());
        final state = container.read(importViewModelProvider);
        expect(state.phase, ImportPagePhase.review);
        expect(state.review?.plan, same(plan));
        expect(state.selectedGroupIndexes, {0});
        expect(
          state.fileProgress.single.status,
          ImportFileProcessingStatus.success,
        );
        expect(planService.parseCalls, 1);
      },
    );

    test('marks every selected file failed when parsing throws', () async {
      final container = _container(
        planService: _FakeImportPlanAppService(
          _plan(groupCount: 1),
          throwOnParse: true,
        ),
        workflow: _FakeImportWorkflowAppService(
          reviewBuilder: (_, _, _, _) =>
              throw StateError('review should not be called'),
        ),
        picker: _FakeImportFilePicker(_bundle()),
      );
      final viewModel = container.read(importViewModelProvider.notifier);
      await viewModel.pickFiles(source: ImportSource.yimu);

      final outcome = await viewModel.parseSelectedFiles(
        source: ImportSource.yimu,
      );

      expect(outcome, isA<ImportActionFailure<void>>());
      final state = container.read(importViewModelProvider);
      expect(state.phase, ImportPagePhase.idle);
      expect(
        state.fileProgress.single.status,
        ImportFileProcessingStatus.failed,
      );
      expect(state.fileProgress.single.detail, isNotEmpty);
    });

    test(
      'uses a unique match automatically and commits a confirmed duplicate',
      () async {
        final plan = _plan(groupCount: 1);
        final workflow = _FakeImportWorkflowAppService(
          reviewBuilder:
              (
                reviewPlan,
                temporaryMappings,
                plannedCreations,
                groupMappingOverrides,
              ) => _review(
                reviewPlan,
                temporaryMappings: temporaryMappings,
                effectiveMappings: {_mappingKey: 'cash', ...temporaryMappings},
                plannedCreations: plannedCreations,
                suggestions: temporaryMappings.isEmpty
                    ? [
                        const ImportMappingSuggestion(
                          key: _mappingKey,
                          targetAccountId: 'cash',
                        ),
                      ]
                    : const [],
                groups: [
                  ImportGroupReview(
                    index: 0,
                    group: plan.groups[0],
                    issues: const [],
                    isExactDuplicate: false,
                    isSuspectedDuplicate: true,
                  ),
                ],
              ),
          commitResult: ImportCommitResult(
            batch: ImportBatch(
              id: 'batch-1',
              source: ImportSource.yimu,
              status: ImportBatchStatus.imported,
              importedGroupCount: 1,
              createdTransactionCount: 1,
              skippedGroupCount: 0,
              importedAt: DateTime(2026, 7, 22),
            ),
            skippedGroupCount: 0,
          ),
        );
        final container = _container(
          planService: _FakeImportPlanAppService(plan),
          workflow: workflow,
          picker: _FakeImportFilePicker(_bundle()),
        );
        final viewModel = container.read(importViewModelProvider.notifier);
        await viewModel.pickFiles(source: ImportSource.yimu);
        await viewModel.parseSelectedFiles(source: ImportSource.yimu);

        viewModel.setSuspectedDuplicateConfirmed(0, true);
        expect(
          await viewModel.confirmMappingConfiguration(),
          isA<ImportActionSuccess<void>>(),
        );
        expect(
          await viewModel.preparePreview(),
          isA<ImportActionSuccess<void>>(),
        );
        final outcome = await viewModel.commitSelectedGroups();

        expect(outcome, isA<ImportActionSuccess<ImportCommitResult>>());
        final command = workflow.commitCommands.single;
        expect(command.mappings[_mappingKey], 'cash');
        expect(command.selectedGroupIndexes, {0});
        expect(command.confirmedSuspectedDuplicateIndexes, {0});
        expect(
          container.read(importViewModelProvider).lastCommit?.batch?.id,
          'batch-1',
        );
        expect(
          container
              .read(importViewModelProvider)
              .batches
              .map((batch) => batch.id),
          ['batch-1'],
        );
        expect(workflow.reviewCalls, 2);
      },
    );

    test(
      'confirms an exact duplicate for import and drops it after commit',
      () async {
        final plan = _plan(groupCount: 1);
        final workflow = _FakeImportWorkflowAppService(
          reviewBuilder:
              (
                reviewPlan,
                temporaryMappings,
                plannedCreations,
                groupOverrides,
              ) => _review(
                reviewPlan,
                temporaryMappings: temporaryMappings,
                effectiveMappings: {_mappingKey: 'cash', ...temporaryMappings},
                plannedCreations: plannedCreations,
                groups: [
                  ImportGroupReview(
                    index: 0,
                    group: reviewPlan.groups.single,
                    issues: const [],
                    isExactDuplicate: true,
                    isSuspectedDuplicate: false,
                  ),
                ],
              ),
          commitResult: ImportCommitResult(
            batch: ImportBatch(
              id: 'batch-exact',
              source: ImportSource.yimu,
              status: ImportBatchStatus.imported,
              importedGroupCount: 1,
              createdTransactionCount: 1,
              skippedGroupCount: 0,
              importedAt: DateTime(2026, 7, 22),
            ),
            skippedGroupCount: 0,
          ),
        );
        final container = _container(
          planService: _FakeImportPlanAppService(plan),
          workflow: workflow,
          picker: _FakeImportFilePicker(_bundle()),
        );
        final viewModel = container.read(importViewModelProvider.notifier);
        await viewModel.pickFiles(source: ImportSource.yimu);
        await viewModel.parseSelectedFiles(source: ImportSource.yimu);

        expect(
          container.read(importViewModelProvider).selectedGroupIndexes,
          isEmpty,
        );
        viewModel.setExactDuplicateConfirmed(0, true);
        expect(container.read(importViewModelProvider).selectedGroupIndexes, {
          0,
        });
        expect(
          await viewModel.confirmMappingConfiguration(),
          isA<ImportActionSuccess<void>>(),
        );
        expect(
          await viewModel.preparePreview(),
          isA<ImportActionSuccess<void>>(),
        );
        final outcome = await viewModel.commitSelectedGroups();

        expect(outcome, isA<ImportActionSuccess<ImportCommitResult>>());
        final command = workflow.commitCommands.single;
        expect(command.selectedGroupIndexes, {0});
        expect(command.confirmedExactDuplicateIndexes, {0});
        expect(
          container.read(importViewModelProvider).lastCommit?.batch?.id,
          'batch-exact',
        );
        expect(
          container.read(importViewModelProvider).selectedGroupIndexes,
          isEmpty,
        );
        expect(
          container
              .read(importViewModelProvider)
              .confirmedExactDuplicateIndexes,
          isEmpty,
        );
        expect(workflow.reviewCalls, 2);
      },
    );

    test('edits review-safe draft fields and keeps source identity', () async {
      final plan = _plan(groupCount: 1);
      final originalGroup = plan.groups.single;
      final workflow = _FakeImportWorkflowAppService(
        reviewBuilder:
            (reviewPlan, temporaryMappings, plannedCreations, groupOverrides) {
              final effective = <ImportMappingKey, String>{
                ...temporaryMappings,
                ...?groupOverrides[0],
              };
              return ImportPlanReview(
                plan: reviewPlan,
                defaultMappings: const {},
                effectiveMappings: effective,
                suggestions: const [],
                plannedCreations: plannedCreations,
                groupMappingOverrides: groupOverrides,
                groups: [
                  ImportGroupReview(
                    index: 0,
                    group: reviewPlan.groups.single,
                    issues: const [],
                    isExactDuplicate: false,
                    isSuspectedDuplicate: false,
                    effectiveMappings: effective,
                  ),
                ],
              );
            },
      );
      final container = _container(
        planService: _FakeImportPlanAppService(plan),
        workflow: workflow,
        picker: _FakeImportFilePicker(_bundle()),
      );
      final viewModel = container.read(importViewModelProvider.notifier);
      await viewModel.pickFiles(source: ImportSource.yimu);
      await viewModel.parseSelectedFiles(source: ImportSource.yimu);

      await viewModel.editGroupDraft(
        groupIndex: 0,
        edit: ImportDraftEdit(
          amount: Money.parse('25', currency: Currency.cny),
          occurredAt: DateTime(2026, 7, 21, 9),
          postedAt: DateTime(2026, 7, 22, 10),
          note: const Patch.set('审阅修正'),
        ),
      );
      await viewModel.setGroupMappingOverride(
        groupIndex: 0,
        key: _mappingKey,
        targetAccountId: 'cash-override',
      );
      expect(
        await viewModel.confirmMappingConfiguration(),
        isA<ImportActionSuccess<void>>(),
      );
      expect(
        await viewModel.preparePreview(),
        isA<ImportActionSuccess<void>>(),
      );
      await viewModel.commitSelectedGroups();

      final edited = container
          .read(importViewModelProvider)
          .review!
          .plan
          .groups
          .single;
      final draft = edited.topLevel as ImportTransferDraft;
      expect(draft.amount, Money.parse('25', currency: Currency.cny));
      expect(draft.occurredAt, DateTime(2026, 7, 21, 9));
      expect(draft.postedAt, DateTime(2026, 7, 22, 10));
      expect(draft.note, '审阅修正');
      expect(
        edited.sourceOperationFingerprint,
        originalGroup.sourceOperationFingerprint,
      );
      expect(edited.sourceOperationKey, originalGroup.sourceOperationKey);
      expect(workflow.commitCommands.single.groupMappingOverrides[0], {
        _mappingKey: 'cash-override',
      });
    });

    test('requires explicit confirmation for ordinary warnings', () async {
      final base = _plan(groupCount: 1);
      final warningGroup = base.groups.single.copyWith(
        issues: const [
          ImportIssue(
            code: 'review_warning',
            message: '请确认解析结果。',
            severity: ImportIssueSeverity.warning,
          ),
        ],
      );
      final plan = base.copyWith(groups: [warningGroup]);
      final workflow = _FakeImportWorkflowAppService(
        reviewBuilder:
            (reviewPlan, temporaryMappings, plannedCreations, groupOverrides) =>
                ImportPlanReview(
                  plan: reviewPlan,
                  defaultMappings: const {},
                  effectiveMappings: {
                    _mappingKey: 'cash',
                    ...temporaryMappings,
                  },
                  suggestions: const [],
                  plannedCreations: plannedCreations,
                  groups: [
                    ImportGroupReview(
                      index: 0,
                      group: reviewPlan.groups.single,
                      issues: reviewPlan.groups.single.issues,
                      isExactDuplicate: false,
                      isSuspectedDuplicate: false,
                    ),
                  ],
                ),
      );
      final container = _container(
        planService: _FakeImportPlanAppService(plan),
        workflow: workflow,
        picker: _FakeImportFilePicker(_bundle()),
      );
      final viewModel = container.read(importViewModelProvider.notifier);
      await viewModel.pickFiles(source: ImportSource.yimu);
      await viewModel.parseSelectedFiles(source: ImportSource.yimu);

      expect(
        container.read(importViewModelProvider).selectedGroupIndexes,
        isEmpty,
      );
      viewModel.setWarningConfirmed(0, true);
      expect(
        await viewModel.confirmMappingConfiguration(),
        isA<ImportActionSuccess<void>>(),
      );
      expect(
        await viewModel.preparePreview(),
        isA<ImportActionSuccess<void>>(),
      );
      await viewModel.commitSelectedGroups();

      expect(workflow.commitCommands.single.confirmedWarningIndexes, {0});
      expect(workflow.commitCommands.single.selectedGroupIndexes, {0});
    });
  });
}

ProviderContainer _container({
  required ImportPlanAppService planService,
  required ImportWorkflowAppService workflow,
  required ImportFilePicker picker,
}) {
  final container = ProviderContainer(
    overrides: [
      testLedgerConfigurationOverride(),
      bookSelectionTestOverride,
      bookListTestOverride,
      importPlanAppServiceProvider.overrideWithValue(planService),
      importWorkflowAppServiceProvider.overrideWithValue(workflow),
      importFilePickerProvider.overrideWithValue(picker),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

ImportBundle _bundle() {
  return ImportBundle(
    files: [
      ImportFilePayload(name: '账单.xls', bytes: Uint8List.fromList([1])),
    ],
  );
}

ImportParseResult _plan({int groupCount = 3}) {
  return ImportParseResult(
    source: ImportSource.yimu,
    fileResults: [
      ImportFileParseResult(
        fileIndex: 0,
        fileName: '账单.xls',
        fileType: const ImportSourceFileType(
          source: ImportSource.yimu,
          key: 'bill',
          label: '账单',
        ),
      ),
    ],
    sourceEntities: const [
      ImportSourceEntity(
        source: ImportSource.yimu,
        kind: ImportEntityKind.account,
        sourceEntityKey: 'account:cash',
        displayName: '现金',
      ),
    ],
    groups: [
      for (var index = 0; index < groupCount; index++)
        ImportTransactionGroupDraft(
          topLevel: ImportTransferDraft(
            bookingRates: testBookingRates(),
            amount: const Money(minorUnits: 1000, currency: Currency.cny),
            fromAccount: const ImportAccountReference.source(
              sourceEntityKey: 'account:cash',
              displayName: '现金',
            ),
            toAccount: const ImportAccountReference.source(
              sourceEntityKey: 'account:cash',
              displayName: '现金',
            ),
            occurredAt: DateTime(2026, 7, 20),
          ),
          sourceOperationKey: 'operation-$index',
          sourceOperationFingerprint: 'fingerprint-$index',
          fingerprintVersion: 1,
        ),
    ],
  );
}

ImportPlanReview _review(
  ImportParseResult plan, {
  required Map<ImportMappingKey, String> temporaryMappings,
  Map<ImportMappingKey, String>? effectiveMappings,
  Map<ImportMappingKey, ImportMappingCreation> plannedCreations = const {},
  required List<ImportGroupReview> groups,
  List<ImportMappingSuggestion> suggestions = const [],
}) {
  return ImportPlanReview(
    plan: plan,
    defaultMappings: const {},
    effectiveMappings: effectiveMappings ?? temporaryMappings,
    suggestions: suggestions,
    plannedCreations: plannedCreations,
    targets: const [
      ImportMappingTarget(
        id: 'cash',
        name: '现金',
        displayPath: '现金',
        descriptor: ImportTargetDescriptor.fundAccount,
        isArchived: false,
      ),
    ],
    groups: groups,
  );
}

const _mappingKey = ImportMappingKey(
  source: ImportSource.yimu,
  entityKind: ImportEntityKind.account,
  sourceEntityKey: 'account:cash',
);

class _FakeImportFilePicker implements ImportFilePicker {
  _FakeImportFilePicker(this.bundle);

  final ImportBundle? bundle;
  ImportSource? pickedSource;

  @override
  Future<ImportBundle?> pickBundle({required ImportSource source}) async {
    pickedSource = source;
    return bundle;
  }
}

class _SequenceImportFilePicker implements ImportFilePicker {
  _SequenceImportFilePicker(this._bundles);

  final List<ImportBundle?> _bundles;

  @override
  Future<ImportBundle?> pickBundle({required ImportSource source}) async {
    if (_bundles.isEmpty) return null;
    return _bundles.removeAt(0);
  }
}

class _FakeImportPlanAppService implements ImportPlanAppService {
  _FakeImportPlanAppService(this.plan, {this.throwOnParse = false});

  final ImportParseResult plan;
  final bool throwOnParse;
  int parseCalls = 0;
  ImportSource? parsedSource;

  @override
  Future<ImportParseResult> parse({
    required ImportSource source,
    required ImportBundle bundle,
  }) async {
    parseCalls += 1;
    parsedSource = source;
    if (throwOnParse) throw Exception('parse failed');
    return plan;
  }

  @override
  ImportParseResult editDraft({
    required ImportParseResult plan,
    required int groupIndex,
    required ImportDraftEdit edit,
    int? childIndex,
  }) {
    final group = plan.groups[groupIndex];
    final children = [...group.children];
    final topLevel = childIndex == null
        ? applyImportDraftEdit(group.topLevel, edit)
        : group.topLevel;
    if (childIndex != null) {
      children[childIndex] = applyImportDraftEdit(children[childIndex], edit);
    }
    final groups = [...plan.groups];
    groups[groupIndex] = group.copyWith(topLevel: topLevel, children: children);
    return plan.copyWith(groups: groups);
  }
}

class _FakeImportWorkflowAppService implements ImportWorkflowAppService {
  _FakeImportWorkflowAppService({
    required this.reviewBuilder,
    ImportCommitResult? commitResult,
  }) : commitResult =
           commitResult ??
           ImportCommitResult(batch: null, skippedGroupCount: 0);

  final ImportPlanReview Function(
    ImportParseResult plan,
    Map<ImportMappingKey, String> temporaryMappings,
    Map<ImportMappingKey, ImportMappingCreation> plannedCreations,
    Map<int, Map<ImportMappingKey, String>> groupMappingOverrides,
  )
  reviewBuilder;
  final ImportCommitResult commitResult;
  final List<ImportCommitCommand> commitCommands = [];
  int reviewCalls = 0;

  @override
  Future<ImportPlanReview> review(
    ImportParseResult plan, {
    Map<ImportMappingKey, String> temporaryMappings = const {},
    Map<ImportMappingKey, ImportMappingCreation> plannedCreations = const {},
    Map<int, Map<ImportMappingKey, String>> groupMappingOverrides = const {},
  }) async {
    reviewCalls += 1;
    return reviewBuilder(
      plan,
      temporaryMappings,
      plannedCreations,
      groupMappingOverrides,
    );
  }

  @override
  Future<ImportCommitResult> commit(ImportCommitCommand command) async {
    commitCommands.add(command);
    return commitResult;
  }

  @override
  Future<List<ImportBatch>> listBatches({ImportSource? source}) async => [];

  @override
  Future<List<ImportBatchItem>> findBatchItems(String batchId) async => [];

  @override
  Future<ImportBatch> revertBatch(String batchId, {DateTime? revertedAt}) {
    throw UnimplementedError();
  }
}
