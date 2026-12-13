import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:rational/rational.dart';
import '../../../app/investment_providers.dart';
import '../../../app/financial_data_providers.dart';
import '../../../app/ledger_configuration_provider.dart';
import '../../../app/provider.dart' show idGeneratorProvider;
import '../../../application/investment/investment_command_api.dart';
import '../../../application/investment/investment_query_api.dart';
import '../../../application/ledger/ledger_query_api.dart';
import '../../../application/shared/financial_data/security_data.dart';
import '../../../core/money/booking_rates.dart';
import '../../../core/money/money.dart';
import '../../../core/money/currency.dart';
import '../../shared/view_model/action_guard.dart';
import '../../shared/view_model/book_selection_view_model.dart';
import '../../shared/view_model/ui_action_outcome.dart';
import '../presentation/investment_labels.dart';
import '../presentation/investment_form_validation.dart';
import '../presentation/investment_trade_input.dart';

enum InvestmentFormMode { platform, account, holding, activity, product }

typedef InvestmentFormTarget = ({
  InvestmentFormMode mode,
  String? platformId,
  String? productId,
  HoldingVenue? venue,
  String? activityId,
  InvestmentActivityKind? kind,
});

class InvestmentFormInitialValues {
  const InvestmentFormInitialValues({
    this.name = '',
    this.code = '',
    this.quantity = '',
    this.total = '',
    this.fee = '',
    this.note = '',
    this.externalPrincipal = '',
    this.platformPrincipal = '',
    this.rates = const {},
  });

  final String name, code, quantity, total, fee, note;
  final String externalPrincipal, platformPrincipal;
  final Map<Currency, String> rates;
}

class InvestmentFormState {
  const InvestmentFormState({
    this.loading = true,
    this.submitting = false,
    this.readOnly = false,
    this.error,
    this.snapshot,
    this.activity,
    this.product,
    this.accounts = const [],
    this.nameSuggestion,
    this.nameLookupFailed = false,
    this.rateSuggestions = const {},
    this.initialValues = const InvestmentFormInitialValues(),
    this.productKind = InvestmentProductKind.stock,
    this.currency = Currency.cny,
    this.exchange,
    this.venue = HoldingVenue.exchange,
    this.occurredAt,
    this.platformId,
    this.selectedProductId,
    this.settlementAccountId,
    this.mode = InvestmentFormMode.holding,
    this.baseCurrency = Currency.cny,
  });
  final bool loading;
  final bool submitting;
  final bool readOnly;
  final String? error;
  final InvestmentSnapshot? snapshot;
  final InvestmentActivity? activity;
  final InvestmentProduct? product;
  final List<Account> accounts;
  final String? nameSuggestion;
  final bool nameLookupFailed;
  final Map<Currency, String> rateSuggestions;
  final InvestmentFormInitialValues initialValues;
  final InvestmentProductKind productKind;
  final Currency currency;
  final SecurityExchange? exchange;
  final HoldingVenue venue;
  final DateTime? occurredAt;
  final String? platformId, selectedProductId, settlementAccountId;
  final InvestmentFormMode mode;
  final Currency baseCurrency;

  Set<Currency> get rateCurrencies => {
    if (mode == InvestmentFormMode.platform) ...[
      Currency.cny,
      Currency.hkd,
      Currency.usd,
    ] else
      currency,
    if (settlementAccount case final account?) account.balance.currency,
  }..remove(baseCurrency);

  InvestmentProduct? get selectedProduct => snapshot?.products
      .where((product) => product.id == selectedProductId)
      .firstOrNull;

  Account? get settlementAccount => accounts
      .where((account) => account.id == settlementAccountId)
      .firstOrNull;

  List<Account> get settlementAccounts {
    final platformAccount = snapshot?.accounts
        .where(
          (account) =>
              account.platformId == platformId && account.currency == currency,
        )
        .firstOrNull;
    return accounts
        .where((account) => account.id != platformAccount?.id)
        .toList();
  }

