import '../../../track/domain/entities/rider_location_entity.dart';
import '../../data/models/reorder_response_model.dart';
import '../entities/order_history_entity.dart';

abstract class OrderRepository {
  Future<List<OrderHistoryEntity>> getOrders();
  Future<OrderHistoryEntity> getOrderById(String id);

  /// Reorder details for a past order — current-menu item ids/quantities/
  /// modifiers plus the delivery address/coordinates used on that order.
  Future<ReorderResponseModel> getReorderDetails(String orderId);

  /// Latest rider GPS ping for an order. Null when no rider is assigned yet
  /// (404) or on any failure — this is a silent polling fallback.
  Future<RiderLocationEntity?> getRiderLocation(String orderId);

  /// Subscribes to the live SSE feed of rider GPS fixes for the given order.
  /// Never errors out or completes on its own — connection failures are
  /// logged and retried with backoff internally; cancelling the returned
  /// subscription is the only way to stop it. [onConnectionStatusChanged],
  /// if given, is called with `true` when a connection attempt fails and a
  /// reconnect is scheduled, and `false` once a (re)connection succeeds —
  /// purely for UI visibility, callers must not rely on it for correctness.
  Stream<RiderLocationEntity> streamRiderLocation(
    String orderId, {
    void Function(bool isReconnecting)? onConnectionStatusChanged,
  });
}
