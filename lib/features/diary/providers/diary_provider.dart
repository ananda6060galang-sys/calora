import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/diary_service.dart';
import '../../../models/food.dart';
import '../../auth/providers/auth_provider.dart';

final diaryServiceProvider = Provider<DiaryService>((ref) => DiaryService());

class DiaryNotifier extends StateNotifier<List<DiaryEntry>> {
  DiaryNotifier([this._service]) : super([]) {
    _init();
  }

  final DiaryService? _service;

  Future<void> _init() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;

    if (user != null && _service != null) {
      final remote = await _service.fetchEntries();
      state = remote;
      return;
    }

    state = [];
  }

  void add(
    Food food,
    double servings,
    String meal,
    DateTime date, {
    double? portionGrams,
  }) {
    final newEntry = DiaryEntry(
      id: generateUuidV4(),
      food: food,
      servings: servings,
      meal: meal,
      date: date,
      portionGrams: portionGrams,
    );

    // Optimistic state update
    state = [...state, newEntry];

    // Async Supabase persistence
    _service?.insertEntry(newEntry);
  }

  void remove(String id) {
    state = state.where((e) => e.id != id).toList();
    _service?.deleteEntry(id);
  }

  void updateServings(String id, double servings) {
    DiaryEntry? current;
    state = [
      for (final e in state)
        if (e.id == id) ...[
          () {
            current = e;
            return DiaryEntry(
              id: e.id,
              food: e.food,
              servings: servings,
              meal: e.meal,
              date: e.date,
              portionGrams: e.portionGrams,
            );
          }()
        ] else
          e,
    ];

    if (current != null) {
      _service?.updateServings(id, servings, current!);
    }
  }

  void updateEntry(DiaryEntry updated) {
    state = [
      for (final e in state)
        if (e.id == updated.id) updated else e,
    ];
    _service?.updateEntry(updated);
  }

  Future<void> reload() async {
    if (_service != null) {
      final remote = await _service.fetchEntries();
      state = remote;
    }
  }
}

final diaryProvider = StateNotifierProvider<DiaryNotifier, List<DiaryEntry>>(
  (ref) {
    ref.watch(currentUserProvider);
    final service = ref.watch(diaryServiceProvider);
    return DiaryNotifier(service);
  },
);

final diaryByDateMapProvider = Provider<Map<DateTime, List<DiaryEntry>>>((ref) {
  final allEntries = ref.watch(diaryProvider);
  final map = <DateTime, List<DiaryEntry>>{};
  for (final e in allEntries) {
    final key = DateUtils.dateOnly(e.date);
    (map[key] ??= <DiaryEntry>[]).add(e);
  }
  return map;
});

final diaryTotalsMapProvider = Provider<Map<DateTime, DiaryTotals>>((ref) {
  final byDate = ref.watch(diaryByDateMapProvider);
  final totals = <DateTime, DiaryTotals>{};
  for (final entry in byDate.entries) {
    int calories = 0;
    double protein = 0;
    double carbs = 0;
    double fat = 0;
    for (final e in entry.value) {
      calories += e.calories;
      protein += e.proteinG;
      carbs += e.carbsG;
      fat += e.fatG;
    }
    totals[entry.key] = DiaryTotals(
      calories: calories,
      proteinG: protein,
      carbsG: carbs,
      fatG: fat,
    );
  }
  return totals;
});

final diaryEntriesForDateProvider = Provider.family<List<DiaryEntry>, DateTime>(
  (ref, date) {
    final normalized = DateUtils.dateOnly(date);
    return ref.watch(
      diaryByDateMapProvider.select((map) => map[normalized] ?? const <DiaryEntry>[]),
    );
  },
);

final diaryTotalsForDateProvider = Provider.family<DiaryTotals, DateTime>((
  ref,
  date,
) {
  final normalized = DateUtils.dateOnly(date);
  return ref.watch(
    diaryTotalsMapProvider.select(
      (map) =>
          map[normalized] ??
          const DiaryTotals(calories: 0, proteinG: 0, carbsG: 0, fatG: 0),
    ),
  );
});

final diaryTotalsProvider = Provider((ref) {
  return ref.watch(diaryTotalsForDateProvider(DateUtils.dateOnly(DateTime.now())));
});

/// Consecutive days (ending today) that have at least one diary entry.
/// Used by the dashboard insight to reward logging consistency.
/// Returns 0 when nothing is logged today, so the streak only counts an
/// unbroken run the user is actively continuing.
final diaryLoggingStreakProvider = Provider<int>((ref) {
  final entries = ref.watch(diaryProvider);
  if (entries.isEmpty) return 0;

  final loggedDays = <DateTime>{
    for (final e in entries) DateUtils.dateOnly(e.date),
  };

  var streak = 0;
  var cursor = DateUtils.dateOnly(DateTime.now());
  while (loggedDays.contains(cursor)) {
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
});

class DiaryTotals {
  const DiaryTotals({
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
  });

  final int calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
}
