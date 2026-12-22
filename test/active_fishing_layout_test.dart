import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fishtracker/models/active_fishing_session.dart';
import 'package:fishtracker/screens/active_fishing_screen.dart';

void main() {
  for (final standalone in [true, false]) {
    for (final height in [640.0, 900.0]) {
      testWidgets('Session content and footer: standalone=$standalone, height=$height',
          (tester) async {
        await tester.binding.setSurfaceSize(Size(390, height));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final screen = ActiveFishingScreen(
          session: ActiveFishingSession(
            id: 'test',
            waterName: 'Тестова водойма',
            latitude: 49.8,
            longitude: 24,
            tackleSetIds: const [],
            startedAt: DateTime(2026, 12, 22),
          ),
          tackleSets: const [],
          showScaffold: standalone,
        );
        await tester.pumpWidget(MaterialApp(
          home: standalone
              ? screen
              : Scaffold(
                  appBar: AppBar(title: const Text('FishTracker')),
                  body: screen,
                  bottomNavigationBar: const SizedBox(height: 80),
                ),
        ));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Тестова водойма').hitTestable(), findsOneWidget);
        expect(find.text('Завершити риболовлю').hitTestable(), findsOneWidget);
        final button = find.widgetWithText(ElevatedButton, 'Нотатки про сусідів');
        expect(button.hitTestable(), findsOneWidget);
        final bounds = tester.getRect(button);
        final bodyBottom = height - (standalone ? 0 : 80);
        expect(bounds.left, 20);
        expect(bounds.bottom, closeTo(bodyBottom - 12, 1));
        expect(bounds.height, lessThan(100));
        expect(tester.getRect(find.byType(ListView)).bottom,
            lessThanOrEqualTo(bounds.top));
      });
    }
  }
}
