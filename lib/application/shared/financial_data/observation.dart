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
  const Observation.found(T this.value, {ReadMethod method = ReadMethod.online})
    : readMethod = method,
      status = ObservationStatus.found;
  const Observation.absent()
    : value = null,
      readMethod = null,
      status = ObservationStatus.absent;
  const Observation.unsupported()
    : value = null,
      readMethod = null,
      status = ObservationStatus.unsupported;
  const Observation.unavailable()
    : value = null,
      readMethod = null,
      status = ObservationStatus.unavailable;
  final ReadMethod? readMethod;
  final T? value;
  final ObservationStatus status;
}
