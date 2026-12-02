import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/scan_history_item.dart';

class ScanHistoryService {
  static const String _storageKeyPrefix = 'calora_scan_history_v1';
  static const int _maxHistoryLimit = 60;

  Future<void> _writeQueue = Future<void>.value();

  Future<T> _synchronized<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _writeQueue = _writeQueue.then((_) async {
      try {
        completer.complete(await action());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  static String storageKeyForUser(String? userId) {
    final normalized = userId?.trim();
    if (normalized != null && normalized.isNotEmpty) {
      return '${_storageKeyPrefix}_$normalized';
    }
    return '${_storageKeyPrefix}_guest';
  }

  Future<List<ScanHistoryItem>> _readFromPrefs(
    SharedPreferences prefs,
    String key,
  ) async {
    final rawList = prefs.getStringList(key);
    if (rawList == null || rawList.isEmpty) return [];

    final items = <ScanHistoryItem>[];
    for (final rawJson in rawList) {
      try {
        items.add(ScanHistoryItem.fromJson(rawJson));
      } catch (e) {
        debugPrint('[ScanHistoryService] Skipped corrupt item: $e');
      }
    }

    items.sort((a, b) => b.scannedAt.compareTo(a.scannedAt));
    return items;
  }

  Future<List<ScanHistoryItem>> getHistory({String? userId}) {
    return _synchronized(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        return await _readFromPrefs(prefs, storageKeyForUser(userId));
      } catch (e) {
        debugPrint('[ScanHistoryService] getHistory failed: $e');
        return <ScanHistoryItem>[];
      }
    });
  }

  Future<void> addItem(ScanHistoryItem item, {String? userId}) {
    return _synchronized(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final key = storageKeyForUser(userId);
        final currentList = await _readFromPrefs(prefs, key);

        currentList.removeWhere((e) =>
            e.id == item.id ||
            (e.foodName.toLowerCase() == item.foodName.toLowerCase() &&
                item.scannedAt.difference(e.scannedAt).inSeconds.abs() < 5));

        currentList.insert(0, item);

        if (currentList.length > _maxHistoryLimit) {
          currentList.removeRange(_maxHistoryLimit, currentList.length);
        }

        final stringList = currentList.map((e) => e.toJson()).toList();
        await prefs.setStringList(key, stringList);
      } catch (e) {
        debugPrint('[ScanHistoryService] addItem failed: $e');
      }
    });
  }

  Future<void> removeItem(String id, {String? userId}) {
    return _synchronized(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final key = storageKeyForUser(userId);
        final currentList = await _readFromPrefs(prefs, key);
        currentList.removeWhere((e) => e.id == id);
        final stringList = currentList.map((e) => e.toJson()).toList();
        await prefs.setStringList(key, stringList);
      } catch (e) {
        debugPrint('[ScanHistoryService] removeItem failed: $e');
      }
    });
  }

  Future<void> clearAll({String? userId}) {
    return _synchronized(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(storageKeyForUser(userId));
      } catch (e) {
        debugPrint('[ScanHistoryService] clearAll failed: $e');
      }
    });
  }
}
