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

  test('senza audio serve il testo; un audio sbagliato non diventa testo', () {
    final entries = parseCatalog(
      jsonEncode({
        'stories': [
          {'id': 'testo', 'title': 'Testo', 'text': 'Un giorno.'},
          {'id': 'vuoto', 'title': 'No', 'text': '  '},
          {'id': 'rotto', 'title': 'No', 'text': 'Un giorno.', 'audio': 3},
        ],
      }),
      base,
    );
    expect(entries.map((e) => e.id), ['testo']);
    expect(entries.single.audioUrl, isNull);
  });

  test('legge le informazioni facoltative e ignora i valori sbagliati', () {
    final entries = parseCatalog(
      jsonEncode({
        'stories': [
          {
            'id': 'completa',
            'title': 'A',
            'audio': 'a.mp3',
            'reader': ' Valeria ',
            'genre': 'Avventura',
            'ageMin': 3,
            'ageMax': 6,
            'duration': 186,
            'abstract': ' Due righe. ',
            'text': ' Uno.\n\nDue. \n',
            'parentNote': ' C’è un lupo. ',
            'questions': [' Perché? ', '', 3, 'E tu?'],
          },
          {
            'id': 'sbagliata',
            'title': 'B',
            'audio': 'b.mp3',
            'reader': 5,
            'genre': ' ',
            'ageMin': 8,
            'ageMax': 4,
            'duration': '3:06',
            'abstract': '',
            'text': 3,
            'questions': 'Perché?',
          },
        ],
      }),
      base,
    );

    expect(entries, hasLength(2));
    expect(entries[0].info.toJson(), {
      'reader': 'Valeria',
      'genre': 'Avventura',
      'ageMin': 3,
      'ageMax': 6,
      'duration': 186,
      'abstract': 'Due righe.',
      'text': 'Uno.\n\nDue.',
      'parentNote': 'C’è un lupo.',
      'questions': ['Perché?', 'E tu?'],
    });
    expect(entries[1].info.toJson(), isEmpty);
  });

  test('errore chiaro se il catalogo è rotto', () {
    expect(() => parseCatalog('{non json', base),
        throwsA(isA<CatalogFormatException>()));
    expect(() => parseCatalog('{"storie": []}', base),
        throwsA(isA<CatalogFormatException>()));
  });
}
