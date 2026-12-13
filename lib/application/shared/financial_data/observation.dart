import '../../../domain/shared/financial_data/data_provider.dart';
export '../../../domain/shared/financial_data/data_provider.dart';

enum ReadMethod { local, online }

class QueryTarget {
  const QueryTarget.local() : provider = null;
  const QueryTarget.online(DataProvider this.provider);
  final DataProvider? provider;
}

enum ObservationStatus { found, absent, unavailable, unsupported }

class Observation<T extends Object> {
  const Observation.found(
    T this.value, {
    ReadMethod method = ReadMethod.online,
    this.source,
    this.fetchedAt,
  }) : readMethod = method,
       reason = null,
       status = ObservationStatus.found;
  const Observation.absent()
    : value = null,
      source = null,
      fetchedAt = null,
      reason = null,
      readMethod = null,
      status = ObservationStatus.absent;
  const Observation.unsupported()
    : value = null,
      source = null,
      fetchedAt = null,
      reason = null,
      readMethod = null,
      status = ObservationStatus.unsupported;
  const Observation.unavailable({this.reason})
    : value = null,
      source = null,
      fetchedAt = null,
      readMethod = null,
      status = ObservationStatus.unavailable;
  final ReadMethod? readMethod;
  final T? value;
  final ObservationStatus status;
  final DataProvider? source;
  final DateTime? fetchedAt;
  final String? reason;
}