  InvestmentFormState copy({
    bool? loading,
    bool? submitting,
    String? error,
    String? nameSuggestion,
    bool? nameLookupFailed,
    Map<Currency, String>? rates,
    InvestmentProductKind? productKind,
    Currency? currency,
    HoldingVenue? venue,
    SecurityExchange? Function()? exchange,
    DateTime? occurredAt,
    String? Function()? platformId,
    String? Function()? selectedProductId,
    String? Function()? settlementAccountId,
  }) => InvestmentFormState(
    loading: loading ?? this.loading,
    submitting: submitting ?? this.submitting,
    readOnly: readOnly,
    error: error,
    snapshot: snapshot,
    activity: activity,
    product: product,
    accounts: accounts,
    nameSuggestion: nameSuggestion,
    nameLookupFailed: nameLookupFailed ?? this.nameLookupFailed,
    rateSuggestions: rates ?? rateSuggestions,
    initialValues: initialValues,
    productKind: productKind ?? this.productKind,
    currency: currency ?? this.currency,
    exchange: exchange == null ? this.exchange : exchange(),
    venue: venue ?? this.venue,
    occurredAt: occurredAt ?? this.occurredAt,
    platformId: platformId == null ? this.platformId : platformId(),
    selectedProductId: selectedProductId == null
        ? this.selectedProductId
        : selectedProductId(),
    settlementAccountId: settlementAccountId == null
        ? this.settlementAccountId
        : settlementAccountId(),
    mode: mode,
    baseCurrency: baseCurrency,
  );
}

class InvestmentFormInput {
  const InvestmentFormInput({
    required this.name,
    required this.code,
    required this.quantity,
    required this.total,
    required this.price,
    required this.fee,
    required this.note,
    required this.rates,
    required this.cash,
    this.externalPrincipal = '',
    this.platformPrincipal = '',
  });
  final String name, code, quantity, total, price, fee, note;
  final Map<Currency, String> rates;
  final Map<Currency, String> cash;
  final String externalPrincipal, platformPrincipal;
}

final investmentFormViewModelProvider = NotifierProvider.autoDispose
    .family<InvestmentFormViewModel, InvestmentFormState, InvestmentFormTarget>(
      InvestmentFormViewModel.new,
    );

class InvestmentFormViewModel extends Notifier<InvestmentFormState> {
  InvestmentFormViewModel(this.target);
  final InvestmentFormTarget target;
  final _logger = Logger('feature.investment.form');
  late String _id;
  late String _productId;
  int _nameVersion = 0;
  int _ratesVersion = 0;
  String? _bookId;
  Future<void>? _initialization;
  String? _lastLookupKey;

  @override
  InvestmentFormState build() {
    _id = ref.read(idGeneratorProvider).newId();
    _productId = ref.read(idGeneratorProvider).newId();
    Future.microtask(initialize);
    return InvestmentFormState(
      mode: target.mode,
      platformId: target.platformId,
      venue: target.venue ?? HoldingVenue.exchange,
      occurredAt: DateTime.now(),
    );
  }

