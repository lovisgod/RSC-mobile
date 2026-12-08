import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/sse_decoder.dart';
import '../../../track/data/models/rider_location_model.dart';
import '../../../track/domain/entities/rider_location_entity.dart';
import '../../domain/entities/order_history_entity.dart';
import '../../domain/repositories/order_repository.dart';
import '../models/order_detail_model.dart';
import '../models/order_summary_model.dart';
import '../models/reorder_response_model.dart';

class OrderRepositoryImpl implements OrderRepository {
  final DioClient _client;

  const OrderRepositoryImpl(this._client);

  @override
  Future<List<OrderHistoryEntity>> getOrders() async {
    try {
      final response = await _client.dio.get(ApiConstants.orders);
      // Confirmed shape: { "data": { "orders": [...], "total": n, ... } }.
      // Pagination fields (limit/offset/hasNext/hasPrevious) are ignored
      // for now — the first page is enough for the current UI.
      final dataMap = response.data['data'] as Map<String, dynamic>? ?? {};
      final list = dataMap['orders'] as List? ?? [];
      final total = (dataMap['total'] as num?)?.toInt() ?? 0;
      debugPrint('[RSC Orders] Total orders: $total (showing ${list.length})');

      final orders = list
          .whereType<Map<String, dynamic>>()
          .map((json) => OrderSummaryModel.fromJson(json).toEntity())
          .toList();
      debugPrint('[RSC Orders] Parsed ${orders.length} orders');
      debugPrint(
        '[RSC Orders] Active orders: '
        '${orders.where((o) => o.isActive).length}',
      );
      return orders;
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<OrderHistoryEntity> getOrderById(String id) async {
    try {
      final response = await _client.dio.get(ApiConstants.orderById(id));
      final data = response.data['data'] as Map<String, dynamic>;
      return OrderDetailModel.fromJson(data).toEntity();
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<ReorderResponseModel> getReorderDetails(String orderId) async {
    try {
      final response = await _client.dio.get(ApiConstants.reorderPath(orderId));
      final data = response.data['data'] as Map<String, dynamic>;
      return ReorderResponseModel.fromJson(data);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<RiderLocationEntity?> getRiderLocation(String orderId) async {
    try {
      final response = await _client.dio.get(
        ApiConstants.riderLocation.replaceAll('{id}', orderId),
      );
      final data = response.data['data'] as Map<String, dynamic>?;
      if (data == null) return null;
      return RiderLocationModel.fromJson(data).toEntity();
    } catch (_) {
      // 404 = no rider assigned yet; any other failure is swallowed too —
      // the next poll tick simply tries again.
      return null;
    }
  }

  @override
  Stream<RiderLocationEntity> streamRiderLocation(
    String orderId, {
    void Function(bool isReconnecting)? onConnectionStatusChanged,
  }) {
    late final StreamController<RiderLocationEntity> controller;
    final cancelToken = CancelToken();
    final cancelSignal = Completer<void>();
    var stopped = false;
    var attempt = 0;

    Future<void> run() async {
      while (!stopped) {
        try {
          debugPrint(
            '[RSC RiderLocationStream] Connecting (attempt ${attempt + 1}) '
            'for order $orderId',
          );
          final response = await _client.dio.get<ResponseBody>(
            ApiConstants.riderLocationStream(orderId),
            cancelToken: cancelToken,
            options: Options(
              responseType: ResponseType.stream,
              headers: const {'Accept': 'text/event-stream'},
            ),
          );
          debugPrint(
            '[RSC RiderLocationStream] Connected for order $orderId',
          );
          attempt = 0;
          onConnectionStatusChanged?.call(false);

          final decoder = SseDecoder();
          await for (final bytes in response.data!.stream) {
            if (stopped) break;
            final text = utf8.decode(bytes, allowMalformed: true);
            for (final payload in decoder.addChunk(text)) {
              dynamic decoded;
              try {
                decoded = jsonDecode(payload);
              } on FormatException {
                // The backend sends plain-text error messages (e.g. "Order
                // not found") as a bare `data:` line rather than JSON — call
                // that out distinctly so it isn't mistaken for a client-side
                // parsing bug when read back in the logs.
                debugPrint(
                  '[RSC RiderLocationStream] Backend sent a non-JSON event '
                  '(likely a rejection) for order $orderId: $payload',
                );
                continue;
              }
              try {
                // Logged raw (pre-model) so a missing/null lat-lng in the
                // backend's payload is visible as such, rather than being
                // silently indistinguishable from a real (0, 0) fix once
                // RiderLocationModel's `?? 0` fallback has already applied.
                debugPrint('[RSC RiderLocationStream] Raw payload: $decoded');
                // Each event is wrapped as {"data": {...}} — unwrap before
                // handing it to the model, which expects flat fields.
                final data =
                    (decoded as Map<String, dynamic>)['data']
                        as Map<String, dynamic>?;
                if (data == null) {
                  debugPrint(
                    '[RSC RiderLocationStream] Payload missing "data": '
                    '$decoded',
                  );
                  continue;
                }
                final location = RiderLocationModel.fromJson(data).toEntity();
                debugPrint(
                  '[RSC RiderLocationStream] Fix: ${location.latitude}, '
                  '${location.longitude} @ ${location.recordedAt}',
                );
                if (!stopped) controller.add(location);
              } catch (e) {
                debugPrint(
                  '[RSC RiderLocationStream] Failed to parse event: '
                  '$payload: $e',
                );
              }
            }
          }
          if (!stopped) {
            debugPrint(
              '[RSC RiderLocationStream] Closed by server for order '
              '$orderId — reconnecting.',
            );
          }
        } on DioException catch (e) {
          if (e.type == DioExceptionType.cancel) {
            stopped = true;
            break;
          }
          if (e.response?.statusCode == 401) {
            debugPrint(
              '[RSC RiderLocationStream] Unauthorized — stopping (session '
              'expiry is handled globally).',
            );
            stopped = true;
            break;
          }
          debugPrint(
            '[RSC RiderLocationStream] Connection error '
            '(status ${e.response?.statusCode}): ${e.response?.data}',
          );
        } catch (e) {
          debugPrint('[RSC RiderLocationStream] Unexpected stream error: $e');
        }

        if (stopped) break;
        attempt++;
        onConnectionStatusChanged?.call(true);
        final delay = _riderLocationStreamBackoff(attempt);
        debugPrint(
          '[RSC RiderLocationStream] Reconnecting in ${delay.inSeconds}s '
          '(attempt ${attempt + 1}) for order $orderId',
        );
        await Future.any<void>([
          Future<void>.delayed(delay),
          cancelSignal.future,
        ]);
      }
      debugPrint('[RSC RiderLocationStream] Stopped for order $orderId');
      await controller.close();
    }

    controller = StreamController<RiderLocationEntity>(
      onListen: () => unawaited(run()),
      onCancel: () {
        stopped = true;
        cancelToken.cancel('Rider location stream cancelled.');
        if (!cancelSignal.isCompleted) cancelSignal.complete();
      },
    );
    return controller.stream;
  }

  // 2s, 4s, 8s, 16s, capped at 30s from the 5th attempt onward.
  Duration _riderLocationStreamBackoff(int attempt) {
    const delaysSeconds = [2, 4, 8, 16, 30];
    final maxIndex = delaysSeconds.length - 1;
    final rawIndex = attempt - 1;
    final index = rawIndex < 0
        ? 0
        : (rawIndex > maxIndex ? maxIndex : rawIndex);
    return Duration(seconds: delaysSeconds[index]);
  }

  Exception _mapError(DioException e) {
    final error = e.error;
    // 401 handling (session expiry) is centralized in SessionInterceptor.
    if (error is ServerException) return AuthException(error.message);
    if (error is NetworkException) return AuthException(error.message);
    return const AuthException('Something went wrong. Please try again.');
  }
}
