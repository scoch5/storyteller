import 'package:flutter_test/flutter_test.dart';
import 'package:storyteller/models/story.dart';
import 'package:storyteller/models/story_filter.dart';
import 'package:storyteller/services/listening_log.dart';

Story story(String id, String title, StoryInfo info) => Story(
    id: id, title: title, version: 1, audioFile: '$id.mp3', info: info);

void main() {
  final stories = [
    story(
        'lilla',
        'Perché la lucciola brilla',
        const StoryInfo(
            reader: 'Valeria', genre: 'Buonanotte', ageMin: 3, ageMax: 5)),
    story(
        'pirati',
        'I pirati',
        const StoryInfo(
            reader: 'Marco', genre: 'Avventura', ageMin: 7, ageMax: 8)),
    story('vecchia', 'Senza dettagli', const StoryInfo()),
  ];
  List<String> ids(StoryFilter f) => f.apply(stories).map((s) => s.id).toList();

  test('senza criteri restano tutte', () {
    expect(ids(const StoryFilter()), ['lilla', 'pirati', 'vecchia']);
    expect(ids(const StoryFilter(text: '  ')), hasLength(3));
  });

  test('testo: accenti, maiuscole e ordine delle parole non contano', () {
    expect(ids(const StoryFilter(text: 'BRILLA perche')), ['lilla']);
    expect(ids(const StoryFilter(text: 'marco')), ['pirati']);
    expect(ids(const StoryFilter(text: 'avvent')), ['pirati']);
    expect(ids(const StoryFilter(text: 'drago')), isEmpty);
  });

  test('età con estremi compresi; senza età la storia non compare', () {
    expect(ids(const StoryFilter(age: 3)), ['lilla']);
    expect(ids(const StoryFilter(age: 5)), ['lilla']);
    expect(ids(const StoryFilter(age: 6)), isEmpty);
    expect(const StoryInfo(ageMin: 4).suitsAge(10), isTrue);
    expect(const StoryInfo(ageMax: 4).suitsAge(5), isFalse);
  });

  test('i criteri si sommano', () {
    expect(ids(const StoryFilter(reader: 'valeria', genre: 'Buonanotte')),
        ['lilla']);
    expect(ids(const StoryFilter(reader: 'Valeria', genre: 'Avventura')),
        isEmpty);
  });

  test('durata: fasce sui minuti arrotondati', () {
    LengthRange? range(int seconds) =>
        LengthRange.of(StoryInfo(duration: Duration(seconds: seconds)));
    expect(range(20), LengthRange.short);
    expect(range(149), LengthRange.short);
    expect(range(150), LengthRange.medium); // "3 min"
    expect(range(329), LengthRange.medium); // "5 min"
    expect(range(330), LengthRange.long); // "6 min"
    expect(LengthRange.of(const StoryInfo()), isNull);
    expect(ids(const StoryFilter(length: LengthRange.medium)), isEmpty);
    expect(FilterOptions.of(stories).lengths, isEmpty);
  });

  test('filtra per voto e ascolto', () {
    const notes = {
      'lilla': StoryNote(vote: StoryVote.like, heard: true),
      'pirati': StoryNote(
          vote: StoryVote.dislike, position: Duration(minutes: 1)),
    };
    List<String> by(ListeningFilter f) => ids(StoryFilter(
        listening: f, noteOf: (id) => notes[id] ?? const StoryNote()));
    expect(by(ListeningFilter.liked), ['lilla']);
    expect(by(ListeningFilter.disliked), ['pirati']);
    expect(by(ListeningFilter.heard), ['lilla']);
    expect(by(ListeningFilter.unheard), ['pirati', 'vecchia']);
    expect(by(ListeningFilter.started), ['pirati']);
  });

  test('propone solo valori presenti, senza doppioni', () {
    final o = FilterOptions.of([
      ...stories,
      story('altra', 'Altra', const StoryInfo(reader: 'valeria')),
    ]);
    expect(o.ages, [3, 4, 5, 7, 8]);
    expect(o.readers, ['Marco', 'Valeria']);
    expect(o.genres, ['Avventura', 'Buonanotte']);
  });
}
