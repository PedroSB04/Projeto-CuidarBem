import 'package:material_ui/material_ui.dart';

/// Navegação visível que quebra linhas em vez de comprimir rótulos ampliados.
class SectionNavigation extends StatelessWidget {
  const SectionNavigation({
    required this.labels,
    required this.selected,
    required this.onSelected,
    super.key,
  });
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var index = 0; index < labels.length; index++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Semantics(
            selected: selected == index,
            child: FilledButton.tonal(
              style: FilledButton.styleFrom(
                backgroundColor: selected == index
                    ? Theme.of(context).colorScheme.primary
                    : null,
                foregroundColor: selected == index
                    ? Theme.of(context).colorScheme.onPrimary
                    : null,
              ),
              onPressed: () => onSelected(index),
              child: Text(labels[index]),
            ),
          ),
        ),
      const Divider(height: 32),
    ],
  );
}
