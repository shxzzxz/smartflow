// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'insurance_overview_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(InsuranceOverviewViewModel)
final insuranceOverviewViewModelProvider =
    InsuranceOverviewViewModelProvider._();

final class InsuranceOverviewViewModelProvider
    extends
        $AsyncNotifierProvider<
          InsuranceOverviewViewModel,
          InsuranceOverviewViewState
        > {
  InsuranceOverviewViewModelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'insuranceOverviewViewModelProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$insuranceOverviewViewModelHash();

  @$internal
  @override
  InsuranceOverviewViewModel create() => InsuranceOverviewViewModel();
}

String _$insuranceOverviewViewModelHash() =>
    r'6610c0b78f336ef1703307d635950783997849b0';

abstract class _$InsuranceOverviewViewModel
    extends $AsyncNotifier<InsuranceOverviewViewState> {
  FutureOr<InsuranceOverviewViewState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<InsuranceOverviewViewState>,
              InsuranceOverviewViewState
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<InsuranceOverviewViewState>,
                InsuranceOverviewViewState
              >,
              AsyncValue<InsuranceOverviewViewState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
