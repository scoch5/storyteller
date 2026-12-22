import 'dart:convert';

/// Informazioni sulla storia mostrate nell'app e usate dalla ricerca.
/// Sono tutte facoltative.
class StoryInfo {
  const StoryInfo({
    this.reader,
    this.genre,
    this.ageMin,
    this.ageMax,
    this.duration,
    this.abstract,
    this.text,
    this.parentNote,
    this.questions = const [],
  });

  /// Chi legge la storia.
  final String? reader;
  final String? genre;

  /// Età consigliata, estremi compresi. Un estremo assente vuol dire
  /// "nessun limite" da quella parte.
  final int? ageMin;
  final int? ageMax;

  final Duration? duration;

  /// Due righe che aiutano a scegliere la storia.
  final String? abstract;

  /// Testo da leggere; i paragrafi sono separati da una riga vuota.
  final String? text;

  /// Quello che un genitore può voler sapere prima: temi delicati, paure.
  final String? parentNote;

  /// Domande che un grande legge ad alta voce alla fine della storia.
  final List<String> questions;

  List<String> get paragraphs => [
        for (final p in (text ?? '').split(RegExp(r'\n\s*\n')))
          if (p.trim().isNotEmpty) p.trim(),
      ];

  /// Durata arrotondata al minuto (mai zero): è quella mostrata e filtrata.
  int? get minutes {
    final d = duration;
    if (d == null) return null;
    final rounded = (d.inSeconds / 60).round();
    return rounded < 1 ? 1 : rounded;
  }

  /// "3–6 anni", "da 4 anni", "fino a 6 anni"; null se l'età non è indicata.
  String? get ageLabel {
    if (ageMin == null && ageMax == null) return null;
    if (ageMax == null) return 'da $ageMin anni';
    if (ageMin == null) return 'fino a $ageMax anni';
    return ageMin == ageMax ? '$ageMin anni' : '$ageMin–$ageMax anni';
  }

  bool get hasAge => ageMin != null || ageMax != null;

  bool suitsAge(int age) =>
      hasAge && age >= (ageMin ?? 0) && age <= (ageMax ?? maxAge);

  static const maxAge = 18;

  Map<String, dynamic> toJson() => {
        if (reader != null) 'reader': reader,
        if (genre != null) 'genre': genre,
        if (ageMin != null) 'ageMin': ageMin,
        if (ageMax != null) 'ageMax': ageMax,
        if (duration != null) 'duration': duration!.inSeconds,
        if (abstract != null) 'abstract': abstract,
        if (text != null) 'text': text,
        if (parentNote != null) 'parentNote': parentNote,
        if (questions.isNotEmpty) 'questions': questions,
      };

  /// I valori non validi vengono ignorati: un errore qui non deve far
  /// sparire la storia.
  factory StoryInfo.fromJson(Map<String, dynamic> json) {
    var ageMin = _age(json['ageMin']);
    var ageMax = _age(json['ageMax']);
    if (ageMin != null && ageMax != null && ageMin > ageMax) {
      ageMin = ageMax = null;
    }
    final seconds = json['duration'];
    final questions = json['questions'];
    return StoryInfo(
      reader: _text(json['reader']),
      genre: _text(json['genre']),
      ageMin: ageMin,
      ageMax: ageMax,
      duration:
          seconds is int && seconds > 0 ? Duration(seconds: seconds) : null,
      abstract: _text(json['abstract']),
      text: _text(json['text']),
      parentNote: _text(json['parentNote']),
      questions: [
        if (questions is List)
          for (final q in questions) ?_text(q),
      ],
    );
  }

  static String? _text(Object? v) =>
      v is String && v.trim().isNotEmpty ? v.trim() : null;

  static int? _age(Object? v) => v is int && v >= 0 && v <= maxAge ? v : null;
}

