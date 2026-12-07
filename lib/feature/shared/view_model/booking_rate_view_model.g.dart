// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'booking_rate_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// One draft per form and currency; quote refreshes preserve user confirmations.

@ProviderFor(BookingRateViewModel)
final bookingRateViewModelProvider = BookingRateViewModelFamily._();

/// One draft per form and currency; quote refreshes preserve user confirmations.
final class BookingRateViewModelProvider
    extends $NotifierProvider<BookingRateViewModel, BookingRateState> {
  /// One draft per form and currency; quote refreshes preserve user confirmations.
  BookingRateViewModelProvider._({
    required BookingRateViewModelFamily super.from,
    required ({Object scope, Currency currency, BookingRates? historicalRates})
    super.argument,
  }) : super(
         retry: null,
         name: r'bookingRateViewModelProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$bookingRateViewModelHash();

  @override
  String toString() {
    return r'bookingRateViewModelProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  BookingRateViewModel create() => BookingRateViewModel();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BookingRateState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BookingRateState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is BookingRateViewModelProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$bookingRateViewModelHash() =>
    r'2dccfa2301ff721431277da76952eabb1048caad';

/// One draft per form and currency; quote refreshes preserve user confirmations.

final class BookingRateViewModelFamily extends $Family
    with
        $ClassFamilyOverride<
          BookingRateViewModel,
          BookingRateState,
          BookingRateState,
          BookingRateState,
          ({Object scope, Currency currency, BookingRates? historicalRates})
        > {
  BookingRateViewModelFamily._()
    : super(
        retry: null,
        name: r'bookingRateViewModelProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One draft per form and currency; quote refreshes preserve user confirmations.

  BookingRateViewModelProvider call({
    required Object scope,
    required Currency currency,
    BookingRates? historicalRates,
  }) => BookingRateViewModelProvider._(
    argument: (
      scope: scope,
      currency: currency,
      historicalRates: historicalRates,
    ),
    from: this,
  );

  @override
  String toString() => r'bookingRateViewModelProvider';
}

/// One draft per form and currency; quote refreshes preserve user confirmations.

abstract class _$BookingRateViewModel extends $Notifier<BookingRateState> {
  late final _$args =
      ref.$arg
          as ({Object scope, Currency currency, BookingRates? historicalRates});
  Object get scope => _$args.scope;
  Currency get currency => _$args.currency;
  BookingRates? get historicalRates => _$args.historicalRates;

  BookingRateState build({
    required Object scope,
    required Currency currency,
    BookingRates? historicalRates,
  });
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<BookingRateState, BookingRateState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<BookingRateState, BookingRateState>,
              BookingRateState,
              Object?,
              Object?
            >;
    return element.handleCreate(
      ref,
      () => build(
        scope: _$args.scope,
        currency: _$args.currency,
        historicalRates: _$args.historicalRates,
      ),
    );
  }
}
