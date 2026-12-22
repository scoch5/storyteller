import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:storyteller/widgets/hold_to_open.dart';

void main() {
  testWidgets('conto alla rovescia lontano dal dito, poi si apre', (t) async {
    var opened = 0;
    await t.pumpWidget(MaterialApp(
      home: Align(
        alignment: Alignment.topRight,
        child: HoldToOpen(
          onOpen: () => opened++,
          label: 'Area genitori',
          hint: 'Tieni premuto',
          child: const Icon(Icons.lock_outline),
        ),
      ),
    ));
    final lock = t.getRect(find.byType(HoldToOpen));

    // Rilasciato prima del tempo: non apre, spiega come si fa e sparisce.
    var finger = await t.startGesture(lock.center);
    await t.pump(const Duration(milliseconds: 200));
    await t.pump(const Duration(milliseconds: 1500));
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Area genitori'), findsOneWidget);
    expect(t.getRect(find.byType(CircularProgressIndicator)).overlaps(lock),
        isFalse);
    await finger.up();
    await t.pump();
    expect(find.text('Area genitori'), findsNothing);
    expect(find.text('Tieni premuto'), findsOneWidget);
    await t.pump(HoldToOpen.hintTime);
    await t.pump();
    expect(find.text('Tieni premuto'), findsNothing);
    expect(opened, 0);

    finger = await t.startGesture(lock.center);
    await t.pump(const Duration(milliseconds: 200));
    await t.pump(const Duration(milliseconds: 3100));
    await t.pump();
    expect(opened, 1);
    expect(find.text('Area genitori'), findsNothing);
    await finger.up();
    await t.pump();
    expect(find.text('Tieni premuto'), findsNothing);
  });

  testWidgets('la spiegazione si chiude toccando fuori, il lucchetto resta '
      'attivo', (t) async {
    var opened = 0;
    await t.pumpWidget(MaterialApp(
      home: Align(
        alignment: Alignment.topRight,
        child: HoldToOpen(
          onOpen: () => opened++,
          label: 'Area genitori',
          hint: 'Tieni premuto',
          child: const Icon(Icons.lock_outline),
        ),
      ),
    ));
    final lock = t.getCenter(find.byType(HoldToOpen));

    await t.tapAt(lock);
    await t.pump();
    expect(find.text('Tieni premuto'), findsOneWidget);
    await t.tapAt(const Offset(100, 400));
    await t.pump();
    expect(find.text('Tieni premuto'), findsNothing);

    // Dopo aver letto la spiegazione si può tenere premuto subito.
    await t.tapAt(lock);
    await t.pump();
    final finger = await t.startGesture(lock);
    await t.pump(const Duration(milliseconds: 200));
    await t.pump(const Duration(milliseconds: 3100));
    await t.pump();
    expect(opened, 1);
    await finger.up();
    await t.pump();
    expect(find.text('Tieni premuto'), findsNothing);
  });
}
