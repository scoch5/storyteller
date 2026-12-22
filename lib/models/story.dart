import 'dart:convert';

/// Una storia scaricata sul dispositivo.
///
/// I percorsi sono relativi alla cartella documenti dell'app: su iOS il
/// percorso assoluto del container cambia a ogni aggiornamento dell'app.
class Story {
  const Story({
    required this.id,
    required this.title,
    required this.version,
    required this.audioFile,
    this.coverFile,
  });

  final String id;
  final String title;
  final int version;
  final String audioFile;
  final String? coverFile;

  Story copyWith({String? title}) => Story(
        id: id,
        title: title ?? this.title,
        version: version,
        audioFile: audioFile,
        coverFile: coverFile,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'version': version,
        'audioFile': audioFile,
        if (coverFile != null) 'coverFile': coverFile,
      };

  factory Story.fromJson(Map<String, dynamic> json) => Story(
        id: json['id'] as String,
        title: json['title'] as String,
        version: json['version'] as int,
        audioFile: json['audioFile'] as String,
        coverFile: json['coverFile'] as String?,
      );
}

/// Una voce del catalogo online (catalog.json).
class CatalogEntry {
  const CatalogEntry({
    required this.id,
    required this.title,
    required this.version,
    required this.audioUrl,
    this.coverUrl,
  });

  final String id;
  final String title;
  final int version;
  final Uri audioUrl;
  final Uri? coverUrl;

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
    if (audio is! String || audio.isEmpty) continue;
    if (version is! int) continue;
    if (!seen.add(id)) continue;

    final audioUrl = _resolve(catalogUrl, audio);
    if (audioUrl == null) continue;

    entries.add(CatalogEntry(
      id: id,
      title: title.trim(),
      version: version,
      audioUrl: audioUrl,
      coverUrl: cover is String && cover.isNotEmpty
          ? _resolve(catalogUrl, cover)
          : null,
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
