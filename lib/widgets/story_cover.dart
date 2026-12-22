import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../models/story.dart';
import '../services/library.dart';
import '../theme.dart';

/// Copertina della storia, o un riquadro colorato con l'iniziale se manca.
class StoryCover extends StatelessWidget {
  const StoryCover({super.key, required this.library, required this.story});

  final StoryLibrary library;
  final Story story;

  @override
  Widget build(BuildContext context) {
    final cover = story.coverFile;
    final file = cover == null ? null : File(library.absolute(cover));
    if (file != null && file.existsSync()) {
      return Image.file(file, fit: BoxFit.cover);
    }
    // Colore stabile per storia (String.hashCode può cambiare tra avvii).
    final seed = story.id.codeUnits.fold<int>(0, (a, b) => a + b);
    final color = AppColors.placeholders[seed % AppColors.placeholders.length];
    return ColoredBox(
      color: color,
      child: Center(
        child: Text(
          story.title.characters.first.toUpperCase(),
          style: const TextStyle(
            fontSize: 72,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