  Future<void> initialize() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    final outcome = await guardUiAction(
      _logger,
      'Load investment form',
      () async {
        final data = await ref
            .read(investmentFormQueryServiceProvider)
            .read(
              activityId: target.activityId,
              platformId: target.platformId,
              productId: target.productId,
              venue: target.venue,
            );
        final snapshot = data.snapshot;
        final activity = data.activity;
        final productId = activity?.key.productId ?? target.productId;
        final product = snapshot.products
            .where((p) => p.id == productId)
            .firstOrNull;
        final platform = snapshot.platforms
            .where((platform) => platform.id == target.platformId)
            .firstOrNull;
        final initialRates = {
          if (activity != null)
            ...{
              ...activity.rates.rates,
              ...?activity.settlement?.rates.rates,
            }.map((currency, rate) => MapEntry(currency, rate.toString())),
        };
        _bookId =
            activity?.bookId ??
            (await ref.read(bookSelectionViewModelProvider.notifier).snapshot())
                .currentBook
                .id;
        return InvestmentFormState(
          loading: false,
          mode: target.mode,
          baseCurrency: ref.read(ledgerBaseCurrencyProvider),
          readOnly: data.readOnly,
          snapshot: snapshot,
          activity: activity,
          product: product,
          accounts: data.accounts,
          initialValues: InvestmentFormInitialValues(
            name: target.mode == InvestmentFormMode.platform
                ? platform?.name ?? ''
                : product?.name ?? '',
            code: product?.code ?? '',
            quantity: activity == null
                ? ''
                : investmentQuantity(activity.quantity),
            total: activity?.amount.format() ?? '',
            fee: activity?.fee.format() ?? '',
            note: activity?.note ?? '',
            externalPrincipal:
                activity?.settlement?.externalAmount.format() ?? '',
            platformPrincipal:
                activity?.settlement?.platformAmount.format() ?? '',
            rates: Map.unmodifiable(initialRates),
          ),
          productKind: product?.kind ?? InvestmentProductKind.stock,
          currency: product?.currency ?? Currency.cny,
          exchange: product?.exchange,
          venue: activity?.key.venue ?? target.venue ?? HoldingVenue.exchange,
          occurredAt: activity?.occurredAt.toLocal() ?? state.occurredAt,
          platformId: activity?.key.platformId ?? target.platformId,
          settlementAccountId: activity?.settlement?.accountId,
          rateSuggestions: Map.unmodifiable(initialRates),
        );
      },
    );
    if (!ref.mounted) return;
    switch (outcome) {
      case UiActionSuccess(:final value):
        state = value;
        if (value.activity == null) _suggestCurrentRates();
      case UiActionFailure(:final error):
        state = InvestmentFormState(loading: false, error: error.message);
    }
  }

  void selectPlatform(String? platformId) {
    state = state.copy(platformId: () => platformId);
  }

  void selectProduct(String? productId) {
    final product = state.snapshot?.products
        .where((product) => product.id == productId)
        .firstOrNull;
    cancelNameLookup();
    state = state.copy(
      selectedProductId: () => product?.id,
      productKind: product?.kind,
      currency: product?.currency,
      exchange: () => product?.exchange,
      venue: product?.kind == InvestmentProductKind.stock
          ? HoldingVenue.exchange
          : null,
    );
    _suggestCurrentRates();
  }

  void changeExchange(SecurityExchange? exchange) {
    cancelNameLookup();
    _lastLookupKey = null;
    state = state.copy(exchange: () => exchange);
  }

  void changeProductKind(InvestmentProductKind kind) {
    cancelNameLookup();
    state = state.copy(
      productKind: kind,
      venue: kind == InvestmentProductKind.stock ? HoldingVenue.exchange : null,
    );
  }

  void changeVenue(HoldingVenue venue) {
    cancelNameLookup();
    state = state.copy(venue: venue);
  }

  void changeCurrency(Currency currency) {
    state = state.copy(currency: currency);
    _suggestCurrentRates();
  }

  void changeOccurredAt(DateTime date) => state = state.copy(occurredAt: date);

  void selectSettlementAccount(String? accountId) {
    state = state.copy(settlementAccountId: () => accountId);
    _suggestCurrentRates();
  }

  void _suggestCurrentRates() => suggestRates(state.rateCurrencies);

  Future<void> lookupName(String code) async {
    final normalized = code.trim().toUpperCase();
    final offExchange =
        state.productKind == InvestmentProductKind.fund &&
        state.venue == HoldingVenue.offExchange;
    final exchange = state.exchange;
    final key =
        '${state.productKind.name}:$normalized:${offExchange ? 'off_exchange' : exchange?.code}';
    if (_lastLookupKey == key) return;
    _lastLookupKey = key;
    final version = ++_nameVersion;
    state = state.copy(nameLookupFailed: false);
    if (normalized.isEmpty || !offExchange && exchange == null) return;
    final service = ref.read(marketDataAppServiceProvider);
    final Observation<Object> result;
    if (state.productKind == InvestmentProductKind.stock) {
      result = await service.getStockInfo(
        StockRef(code: normalized, exchange: exchange!),
      );
    } else {
      result = await service.getFundInfo(
        offExchange
            ? OffExchangeFundRef(code: normalized)
            : ExchangeFundRef(code: normalized, exchange: exchange!),
      );
    }
    if (ref.mounted && version == _nameVersion) {
      state = state.copy(
        nameSuggestion: switch (result.value) {
          StockInfo info => info.name,
          FundInfo info => info.name,
          _ => null,
        },
        nameLookupFailed: result.status == ObservationStatus.unavailable,
      );
    }
  }

  void cancelNameLookup() {
    _nameVersion++;
    if (state.nameLookupFailed) state = state.copy(nameLookupFailed: false);
  }

  Future<void> suggestRates(Set<Currency> currencies) async {
    final version = ++_ratesVersion;
    final base = ref.read(ledgerBaseCurrencyProvider);
    final result = <Currency, String>{};
    for (final c in currencies) {
      final rate = await ref
          .read(exchangeRateAppServiceProvider)
          .currentBookingQuote(c, base);
      if (rate != null) result[c] = rate.rate.toString();
    }
    if (ref.mounted && version == _ratesVersion) {
      state = state.copy(rates: {...state.rateSuggestions, ...result});
    }
  }

  Future<UiActionOutcome<String>> submit(InvestmentFormInput input) async {
    if (state.loading || state.snapshot == null) {
      return const UiActionOutcome.failure(
        UiError(code: 'investment.unavailable', message: '投资表单尚未加载。'),
      );
    }
    if (state.readOnly) {
      return const UiActionOutcome.failure(
        UiError(code: 'investment.unavailable', message: '归档持仓只读，请先恢复后再更正。'),
      );
    }
    if (state.submitting) {
      return const UiActionOutcome.failure(
        UiError(code: 'busy', message: '正在保存。'),
      );
    }
    state = state.copy(submitting: true);
    final outcome = await guardUiAction(
      _logger,
      'Save investment form',
      () async {
        final platforms = ref.read(investmentPlatformAppServiceProvider);
        final products = ref.read(investmentProductAppServiceProvider);
        final holdings = ref.read(investmentHoldingAppServiceProvider);
        final base = ref.read(ledgerBaseCurrencyProvider);
        final holdingPlatformId = state.platformId;
        if ((target.mode == InvestmentFormMode.platform ||
                target.mode == InvestmentFormMode.product ||
                (target.mode == InvestmentFormMode.holding &&
                    state.selectedProductId == null)) &&
            input.name.trim().isEmpty) {
          invalidInvestment('请输入名称。');
        }
        if (target.mode == InvestmentFormMode.holding &&
            !state.snapshot!.platforms.any(
              (platform) =>
                  platform.id == holdingPlatformId && !platform.archived,
            )) {
          invalidInvestment('请选择可用的交易平台。');
        }
        BookingRates rates(Set<Currency> currencies, {BookingRates? prior}) {
          final values = <Currency, Rational>{};
          for (final c in currencies) {
            if (c == base) continue;
            final text = input.rates[c]?.trim();
            Rational? value;
            try {
              if (text != null && text.isNotEmpty) {
                value = parseInvestmentRate(text);
              }
            } on FormatException {
              invalidInvestment('${c.code} 入账汇率无效。');
            }
            value ??= prior?.rates[c];
            if (value == null || value.signum <= 0) {
              invalidInvestment('请输入 ${c.code} 到 ${base.code} 的正入账汇率。');
            }
            values[c] = value;
          }
          return BookingRates(base, values);
        }

        Money parse(String text, Currency currency, {bool zero = false}) {
          final money = Money.tryParse(
            text.trim().isEmpty && zero ? '0' : text,
            currency: currency,
          );
          if (money == null || money.minorUnits < 0) {
            invalidInvestment('金额无效，请核对 ${currency.code} 的最小单位。');
          }
          return money;
        }

        if (target.mode == InvestmentFormMode.platform) {
          if (target.platformId case final platformId?) {
            await platforms.renamePlatform(platformId, input.name);
            return platformId;
          }
          final cash = {
            for (final e in input.cash.entries)
              if (const {
                Currency.cny,
                Currency.hkd,
                Currency.usd,
              }.contains(e.key))
                e.key: parse(e.value, e.key, zero: true),
          };
          return platforms.createPlatform(
            CreateInvestmentPlatformCommand(
              name: input.name,
              openingCash: cash,
              rates: rates({
                for (final e in cash.entries)
                  if (e.value.minorUnits != 0) e.key,
              }),
            ),
          );
        }
        if (target.mode == InvestmentFormMode.account) {
          final cash = parse(
            input.cash[state.currency] ?? '',
            state.currency,
            zero: true,
          );
          await platforms.addAccount(
            AddInvestmentAccountCommand(
              platformId: target.platformId!,
              currency: state.currency,
              openingCash: cash,
              rates: rates({if (cash.minorUnits != 0) state.currency}),
            ),
          );
          return target.platformId!;
        }
        if (target.mode == InvestmentFormMode.product) {
          final old = state.product!;
          await products.reviseProduct(
            ReviseInvestmentProductCommand(
              id: old.id,
              code: input.code,
              name: input.name,
              exchange: state.exchange,
            ),
          );
          return old.id;
        }
        final old = state.activity;
        final selected = state.snapshot!.products
            .where((p) => p.id == state.selectedProductId)
            .firstOrNull;
        final product =
            state.product ??
            selected ??
            InvestmentProduct(
              id: _productId,
              code: InvestmentProduct.normalizeCode(input.code, state.currency),
              name: input.name,
              currency: state.currency,
              kind: state.productKind,
              exchange: state.exchange,
            );
        final currency = product.currency;
        final kind = old?.kind ?? target.kind ?? InvestmentActivityKind.opening;
        final venue = state.venue;
        final trade = switch (kind) {
          InvestmentActivityKind.opening ||
          InvestmentActivityKind.buy ||
          InvestmentActivityKind.sell ||
          InvestmentActivityKind.rights => resolveInvestmentTrade(
            quantity: input.quantity,
            total: input.total,
            price: input.price,
            currency: currency,
            opening: kind == InvestmentActivityKind.opening,
          ),
          InvestmentActivityKind.bonus => resolveInvestmentTrade(
            quantity: input.quantity,
            total: '0',
            price: '',
            currency: currency,
            opening: true,
          ),
          _ => (quantity: 0, amount: parse(input.total, currency)),
        };
        final fee = parse(input.fee, currency, zero: true);
        BookingRates booking;
        InvestmentSettlement? settlement;
        if (state.settlementAccountId case final accountId?) {
          final external = state.accounts.firstWhere((a) => a.id == accountId);
          final defaultPrincipal = kind == InvestmentActivityKind.buy
              ? trade.amount + fee
              : trade.amount - fee;
          final platformPrincipal = input.platformPrincipal.trim().isEmpty
              ? defaultPrincipal
              : parse(input.platformPrincipal, currency);
          final externalPrincipal =
              input.externalPrincipal.trim().isEmpty &&
                  external.balance.currency == currency
              ? platformPrincipal
              : parse(input.externalPrincipal, external.balance.currency);
          final involvesBase =
              currency == base || external.balance.currency == base;
          final confirmed = rates({
            if (!involvesBase) currency,
            if (!involvesBase) external.balance.currency,
          }, prior: old?.settlement?.rates ?? old?.rates);
          final values = {...confirmed.rates};
          if (currency == base && external.balance.currency != base) {
            values[external.balance.currency] = BookingRates.confirmedRate(
              externalPrincipal,
              platformPrincipal,
            );
          } else if (external.balance.currency == base && currency != base) {
            values[currency] = BookingRates.confirmedRate(
              platformPrincipal,
              externalPrincipal,
            );
          }
          settlement = InvestmentSettlement(
            accountId: accountId,
            externalAmount: externalPrincipal,
            platformAmount: platformPrincipal,
            rates: BookingRates(base, values),
          );
        }
        booking = settlement == null
            ? rates({currency}, prior: old?.rates)
            : BookingRates(base, {
                currency: settlement.rates.rateFor(currency),
              });
        final activityRates = settlement == null
            ? booking
            : BookingRates(base, {
                ...booking.rates,
                currency: settlement.rates.rateFor(currency),
              });
        if (target.mode == InvestmentFormMode.holding) {
          final saved = await holdings.openHolding(
            OpenInvestmentHoldingCommand(
              platformId: holdingPlatformId!,
              product: InvestmentProductDraft(
                id: product.id,
                code: product.code,
                name: product.name,
                currency: product.currency,
                kind: product.kind,
                exchange: product.exchange,
              ),
              venue: venue,
              activityId: _id,
              bookId: _bookId!,
              occurredAt: state.occurredAt!,
              quantity: trade.quantity,
              cost: trade.amount,
              rates: activityRates,
            ),
          );
          return saved.id;
        }
        final draft = InvestmentActivityDraft(
          id: old?.id ?? _id,
          key:
              old?.key ??
              (
                platformId: target.platformId!,
                productId: product.id,
                venue: venue,
              ),
          bookId: _bookId!,
          kind: kind,
          occurredAt: state.occurredAt!,
          quantity: trade.quantity,
          amount: trade.amount,
          fee: fee,
          rates: activityRates,
          settlement: settlement,
          note: input.note.trim().isEmpty ? null : input.note.trim(),
        );
        final saved = old == null
            ? await holdings.createActivity(
                CreateInvestmentActivityCommand(draft),
              )
            : await holdings.reviseActivity(
                ReviseInvestmentActivityCommand(activity: draft),
              );
        return saved.id;
      },
    );
    if (ref.mounted) {
      state = state.copy(
        submitting: false,
        error: outcome is UiActionFailure<String>
            ? outcome.error.message
            : null,
      );
    }
    return outcome;
  }
}
