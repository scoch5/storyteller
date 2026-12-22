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
    expect(s.listened('a', sec * 9999, sec), isTrue);
    s.finished('a');
    expect(s.allows('a'), isTrue);
    expect(s.label, isNull);
  });

  test('minuti: la storia in corso finisce, poi basta', () async {
    await s.start(SessionKind.minutes, 10);
    expect(s.label, 'Ancora 10 min');
    expect(s.listened('a', sec * 570, sec * 90), isTrue);
    expect(s.label, 'Ancora 1 min');
    expect(s.listened('a', sec * 30, sec * 60), isTrue);
    expect(s.over, isTrue);
    expect(s.allows('a'), isFalse);
    // Restavano 60 secondi: anche tornando indietro non se ne guadagnano.
    expect(s.listened('a', sec * 58, sec * 500), isTrue);
    expect(s.listened('a', sec * 10, sec * 490), isFalse);
  });

  test('storie: contano dopo 30 secondi e si possono riprendere', () async {
    await s.start(SessionKind.stories, 2);
    s.listened('a', sec * 20, sec * 100);
    expect(s.label, 'Ancora 2 storie');
    s.listened('b', sec * 31, sec * 100);
    expect(s.label, 'Ancora 1 storia');
    s.listened('c', sec * 31, sec * 100);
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
    s.listened('a', sec * 31, sec * 100);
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
