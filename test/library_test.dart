import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:storyteller/services/library.dart';

/// Server finto: risponde con il catalogo e i file indicati, conta le
/// richieste.
class FakeServer {
  Map<String, dynamic> catalog = {'stories': []};
  final files = <String, String>{};
  final requests = <String>[];
  int catalogStatus = 200;

  late final client = MockClient((req) async {
    final path = req.url.path;
    requests.add(path);
    if (path == '/catalog.json') {
      return http.Response(jsonEncode(catalog), catalogStatus);
    }
    final body = files[path];
    return body == null
        ? http.Response('not found', 404)
        : http.Response(body, 200);
  });
}

void main() {
  final catalogUrl = Uri.parse('https://storie.example.com/catalog.json');
  late Directory root;
  late FakeServer server;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('storyteller_test');
    server = FakeServer();
  });

  tearDown(() => root.delete(recursive: true));

  Map<String, dynamic> story(String id, {int version = 1, bool cover = true}) =>
      {
        'id': id,
        'title': 'Storia $id',
        'audio': 'audio/$id.mp3',
        if (cover) 'cover': 'covers/$id.png',
        'version': version,
      };

  test('scarica audio e copertine e li ritrova al riavvio', () async {
    server.catalog = {
      'stories': [story('uno'), story('due', cover: false)],
    };
    server.files['/audio/uno.mp3'] = 'AUDIO-UNO';
    server.files['/covers/uno.png'] = 'PNG-UNO';
    server.files['/audio/due.mp3'] = 'AUDIO-DUE';

    final lib = StoryLibrary(root);
    final progress = <String>[];
    final r = await lib.sync(catalogUrl,
        client: server.client, onProgress: (d, t) => progress.add('$d/$t'));

    expect(r.downloaded, 2);
    expect(r.failed, isEmpty);
    expect(progress.last, '2/2');
    expect(lib.stories.map((s) => s.id), ['uno', 'due']);
    final uno = lib.stories.first;
    expect(File(lib.absolute(uno.audioFile!)).readAsStringSync(), 'AUDIO-UNO');
    expect(File(lib.absolute(uno.coverFile!)).readAsStringSync(), 'PNG-UNO');
    expect(uno.audioFile, isNot(startsWith('/')), reason: 'percorsi relativi');

    final reloaded = StoryLibrary(root);
    await reloaded.load();
    expect(reloaded.stories.map((s) => s.title), ['Storia uno', 'Storia due']);
  });

  test('non riscarica le storie invariate, aggiorna e rimuove le altre',
      () async {
    server.catalog = {
      'stories': [story('uno'), story('due')],
    };
    server.files.addAll({
      '/audio/uno.mp3': 'v1',
      '/audio/due.mp3': 'v1',
      '/covers/uno.png': 'img',
      '/covers/due.png': 'img',
    });
    final lib = StoryLibrary(root);
    await lib.sync(catalogUrl, client: server.client);

    server.requests.clear();
    server.files['/audio/uno.mp3'] = 'v2';
    server.catalog = {
      'stories': [story('uno', version: 2)],
    };
    final r = await lib.sync(catalogUrl, client: server.client);

    expect(r.downloaded, 1);
    expect(r.removed, 1);
    expect(server.requests, isNot(contains('/audio/due.mp3')));
    expect(lib.stories.map((s) => s.id), ['uno']);
    expect(
        File(lib.absolute(lib.stories.single.audioFile!)).readAsStringSync(),
        'v2');
    expect(Directory('${root.path}/stories/due').existsSync(), isFalse);
  });

  test('lettore, genere ed età si aggiornano senza riscaricare', () async {
    server.catalog = {
      'stories': [story('uno', cover: false)],
    };
    server.files['/audio/uno.mp3'] = 'v1';
    final lib = StoryLibrary(root);
    await lib.sync(catalogUrl, client: server.client);

    server.requests.clear();
    server.catalog = {
      'stories': [
        {
          ...story('uno', cover: false),
          'reader': 'Valeria',
          'genre': 'Avventura',
          'ageMin': 3,
        },
      ],
    };
    final r = await lib.sync(catalogUrl, client: server.client);

    expect(r.downloaded, 0);
    expect(server.requests, ['/catalog.json']);
    final reloaded = StoryLibrary(root);
    await reloaded.load();
    expect(reloaded.stories.single.info.toJson(),
        {'reader': 'Valeria', 'genre': 'Avventura', 'ageMin': 3});
  });

  test('se il download fallisce resta la versione precedente', () async {
    server.catalog = {
      'stories': [story('uno', cover: false)],
    };
    server.files['/audio/uno.mp3'] = 'v1';
    final lib = StoryLibrary(root);
    await lib.sync(catalogUrl, client: server.client);

    server.files.remove('/audio/uno.mp3');
    server.catalog = {
      'stories': [story('uno', version: 2, cover: false)],
    };
    final r = await lib.sync(catalogUrl, client: server.client);

    expect(r.failed, ['Storia uno']);
    expect(lib.stories.single.version, 1);
    expect(
        File(lib.absolute(lib.stories.single.audioFile!)).readAsStringSync(),
        'v1');
    expect(Directory('${root.path}/stories/uno.tmp').existsSync(), isFalse);
  });

  test('una copertina mancante non blocca la storia', () async {
    server.catalog = {
      'stories': [story('uno')],
    };
    server.files['/audio/uno.mp3'] = 'audio';
    final lib = StoryLibrary(root);
    final r = await lib.sync(catalogUrl, client: server.client);

    expect(r.downloaded, 1);
    expect(lib.stories.single.coverFile, isNull);
  });

  test('storia solo da leggere: resta al riavvio e poi riceve l\'audio',
      () async {
    final onlyText = {'id': 'uno', 'title': 'Uno', 'text': 'Un giorno.'};
    server.catalog = {
      'stories': [onlyText],
    };
    final lib = StoryLibrary(root);
    final r = await lib.sync(catalogUrl, client: server.client);
    expect(r.failed, isEmpty);
    expect(lib.stories.single.hasAudio, isFalse);

    final reloaded = StoryLibrary(root);
    await reloaded.load();
    expect(reloaded.stories.single.info.text, 'Un giorno.');
    server.requests.clear();
    expect((await reloaded.sync(catalogUrl, client: server.client)).downloaded,
        0);

    // L'audio arriva nel catalogo ma non si scarica: il testo resta.
    server.catalog = {
      'stories': [
        {...onlyText, 'audio': 'audio/uno.mp3'},
      ],
    };
    expect((await reloaded.sync(catalogUrl, client: server.client)).failed,
        ['Uno']);
    expect(reloaded.stories.single.hasAudio, isFalse);

    server.files['/audio/uno.mp3'] = 'v1';
    await reloaded.sync(catalogUrl, client: server.client);
    final audio = reloaded.stories.single.audioFile!;
    expect(File(reloaded.absolute(audio)).readAsStringSync(), 'v1');
  });

  test('catalogo irraggiungibile: errore e nessuna modifica', () async {
    server.catalogStatus = 404;
    final lib = StoryLibrary(root);
    await expectLater(lib.sync(catalogUrl, client: server.client),
        throwsA(isA<SyncException>()));
    expect(lib.syncing, isFalse);
    expect(lib.stories, isEmpty);
  });
}
