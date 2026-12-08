import 'package:smartflow/application/shared/transaction_runner.dart';
import 'package:smartflow/domain/ledger/entity/transaction.dart';
import 'package:smartflow/domain/ledger/port/account_repository.dart';
import 'package:smartflow/domain/ledger/port/transaction_group_repository.dart';
import 'package:smartflow/domain/ledger/port/transaction_repository.dart';
import 'package:smartflow/domain/ledger/service/mutation/transaction_deletion_result.dart';
import 'package:smartflow/domain/ledger/service/mutation/transaction_group_rewrite_result.dart';
import 'package:smartflow/domain/ledger/service/mutation/transaction_update_result.dart';
import 'package:smartflow/domain/ledger/valobj/posting_result.dart';
import 'package:smartflow/application/ledger/tag/port/tag_repository.dart';
import 'package:smartflow/application/ledger/counterparty/port/counterparty_repository.dart';

import 'package:smartflow/domain/ledger/valobj/ledger_violation_reason.dart';

import 'transaction_command.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/money/currency.dart';
import '../../../../domain/ledger/valobj/ledger_error_code.dart';
import '../../../../domain/ledger/port/book_repository.dart';

class TransactionLedgerWriter {
  const TransactionLedgerWriter({
    required this.baseCurrency,
    required TransactionRunner transactionRunner,
    required TransactionRepository transactionRepository,
    required TransactionGroupRepository transactionGroupRepository,
    required AccountRepository accountRepository,
    required TransactionTagRepository transactionTagRepository,
    required CounterpartyRepository counterpartyRepository,
    required BookRepository bookRepository,
  }) : _transactionRunner = transactionRunner,
       _transactionRepository = transactionRepository,
       _transactionGroupRepository = transactionGroupRepository,
       _accountRepository = accountRepository,
       _transactionTagRepository = transactionTagRepository,
       _counterpartyRepository = counterpartyRepository,
       _bookRepository = bookRepository;

  final Currency baseCurrency;

  final TransactionRunner _transactionRunner;
  final TransactionRepository _transactionRepository;
  final TransactionGroupRepository _transactionGroupRepository;
  final AccountRepository _accountRepository;
  final TransactionTagRepository _transactionTagRepository;
  final CounterpartyRepository _counterpartyRepository;
  final BookRepository _bookRepository;

  Future<PostedTransactionResult> updateTags(
    UpdateTransactionTagsCommand command,
  ) {
    return _transactionRunner.run(() async {
      final transaction = await _transactionRepository.findCompleteById(
        command.transactionId,
      );
      if (transaction == null) {
        LedgerViolationReason.transactionNotFound.throwException();
      }
      if (transaction.parentTransactionId != null) {
        LedgerViolationReason.parentTransactionRequired.throwException(
          message: '子交易跟随所属交易组标签，请在顶层交易修改。',
        );
      }
      await _transactionTagRepository.replaceTransactionTags(
        transactionId: transaction.id,
        tagIds: command.tagIds,
      );
      return PostedTransactionResult(transactionId: transaction.id);
    });
  }

  /// [tagIds] 为 null 表示本次重写不改标签；非 null 集合表示用该集合
  /// 整体替换交易标签（空集合即清空）。
  Future<PostedTransactionResult> planAndPersistRewrite(
    Future<TransactionGroupRewriteResult> Function() plan, {
    Set<String>? tagIds,
  }) {
    return _transactionRunner.run(() async {
      final result = await _persistRewrite(await plan());
      if (tagIds != null) {
        await _transactionTagRepository.replaceTransactionTags(
          transactionId: result.transactionId,
          tagIds: tagIds,
        );
      }
      return result;
    });
  }

  Future<void> planAndPersistDeletion(
    Future<TransactionDeletionResult> Function() plan,
  ) {
    return _transactionRunner.run(() async {
      await _persistDeletion(await plan());
    });
  }

