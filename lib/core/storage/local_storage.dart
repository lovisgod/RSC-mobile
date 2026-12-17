import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/storage_keys.dart';
import '../../features/auth/domain/entities/user_entity.dart';
import '../../features/favorites/domain/entities/favorite_menu_item.dart';

/// How far the "rate your order" prompt got for one order.
enum RatingPromptStatus {
  /// The sheet opened automatically once; the home card may still show.
  prompted,

  /// Rated or declined — never ask again.
  handled,
}

class LocalStorage {
  final FlutterSecureStorage _storage;

  const LocalStorage(this._storage);

  Future<void> saveUser(UserEntity user) async {
    await _storage.write(key: StorageKeys.userId, value: user.id);
    await _storage.write(key: StorageKeys.userRole, value: user.role);
  }

  /// Null means the user has never logged in on this device (guest).
  Future<String?> getUserId() => _storage.read(key: StorageKeys.userId);

  Future<UserEntity?> getUser() async {
    final id = await _storage.read(key: StorageKeys.userId);
    final role = await _storage.read(key: StorageKeys.userRole);
    if (id != null && role != null) {
      return UserEntity(id: id, role: role);
    }
    return null;
  }

  Future<void> clearAll() => _storage.deleteAll();

  /// Clears everything except which orders were already prompted for rating,
  /// so logging back in doesn't ask about the same orders again.
  Future<void> clearSession() async {
    final ratingStatuses = await _storage.read(
      key: StorageKeys.ratingPromptStatuses,
    );
    await _storage.deleteAll();
    if (ratingStatuses != null) {
      await _storage.write(
        key: StorageKeys.ratingPromptStatuses,
        value: ratingStatuses,
      );
    }
  }

  // ─── Rating prompts ─────────────────────────────────────────────────────────

  static const _maxRatingPromptStatuses = 50;

  Future<Map<String, RatingPromptStatus>> getRatingPromptStatuses() async {
    final raw = await _storage.read(key: StorageKeys.ratingPromptStatuses);
    if (raw == null) return {};
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return json.map(
        (id, name) =>
            MapEntry(id, RatingPromptStatus.values.byName(name as String)),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> saveRatingPromptStatus(
    String orderId,
    RatingPromptStatus status,
  ) async {
    final statuses = await getRatingPromptStatuses();
    // Re-insert at the end so the oldest entries are the ones trimmed.
    statuses.remove(orderId);
    statuses[orderId] = status;
    while (statuses.length > _maxRatingPromptStatuses) {
      statuses.remove(statuses.keys.first);
    }
    await _storage.write(
      key: StorageKeys.ratingPromptStatuses,
      value: jsonEncode(statuses.map((id, s) => MapEntry(id, s.name))),
    );
  }

  // ─── Notification-driven order refresh fallback ────────────────────────────

  Future<void> savePendingOrderNotificationRefresh(String? orderId) =>
      _storage.write(
        key: StorageKeys.pendingOrderNotificationRefresh,
        value: orderId ?? '',
      );

  Future<String?> takePendingOrderNotificationRefresh() async {
    final orderId = await _storage.read(
      key: StorageKeys.pendingOrderNotificationRefresh,
    );
    await _storage.delete(key: StorageKeys.pendingOrderNotificationRefresh);
    return orderId;
  }

  // ─── Favorite menu items ────────────────────────────────────────────────────

  Future<void> saveFavoriteMenuItems(List<FavoriteMenuItem> items) =>
      _storage.write(
        key: StorageKeys.favoriteMenuItems,
        value: jsonEncode(items.map((e) => e.toJson()).toList()),
      );

  Future<List<FavoriteMenuItem>> getFavoriteMenuItems() async {
    final raw = await _storage.read(key: StorageKeys.favoriteMenuItems);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(FavoriteMenuItem.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }
}
