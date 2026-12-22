import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:storyteller/models/story.dart';

void main() {
  final base = Uri.parse('https://storie.example.com/catalogo/catalog.json');

  test('risolve i percorsi relativi rispetto al catalogo', () {
    final entries = parseCatalog(
      jsonEncode({
        'stories': [
          {
            'id': 'tre-porcellini',
            'title': '  I tre porcellini ',
            'audio': 'audio/tre-porcellini.mp3',
            'cover': '/covers/tre.jpg',
            'version': 2,
          },
          {
            'id': 'cappuccetto',
            'title': 'Cappuccetto Rosso',
            'audio': 'https://cdn.example.com/cappuccetto.m4a',
          },
        ],
      }),
      base,
    );

    expect(entries, hasLength(2));
    expect(entries[0].title, 'I tre porcellini');
    expect(entries[0].version, 2);
    expect(entries[0].audioUrl.toString(),
        'https://storie.example.com/catalogo/audio/tre-porcellini.mp3');
    expect(entries[0].coverUrl.toString(),
        'https://storie.example.com/covers/tre.jpg');
    expect(entries[1].version, 1);
    expect(entries[1].coverUrl, isNull);
  });

  test('scarta voci non valide, duplicate o pericolose', () {
    final entries = parseCatalog(
      jsonEncode({
        'stories': [
          {'id': '../etc', 'title': 'Fuga', 'audio': 'a.mp3'},
          {'id': 'Maiuscole', 'title': 'No', 'audio': 'a.mp3'},
          {'id': 'senza-titolo', 'audio': 'a.mp3'},
          {'id': 'senza-audio', 'title': 'No'},
          {'id': 'file', 'title': 'No', 'audio': 'file:///etc/passwd'},
          {'id': 'versione', 'title': 'No', 'audio': 'a.mp3', 'version': '2'},
          {'id': 'buona', 'title': 'Buona', 'audio': 'a.mp3'},
          {'id': 'buona', 'title': 'Doppione', 'audio': 'b.mp3'},
          'non un oggetto',
        ],
      }),
      base,
    );

    expect(entries.map((e) => e.id), ['buona']);
    expect(entries.single.title, 'Buona');
  });

  test('errore chiaro se il catalogo è rotto', () {
    expect(() => parseCatalog('{non json', base),
        throwsA(isA<CatalogFormatException>()));
    expect(() => parseCatalog('{"storie": []}', base),
        throwsA(isA<CatalogFormatException>()));
  });
}