  /// [tagIds] 非空时随新交易一并写入；空集合跳过写入（新交易本无标签可清）。
  Future<PostedTransactionResult> persistPosting(
    PostingResult posting, {
    Set<String> tagIds = const {},
  }) async {
    return planAndPersistPosting(() async => posting, tagIds: tagIds);
  }

  Future<PostedTransactionResult> planAndPersistPosting(
    Future<PostingResult> Function() plan, {
    Set<String> tagIds = const {},
  }) {
    return _transactionRunner.run(() async {
      final posting = await plan();
      await _assertCounterpartiesExist([posting.transaction]);
      await _assertBooksExist([posting.transaction]);
      _assertBookingBase([posting.transaction]);
      await _transactionRepository.save(posting.transaction);
      await _accountRepository.saveAll(posting.accounts);
      if (tagIds.isNotEmpty) {
        await _transactionTagRepository.replaceTransactionTags(
          transactionId: posting.transaction.id,
          tagIds: tagIds,
        );
      }
      return PostedTransactionResult(transactionId: posting.transaction.id);
    });
  }

  Future<PostedTransactionResult> persistRewrite(
    TransactionGroupRewriteResult rewrite,
  ) async {
    return _transactionRunner.run(() => _persistRewrite(rewrite));
  }

  Future<void> persistDeletion(TransactionDeletionResult deletion) async {
    return _transactionRunner.run(() => _persistDeletion(deletion));
  }

  Future<PostedTransactionResult> _persistRewrite(
    TransactionGroupRewriteResult rewrite,
  ) async {
    await _assertCounterpartiesExist(rewrite.currentGroup.transactions);
    await _assertBooksExist(rewrite.currentGroup.transactions);
    _assertBookingBase(rewrite.currentGroup.transactions);
    await _transactionGroupRepository.applyRewrite(rewrite.plan);
    await _accountRepository.saveAll(rewrite.accounts);
    return PostedTransactionResult(
      transactionId: rewrite.currentTransaction.id,
    );
  }

  Future<void> _persistDeletion(TransactionDeletionResult deletion) async {
    if (deletion.deletesGroup) {
      await _transactionGroupRepository.deleteGroup(
        deletion.targetTransactionId,
      );
    } else {
      await _transactionGroupRepository.deleteChild(
        deletion.targetTransactionId,
      );
    }
    await _accountRepository.saveAll(deletion.accounts);
  }

  Future<PostedTransactionResult> persistUpdate(
    TransactionUpdateResult update,
  ) async {
    return _transactionRunner.run(() async {
      await _assertCounterpartiesExist(update.transactions);
      await _assertBooksExist(update.transactions);
      _assertBookingBase(update.transactions);
      await _transactionRepository.updateAll(update.transactions);
      await _accountRepository.saveAll(update.accounts);
      return PostedTransactionResult(
        transactionId: update.currentTransaction.id,
      );
    });
  }

  Future<void> _assertBooksExist(Iterable<Transaction> transactions) async {
    for (final id
        in transactions.map((transaction) => transaction.bookId).toSet()) {
      if (await _bookRepository.findById(id) == null) {
        throw BusinessException(LedgerErrorCode.bookNotFound);
      }
    }
  }

  void _assertBookingBase(Iterable<Transaction> transactions) {
    for (final tx in transactions) {
      if (tx.bookingRates.baseCurrency != baseCurrency) {
        throw ArgumentError('Booking base currency differs from ledger.');
      }
    }
  }

  Future<void> _assertCounterpartiesExist(
    Iterable<Transaction> transactions,
  ) async {
    final ids = {
      for (final transaction in transactions)
        if (transaction.counterpartyId case final String id) id,
    };
    if (ids.isEmpty) return;
    final counterparties = await _counterpartyRepository.findByIds(ids);
    if (counterparties.length != ids.length) {
      LedgerViolationReason.counterpartyNotFound.throwException(
        message: '对手方不存在或已失效。',
      );
    }
  }
}
