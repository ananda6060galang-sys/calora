import 'package:calora/routing/widgets/draggable_pill_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('DraggablePillNavigation exposes individual Semantics buttons for all tabs', (tester) async {
    int selectedIndex = 0;

    final destinations = const [
      NavDestination(icon: Icons.dashboard_rounded, label: 'Home'),
      NavDestination(icon: Icons.restaurant_menu_rounded, label: 'Diary'),
      NavDestination(icon: Icons.insights_rounded, label: 'Insights'),
      NavDestination(icon: Icons.person_rounded, label: 'Profile'),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            return Scaffold(
              body: const SizedBox.expand(),
              bottomNavigationBar: DraggablePillNavigation(
                currentIndex: selectedIndex,
                destinations: destinations,
                onSelected: (i) => setState(() => selectedIndex = i),
              ),
            );
          },
        ),
      ),
    );

    final handle = tester.ensureSemantics();
    try {
      // Every destination must expose its own button semantics node even when inactive.
      for (final label in ['Home', 'Diary', 'Insights', 'Profile']) {
        final node = tester.getSemantics(find.bySemanticsLabel(label));
        expect(node.getSemanticsData().flagsCollection.isButton, isTrue);
      }

      // Activate Insights via Semantics tap.
      tester.semantics.tap(find.semantics.byLabel('Insights'));
      await tester.pumpAndSettle();
      expect(selectedIndex, 2);

      // Activate Profile via Semantics tap.
      tester.semantics.tap(find.semantics.byLabel('Profile'));
      await tester.pumpAndSettle();
      expect(selectedIndex, 3);

      // Return to Home via Semantics tap.
      tester.semantics.tap(find.semantics.byLabel('Home'));
      await tester.pumpAndSettle();
      expect(selectedIndex, 0);
    } finally {
      handle.dispose();
    }
  });
}