/// Una storia scaricata sul dispositivo.
///
/// I percorsi sono relativi alla cartella documenti dell'app: su iOS il
/// percorso assoluto del container cambia a ogni aggiornamento dell'app.
class Story {
  const Story({
    required this.id,
    required this.title,
    required this.version,
    this.audioFile,
    this.coverFile,
    this.info = const StoryInfo(),
  });

  final String id;
  final String title;
  final int version;
  /// Null se la storia, per ora, si può solo leggere.
  final String? audioFile;
  final String? coverFile;
  final StoryInfo info;

  bool get hasAudio => audioFile != null;

  /// Stessi file, titolo e informazioni nuovi.
  Story withDetails({required String title, required StoryInfo info}) => Story(
        id: id,
        title: title,
        version: version,
        audioFile: audioFile,
        coverFile: coverFile,
        info: info,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'version': version,
        if (audioFile != null) 'audioFile': audioFile,
        if (coverFile != null) 'coverFile': coverFile,
        ...info.toJson(),
      };

  factory Story.fromJson(Map<String, dynamic> json) => Story(
        id: json['id'] as String,
        title: json['title'] as String,
        version: json['version'] as int,
        audioFile: json['audioFile'] as String?,
        coverFile: json['coverFile'] as String?,
        info: StoryInfo.fromJson(json),
      );
}

/// Una voce del catalogo online (catalog.json).
class CatalogEntry {
  const CatalogEntry({
    required this.id,
    required this.title,
    required this.version,
    this.audioUrl,
    this.coverUrl,
    this.info = const StoryInfo(),
  });

  final String id;
  final String title;
  final int version;
  /// Null per le storie solo da leggere.
  final Uri? audioUrl;
  final Uri? coverUrl;
  final StoryInfo info;

  /// Solo lettere minuscole, cifre, trattini e underscore: l'id diventa il
  /// nome di una cartella, quindi niente "../" o caratteri strani.
  static final validId = RegExp(r'^[a-z0-9][a-z0-9_-]{0,63}$');
}

class CatalogFormatException implements Exception {
  CatalogFormatException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Legge il catalogo. I percorsi di audio e copertine possono essere relativi
/// all'indirizzo del catalogo stesso. Le voci non valide vengono scartate.
List<CatalogEntry> parseCatalog(String body, Uri catalogUrl) {
  final Object? json;
  try {
    json = jsonDecode(body);
  } on FormatException {
    throw CatalogFormatException('Il catalogo non è un JSON valido');
  }
  final list = json is Map<String, dynamic> ? json['stories'] : null;
  if (list is! List) {
    throw CatalogFormatException('Nel catalogo manca la lista "stories"');
  }

  final seen = <String>{};
  final entries = <CatalogEntry>[];
  for (final item in list) {
    if (item is! Map<String, dynamic>) continue;
    final id = item['id'];
    final title = item['title'];
    final audio = item['audio'];
    final cover = item['cover'];
    final version = item['version'] ?? 1;

    if (id is! String || !CatalogEntry.validId.hasMatch(id)) continue;
    if (title is! String || title.trim().isEmpty) continue;
    if (version is! int) continue;
    if (!seen.add(id)) continue;

    final info = StoryInfo.fromJson(item);
    final Uri? audioUrl;
    if (audio == null) {
      // Senza audio la storia si può solo leggere: serve il testo.
      if (info.text == null) continue;
      audioUrl = null;
    } else {
      if (audio is! String || audio.isEmpty) continue;
      audioUrl = _resolve(catalogUrl, audio);
      if (audioUrl == null) continue;
    }

    entries.add(CatalogEntry(
      id: id,
      title: title.trim(),
      version: version,
      audioUrl: audioUrl,
      coverUrl: cover is String && cover.isNotEmpty
          ? _resolve(catalogUrl, cover)
          : null,
      info: info,
    ));
  }
  return entries;
}

Uri? _resolve(Uri base, String ref) {
  final Uri uri;
  try {
    uri = base.resolve(ref);
  } on FormatException {
    return null;
  }
  return uri.isScheme('https') || uri.isScheme('http') ? uri : null;
}
