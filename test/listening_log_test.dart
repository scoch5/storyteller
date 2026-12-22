import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storyteller/services/listening_log.dart';

void main() {
  const total = Duration(minutes: 5);
  late ListeningLog log;

  Future<ListeningLog> open() async =>
      ListeningLog(await SharedPreferences.getInstance());

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    log = await open();
  });

  test('voto, ascolto e punto di ripresa restano al riavvio', () async {
    await log.toggleVote('uno', StoryVote.like);
    await log.saveProgress('uno', const Duration(seconds: 75), total);
    await log.finished('due');

    final again = await open();
    expect(again.of('uno').vote, StoryVote.like);
    expect(again.of('uno').heard, isFalse);
    expect(again.of('uno').position, const Duration(seconds: 75));
    expect(again.of('due').heard, isTrue);
    expect(again.of('mai-vista').vote, isNull);
  });

  test('il voto si cambia e si toglie senza perdere il resto', () async {
    await log.saveProgress('uno', const Duration(seconds: 75), total);
    await log.toggleVote('uno', StoryVote.like);
    await log.toggleVote('uno', StoryVote.dislike);
    expect(log.of('uno').vote, StoryVote.dislike);
    await log.toggleVote('uno', StoryVote.dislike);
    expect(log.of('uno').vote, isNull);
    expect(log.of('uno').position, const Duration(seconds: 75));
  });

  test('i primi secondi non si riprendono', () async {
    await log.saveProgress('uno', const Duration(seconds: 9), total);
    expect(log.of('uno').position, isNull);
  });

  test('fermarsi sulla musica finale vale come storia sentita', () async {
    await log.toggleVote('uno', StoryVote.like);
    await log.saveProgress('uno', const Duration(minutes: 2), total);
    await log.saveProgress('uno', total - const Duration(seconds: 5), total);
    expect(log.of('uno').heard, isTrue);
    expect(log.of('uno').position, isNull);
    expect(log.of('uno').vote, StoryVote.like);
  });

  test('risentendola resta "già ascoltata"', () async {
    await log.finished('uno');
    await log.saveProgress('uno', const Duration(minutes: 1), total);
    expect(log.of('uno').heard, isTrue);
    expect(log.of('uno').position, const Duration(minutes: 1));
  });

  test('dati rovinati: si riparte da zero', () async {
    SharedPreferences.setMockInitialValues({'storyNotes': '{rotto'});
    expect((await open()).of('uno').heard, isFalse);
  });
}
