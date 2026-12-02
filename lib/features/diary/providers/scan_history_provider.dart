import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../core/services/scan_history_service.dart';
import '../../../models/scan_history_item.dart';
import '../../auth/providers/auth_provider.dart';

final scanHistoryServiceProvider =
    Provider<ScanHistoryService>((ref) => ScanHistoryService());

class ScanHistoryNotifier extends StateNotifier<List<ScanHistoryItem>> {
  ScanHistoryNotifier(this._service, {this.userId}) : super([]) {
    load();
  }

  final ScanHistoryService _service;
  final String? userId;
  Future<void> _opQueue = Future<void>.value();

  Future<void> _enqueue(Future<void> Function() task) {
    final completer = Completer<void>();
    _opQueue = _opQueue.then((_) async {
      try {
        await task();
        completer.complete();
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  Future<void> load() {
    return _enqueue(() async {
      final list = await _service.getHistory(userId: userId);
      if (!mounted) return;
      if (state.isEmpty) {
        state = list;
      } else {
        final persistedIds = list.map((e) => e.id).toSet();
        final pending = state.where((e) => !persistedIds.contains(e.id)).toList();
        state = [...pending, ...list]
          ..sort((a, b) => b.scannedAt.compareTo(a.scannedAt));
      }
    });
  }

  Future<void> addScan({
    required String id,
    required String foodName,
    required int calories,
    required double proteinG,
    required double carbsG,
    required double fatG,
    required ScanType scanType,
    double? portionGrams,
    String? servingLabel,
    String? imagePath,
    String? barcode,
    String? suggestedMeal,
  }) {
    final item = ScanHistoryItem(
      id: id,
      foodName: foodName,
      calories: calories,
      proteinG: proteinG,
      carbsG: carbsG,
      fatG: fatG,
      scannedAt: DateTime.now(),
      scanType: scanType,
      portionGrams: portionGrams,
      servingLabel: servingLabel,
      imagePath: imagePath,
      barcode: barcode,
      suggestedMeal: suggestedMeal,
    );

    // Optimistic update immediately so UI reflects the scan at once
    if (mounted) {
      state = [item, ...state.where((e) => e.id != id)];
    }

    // Queue persistence AFTER any initial load() completes so load() can never overwrite state
    return _enqueue(() async {
      await _service.addItem(item, userId: userId);
      final persisted = await _service.getHistory(userId: userId);
      if (!mounted) return;
      state = persisted;
    });
  }

  Future<void> deleteScan(String id) {
    if (mounted) {
      state = state.where((e) => e.id != id).toList();
    }
    return _enqueue(() => _service.removeItem(id, userId: userId));
  }

  Future<void> clearHistory() {
    if (mounted) {
      state = [];
    }
    return _enqueue(() => _service.clearAll(userId: userId));
  }
}

final scanHistoryProvider =
    StateNotifierProvider<ScanHistoryNotifier, List<ScanHistoryItem>>((ref) {
  // Select only userId so tokenRefreshed / userUpdated events for the same
  // Google/email account do not tear down and reset scan history state.
  final userId = ref.watch(currentUserProvider.select((u) => u?.id));
  final service = ref.watch(scanHistoryServiceProvider);
  return ScanHistoryNotifier(service, userId: userId);
});
