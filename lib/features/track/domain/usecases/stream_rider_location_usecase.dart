import '../../../profile/domain/repositories/order_repository.dart';
import '../entities/rider_location_entity.dart';

class StreamRiderLocationUsecase {
  const StreamRiderLocationUsecase(this._repository);

  final OrderRepository _repository;

  Stream<RiderLocationEntity> call(
    String orderId, {
    void Function(bool isReconnecting)? onConnectionStatusChanged,
  }) =>
      _repository.streamRiderLocation(
        orderId,
        onConnectionStatusChanged: onConnectionStatusChanged,
      );
}
