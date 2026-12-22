import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../models/story.dart';

class SyncException implements Exception {
  SyncException(this.message);
  final String message;
  @override
  String toString() => message;
}

class SyncResult {
  const SyncResult({
    required this.total,
    required this.downloaded,
    required this.removed,
    required this.failed,
  });

  final int total;
  final int downloaded;
  final int removed;
  final List<String> failed;
}

/// Il catalogo online di Cantastorie.
final catalogUrl = Uri.parse('https://storie.dueper.net/catalog.json');

/// Le storie salvate sul dispositivo, sincronizzate con il catalogo online.
class StoryLibrary extends ChangeNotifier {
  StoryLibrary(this.rootDir);

  /// Cartella documenti dell'app.
  final Directory rootDir;

  List<Story> _stories = const [];
  List<Story> get stories => _stories;

  bool _syncing = false;
  bool get syncing => _syncing;

  File get _manifest => File(p.join(rootDir.path, 'library.json'));

  String absolute(String relativePath) => p.join(rootDir.path, relativePath);

  Future<void> load() async {
    if (!await _manifest.exists()) return;
    try {
      final json = jsonDecode(await _manifest.readAsString()) as List;
      _stories = [
        for (final item in json) Story.fromJson(item as Map<String, dynamic>),
      ].where(_audioReady).toList();
    } catch (_) {
      // Manifest rovinato: si riparte vuoti, la prossima sincronizzazione
      // riscarica tutto.
      _stories = const [];
    }
    notifyListeners();
  }

  /// Vero anche per le storie senza audio, che si possono solo leggere.
  bool _audioReady(Story s) =>
      !s.hasAudio || File(absolute(s.audioFile!)).existsSync();

  /// Scarica le storie nuove o aggiornate e cancella quelle tolte dal
  /// catalogo. Se una storia non si scarica, resta la versione precedente.
  Future<SyncResult> sync(
    Uri catalogUrl, {
    http.Client? client,
    void Function(int done, int total)? onProgress,
  }) async {
    if (_syncing) throw SyncException('Aggiornamento già in corso');
    _syncing = true;
    notifyListeners();
    final c = client ?? http.Client();
    try {
      final http.Response res;
      try {
        res = await c.get(catalogUrl).timeout(const Duration(seconds: 30));
      } catch (_) {
        throw SyncException('Catalogo non raggiungibile. Controlla la '
            'connessione a internet.');
      }
      if (res.statusCode != 200) {
        throw SyncException(
            'Catalogo non raggiungibile (errore HTTP ${res.statusCode})');
      }
      final List<CatalogEntry> entries;
      try {
        entries = parseCatalog(utf8.decode(res.bodyBytes), catalogUrl);
      } on CatalogFormatException catch (e) {
        throw SyncException(e.message);
      }

      final existing = {for (final s in _stories) s.id: s};
      final next = <Story>[];
      final failed = <String>[];
      var downloaded = 0;

      for (var i = 0; i < entries.length; i++) {
        onProgress?.call(i, entries.length);
        final entry = entries[i];
        final old = existing[entry.id];
        if (old != null &&
            old.version == entry.version &&
            old.hasAudio == (entry.audioUrl != null) &&
            _audioReady(old)) {
          next.add(old.withDetails(title: entry.title, info: entry.info));
          continue;
        }
        try {
          next.add(await _downloadStory(c, entry));
          downloaded++;
        } catch (_) {
          failed.add(entry.title);
          if (old != null) next.add(old);
        }
      }
      onProgress?.call(entries.length, entries.length);

      final keep = next.map((s) => s.id).toSet();
      var removed = 0;
      for (final old in _stories) {
        if (keep.contains(old.id)) continue;
        await _deleteDir(_storyDir(old.id));
        removed++;
      }

      _stories = next;
      await _save();
      return SyncResult(
        total: next.length,
        downloaded: downloaded,
        removed: removed,
        failed: failed,
      );
    } finally {
      if (client == null) c.close();
      _syncing = false;
      notifyListeners();
    }
  }

  String _storyDir(String id) => p.join('stories', id);

  /// Scarica in una cartella temporanea e sostituisce la vecchia versione
  /// solo quando tutti i file sono arrivati.
  Future<Story> _downloadStory(http.Client c, CatalogEntry entry) async {
    final finalDir = _storyDir(entry.id);
    final tmpDir = '$finalDir.tmp';
    await _deleteDir(tmpDir);
    await Directory(absolute(tmpDir)).create(recursive: true);
    try {
      String? audioName;
      if (entry.audioUrl case final url?) {
        audioName = 'audio${_extension(url, _audioExt, '.mp3')}';
        await _downloadFile(c, url, p.join(tmpDir, audioName));
      }

      String? coverName;
      if (entry.coverUrl != null) {
        coverName = 'cover${_extension(entry.coverUrl!, _imageExt, '.jpg')}';
        try {
          await _downloadFile(c, entry.coverUrl!, p.join(tmpDir, coverName));
        } catch (_) {
          coverName = null; // senza copertina la storia funziona lo stesso
        }
      }

      await _deleteDir(finalDir);
      await Directory(absolute(tmpDir)).rename(absolute(finalDir));
      return Story(
        id: entry.id,
        title: entry.title,
        version: entry.version,
        audioFile: audioName == null ? null : p.join(finalDir, audioName),
        coverFile: coverName == null ? null : p.join(finalDir, coverName),
        info: entry.info,
      );
    } catch (_) {
      await _deleteDir(tmpDir);
      rethrow;
    }
  }

  Future<void> _downloadFile(http.Client c, Uri url, String relPath) async {
    final res = await c
        .send(http.Request('GET', url))
        .timeout(const Duration(seconds: 30));
    if (res.statusCode != 200) {
      throw SyncException('HTTP ${res.statusCode} su $url');
    }
    final sink = File(absolute(relPath)).openWrite();
    try {
      await res.stream.pipe(sink);
    } finally {
      await sink.close();
    }
  }

  Future<void> _deleteDir(String relPath) async {
    final dir = Directory(absolute(relPath));
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  Future<void> _save() async {
    await rootDir.create(recursive: true);
    final tmp = File('${_manifest.path}.tmp');
    await tmp.writeAsString(jsonEncode([for (final s in _stories) s.toJson()]));
    await tmp.rename(_manifest.path);
  }

  static const _audioExt = {'.mp3', '.m4a', '.aac', '.wav'};
  static const _imageExt = {'.jpg', '.jpeg', '.png', '.webp'};

  static String _extension(Uri url, Set<String> allowed, String fallback) {
    final ext = p.extension(url.path).toLowerCase();
    return allowed.contains(ext) ? ext : fallback;
  }
}
