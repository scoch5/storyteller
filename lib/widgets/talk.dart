import 'package:material_ui/material_ui.dart';

import '../models/story.dart';
import '../theme.dart';

/// Domande che un grande legge ad alta voce, per parlare della storia.
class TalkQuestions extends StatelessWidget {
  const TalkQuestions({super.key, required this.questions, this.size = 19});

  final List<String> questions;

  /// Grandezza del testo: in lettura è quella scelta per la storia.
  final double size;

  static const title = 'Parlatene insieme';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Un consiglio per i grandi: leggete queste domande ad alta voce. '
          'Non ci sono risposte giuste o sbagliate.',
          style: TextStyle(fontSize: 16, height: 1.4, color: AppColors.textDim),
        ),
        for (final q in questions) ...[
          SizedBox(height: size * .8),
          Text(
            q,
            style: TextStyle(fontSize: size, height: 1.4, color: AppColors.text),
          ),
        ],
      ],
    );
  }
}

/// Le domande dopo l'ascolto, sopra la pagina della storia.
Future<void> showTalk(BuildContext context, Story story) => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.card,
        scrollable: true,
        icon: const Icon(Icons.forum_rounded, size: 36),
        iconColor: AppColors.accent,
        title: const Text(TalkQuestions.title),
        content: TalkQuestions(questions: story.info.questions),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(48, 48),
              textStyle: const TextStyle(fontSize: 18),
            ),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Chiudi'),
          ),
        ],
      ),
    );
