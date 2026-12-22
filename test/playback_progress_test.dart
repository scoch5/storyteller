import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:storyteller/widgets/playback_progress.dart';

void main() {
  test('formatta i tempi', () {
    expect(formatTime(Duration.zero), '0:00');
    expect(formatTime(const Duration(seconds: 65)), '1:05');
    expect(formatTime(const Duration(seconds: 3723)), '1:02:03');
  });

  final seeks = <Duration>[];
  setUp(seeks.clear);

  Future<void> pump(WidgetTester t, Duration position, Duration total) =>
      t.pumpWidget(MaterialApp(
        home: Material(child: PlaybackProgress(
                position: position,
                total: total,
                onSeek: (to) async => seeks.add(to))),
      ));
  double bar(WidgetTester t) {
    final slider = t.widget<Slider>(find.byType(Slider));
    return slider.value / slider.max;
  }

  testWidgets('mostra trascorso, rimanente e linea', (t) async {
    await pump(t, const Duration(milliseconds: 60900),
        const Duration(milliseconds: 180500));
    expect(find.text('1:00'), findsOneWidget);
    expect(find.text('-2:00'), findsOneWidget);
    expect(bar(t), closeTo(0.337, 0.001));
  });

  testWidgets('si trascina avanti e indietro, il tocco non salta', (t) async {
    const total = Duration(seconds: 100);
    await pump(t, const Duration(seconds: 50), total);
    final track = t.getRect(find.byType(Slider));

    await t.tapAt(Offset(track.right - 20, track.center.dy));
    await t.pumpAndSettle();
    expect(seeks.where((s) => s.inSeconds != 50), isEmpty);
    seeks.clear();

    final finger = await t.startGesture(track.center);
    await finger.moveBy(const Offset(30, 0));
    await finger.moveBy(Offset(track.width / 4, 0));
    await t.pump();
    expect(seeks, isEmpty); // si salta solo quando si alza il dito
    expect(bar(t), greaterThan(.6));
    await finger.up();
    await t.pumpAndSettle();
    expect(seeks.single.inSeconds, inInclusiveRange(70, 82));

    await t.drag(find.byType(Slider), Offset(-track.width / 4, 0));
    await t.pumpAndSettle();
    expect(seeks.last.inSeconds, lessThan(35));
  });

  testWidgets('durata ignota o superata: nessun valore assurdo', (t) async {
    await pump(t, Duration.zero, Duration.zero);
    expect(find.text('0:00'), findsOneWidget);
    expect(find.textContaining('-'), findsNothing);
    expect(bar(t), 0);

    await pump(t, const Duration(seconds: 12), const Duration(seconds: 10));
    expect(find.text('0:10'), findsOneWidget);
    expect(find.text('-0:00'), findsOneWidget);
    expect(bar(t), 1);
  });
}
