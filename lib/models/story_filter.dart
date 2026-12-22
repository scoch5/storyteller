import '../services/listening_log.dart';
import 'story.dart';

/// Fasce di durata, sui minuti arrotondati che si vedono nell'app.
enum LengthRange {
  short('Meno di 3 min'),
  medium('Da 3 a 5 min'),
  long('Più di 5 min');

  const LengthRange(this.label);
  final String label;

  static LengthRange? of(StoryInfo info) => switch (info.minutes) {
        null => null,
        < 3 => short,
        <= 5 => medium,
        _ => long,
      };
}

/// Filtri su quello che il dispositivo ricorda dell'ascolto.
enum ListeningFilter {
  liked('Preferite'),
  unheard('Da ascoltare', 'Da leggere'),
  started('Da finire'),
  heard('Già ascoltate', 'Già lette'),
  disliked('Non mi piacciono');

  const ListeningFilter(this.label, [String? reading])
      : readingLabel = reading ?? label;
  final String label;

  /// Quando le storie si possono solo leggere.
  final String readingLabel;

  bool matches(StoryNote note) => switch (this) {
        liked => note.vote == StoryVote.like,
        disliked => note.vote == StoryVote.dislike,
        heard => note.heard,
        unheard => !note.heard,
        started => note.position != null,
      };
}

/// Criteri della ricerca. Quelli vuoti non filtrano; gli altri valgono tutti
/// insieme.
class StoryFilter {
  const StoryFilter({
    this.text = '',
    this.age,
    this.reader,
    this.genre,
    this.length,
    this.listening,
    this.noteOf,
  }) : assert(listening == null || noteOf != null);

  /// Parole cercate in titolo, lettore, genere e abstract.
  final String text;
  final int? age;
  final String? reader;
  final String? genre;
  final LengthRange? length;
  final ListeningFilter? listening;

  /// Serve solo insieme a [listening].
  final StoryNote Function(String storyId)? noteOf;

  List<Story> apply(List<Story> stories) => stories.where(matches).toList();

  bool matches(Story story) {
    final info = story.info;
    if (age != null && !info.suitsAge(age!)) return false;
    if (reader != null && !_same(reader!, info.reader)) return false;
    if (genre != null && !_same(genre!, info.genre)) return false;
    if (length != null && LengthRange.of(info) != length) return false;
    if (listening != null && !listening!.matches(noteOf!(story.id))) {
      return false;
    }
    final haystack = normalize([
      story.title,
      ?info.reader,
      ?info.genre,
      ?info.abstract,
    ].join(' '));
    return normalize(text)
        .split(RegExp(r'\s+'))
        .every((word) => haystack.contains(word));
  }

  static bool _same(String a, String? b) =>
      b != null && normalize(a) == normalize(b);
}

/// Valori presenti nelle storie, da proporre come filtri.
class FilterOptions {
  FilterOptions.of(List<Story> stories)
      : ages = _ages(stories),
        lengths = stories.any((s) => s.info.duration != null)
            ? LengthRange.values
            : const [],
        readers = _distinct(stories.map((s) => s.info.reader)),
        genres = _distinct(stories.map((s) => s.info.genre));

  final List<int> ages;

  /// Tutte le fasce, se almeno una storia ha la durata.
  final List<LengthRange> lengths;
  final List<String> readers;
  final List<String> genres;

  /// Solo le età per cui c'è almeno una storia, entro gli estremi indicati
  /// nel catalogo.
  static List<int> _ages(List<Story> stories) {
    final bounds = [
      for (final s in stories) ...[?s.info.ageMin, ?s.info.ageMax],
    ]..sort();
    if (bounds.isEmpty) return const [];
    return [
      for (var age = bounds.first; age <= bounds.last; age++)
        if (stories.any((s) => s.info.suitsAge(age))) age,
    ];
  }

  static List<String> _distinct(Iterable<String?> values) {
    final byKey = <String, String>{};
    for (final v in values) {
      if (v != null) byKey.putIfAbsent(normalize(v), () => v);
    }
    final keys = byKey.keys.toList()..sort();
    return [for (final k in keys) byKey[k]!];
  }
}

/// Minuscole e senza accenti: "perche" trova "Perché".
String normalize(String s) {
  const from = 'àáâäèéêëìíîïòóôöùúûüç’';
  const to = "aaaaeeeeiiiioooouuuuc'";
  final out = StringBuffer();
  for (final c in s.trim().toLowerCase().split('')) {
    final i = from.indexOf(c);
    out.write(i < 0 ? c : to[i]);
  }
  return out.toString();
}
