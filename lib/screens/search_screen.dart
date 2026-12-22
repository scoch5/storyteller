import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models/story_filter.dart';
import '../theme.dart';
import '../widgets/story_grid.dart';

/// Ricerca tra le storie scaricate: testo libero più età, durata, ascolto,
/// lettore e genere.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.state});

  final AppState state;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _text = TextEditingController();
  int? _age;
  String? _reader;
  String? _genre;
  LengthRange? _length;
  ListeningFilter? _listening;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final log = widget.state.log;
    final inset = MediaQuery.paddingOf(context);
    return Scaffold(
      body: SafeArea(
        top: false, // la lista scorre fino ai bordi
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([state.library, state.settings, log, _text]),
          builder: (context, _) {
            final listen = state.settings.mode.canListen;
            final stories = state.stories;
            final options = FilterOptions.of(stories);
            final found = StoryFilter(
              text: _text.text,
              age: _age,
              reader: _reader,
              genre: _genre,
              length: _length,
              listening: _listening,
              noteOf: log.of,
            ).apply(stories);
            return CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(child: SizedBox(height: inset.top)),
                SliverToBoxAdapter(child: _searchBar(context)),
                SliverToBoxAdapter(
                  child: _FilterRow<int>(
                    title: 'Età',
                    values: options.ages,
                    selected: _age,
                    label: (age) => age == 1 ? '1 anno' : '$age anni',
                    onSelected: (v) => setState(() => _age = v),
                  ),
                ),
                SliverToBoxAdapter(
                  child: _FilterRow<LengthRange>(
                    title: 'Durata',
                    values: listen ? options.lengths : const [],
                    selected: _length,
                    label: (v) => v.label,
                    onSelected: (v) => setState(() => _length = v),
                  ),
                ),
                SliverToBoxAdapter(
                  child: _FilterRow<ListeningFilter>(
                    title: 'Le mie storie',
                    values: [
                      for (final f in ListeningFilter.values)
                        // Il punto di ripresa c'è solo per l'ascolto.
                        if (listen || f != ListeningFilter.started) f,
                    ],
                    selected: _listening,
                    label: (v) => listen ? v.label : v.readingLabel,
                    onSelected: (v) => setState(() => _listening = v),
                  ),
                ),
                SliverToBoxAdapter(
                  child: _FilterRow<String>(
                    title: 'Chi legge',
                    values: listen ? options.readers : const [],
                    selected: _reader,
                    label: (v) => v,
                    onSelected: (v) => setState(() => _reader = v),
                  ),
                ),
                SliverToBoxAdapter(
                  child: _FilterRow<String>(
                    title: 'Genere',
                    values: options.genres,
                    selected: _genre,
                    label: (v) => v,
                    onSelected: (v) => setState(() => _genre = v),
                  ),
                ),
                if (found.isEmpty)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(48),
                      child: Text(
                        'Nessuna storia trovata',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 20, color: AppColors.text),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + inset.bottom),
                    sliver: StoryGrid(state: state, stories: found),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _searchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 24, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Indietro',
            iconSize: 30,
            style: IconButton.styleFrom(minimumSize: const Size(56, 56)),
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          Expanded(
            child: TextField(
              controller: _text,
              textInputAction: TextInputAction.search,
              autocorrect: false,
              style: const TextStyle(fontSize: 20, color: AppColors.text),
              decoration: InputDecoration(
                hintText: 'Cerca una storia',
                hintStyle: const TextStyle(color: AppColors.textDim),
                filled: true,
                fillColor: AppColors.card,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _text.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Cancella il testo',
                        onPressed: _text.clear,
                        icon: const Icon(Icons.close_rounded),
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Una riga di filtri; toccando di nuovo quello scelto si toglie.
class _FilterRow<T> extends StatelessWidget {
  const _FilterRow({
    required this.title,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
  });

  final String title;
  final List<T> values;
  final T? selected;
  final String Function(T) label;
  final ValueChanged<T?> onSelected;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
          child: Text(
            title,
            style: const TextStyle(fontSize: 15, color: AppColors.textDim),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
          child: Row(
            children: [
              for (final value in values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(label(value)),
                    labelStyle: TextStyle(
                      fontSize: 17,
                      color: value == selected
                          ? AppColors.background
                          : AppColors.text,
                    ),
                    padding: const EdgeInsets.all(8),
                    showCheckmark: false,
                    backgroundColor: AppColors.card,
                    selectedColor: AppColors.accent,
                    selected: value == selected,
                    onSelected: (on) => onSelected(on ? value : null),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
