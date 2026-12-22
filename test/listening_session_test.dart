import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storyteller/services/listening_session.dart';

const sec = Duration(seconds: 1);

void main() {
  late SharedPreferences prefs;
  late ListeningSession s;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    s = ListeningSession(prefs);
  });

  test('senza sessione nessun limite', () {
    s.listened('a', sec * 9999);
    s.finished('a');
    expect(s.allows('a'), isTrue);
    expect(s.label, isNull);
  });

  test('minuti: la storia in corso si può finire, poi basta', () async {
    await s.start(SessionKind.minutes, 10);
    expect(s.label, 'Ancora 10 min');
    s.listened('a', sec * 570);
    expect(s.label, 'Ancora 1 min');
    s.listened('b', sec * 30);
    expect(s.over, isTrue);
    // Uscendo con la X, o chiudendo l'app, si può riprendere solo quella.
    expect(s.allows('a'), isFalse);
    expect(s.allows('b'), isTrue);
    expect(s.canRestart('b'), isFalse);
    expect(ListeningSession(prefs).allows('b'), isTrue);
    s.finished('b');
    expect(s.allows('b'), isFalse);
    expect(ListeningSession(prefs).allows('b'), isFalse);
  });

  test('a minuti finiti si torna indietro solo di poco', () async {
    await s.start(SessionKind.minutes, 1);
    expect(s.seek(sec * 300, Duration.zero), Duration.zero);
    s.listened('a', sec * 60);
    expect(s.seek(sec * 300, sec * 400), sec * 400);
    expect(s.seek(sec * 300, sec * 210), sec * 210);
    expect(s.seek(sec * 210, Duration.zero), sec * 180);
    expect(s.seek(sec * 200, sec * 100), sec * 200);
    await s.start(SessionKind.minutes, 1);
    s.listened('a', sec * 60);
    expect(s.seek(sec * 300, sec * 200), sec * 200);
  });

  test('storie: contano dopo 30 secondi e si possono riprendere', () async {
    await s.start(SessionKind.stories, 2);
    s.listened('a', sec * 20);
    expect(s.label, 'Ancora 2 storie');
    s.listened('b', sec * 31);
    expect(s.label, 'Ancora 1 storia');
    s.listened('c', sec * 31);
    expect(s.over, isTrue);
    expect(s.allows('a'), isFalse);
    expect(s.allows('b'), isTrue);
    s.finished('b');
    expect(s.allows('b'), isFalse);
    expect(s.allows('c'), isTrue);
  });

  test('saltare alla fine conta comunque', () async {
    await s.start(SessionKind.stories, 1);
    s.finished('a');
    expect(s.over, isTrue);
    expect(s.allows('a'), isFalse);
  });

  test('resta dopo la chiusura dell\'app; dati rovinati = nessun limite',
      () async {
    await s.start(SessionKind.stories, 1);
    s.listened('a', sec * 31);
    var again = ListeningSession(prefs);
    expect(again.over, isTrue);
    expect(again.allows('a'), isTrue);
    expect(again.allows('b'), isFalse);

    await s.clear();
    expect(ListeningSession(prefs).active, isFalse);
    await prefs.setString('session', '{"kind":"boh"}');
    again = ListeningSession(prefs);
    expect(again.active, isFalse);
    expect(again.allows('b'), isTrue);
  });
}
