import 'package:material_ui/material_ui.dart';

/// Botões visíveis permitem percorrer conteúdo ampliado sem depender de gestos.
class AccessibleScrollView extends StatefulWidget {
  const AccessibleScrollView({required this.child, this.padding, super.key});
  final Widget child;
  final EdgeInsetsGeometry? padding;
  @override
  State<AccessibleScrollView> createState() => _AccessibleScrollViewState();
}

class _AccessibleScrollViewState extends State<AccessibleScrollView> {
  final controller = ScrollController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void move(int direction) {
    FocusScope.of(context).unfocus();
    if (!controller.hasClients) return;
    final position = controller.position;
    controller.animateTo(
      (position.pixels + direction * position.viewportDimension * .8).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      ),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          controller: controller,
          padding: widget.padding,
          child: widget.child,
        ),
      ),
      Row(
        children: [
          Expanded(
            child: Semantics(
              label: 'Rolar para cima',
              child: Tooltip(
                message: 'Rolar para cima',
                child: FilledButton.tonal(
                  onPressed: () => move(-1),
                  child: const Icon(Icons.arrow_upward, size: 32),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              label: 'Rolar para baixo',
              child: Tooltip(
                message: 'Rolar para baixo',
                child: FilledButton.tonal(
                  onPressed: () => move(1),
                  child: const Icon(Icons.arrow_downward, size: 32),
                ),
              ),
            ),
          ),
        ],
      ),
    ],
  );
}
