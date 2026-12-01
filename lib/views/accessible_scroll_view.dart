import 'package:material_ui/material_ui.dart';

/// Botões visíveis permitem percorrer conteúdo ampliado sem depender de gestos.
class AccessibleScrollView extends StatefulWidget {
  const AccessibleScrollView({
    required this.child,
    this.padding,
    this.title,
    this.showBack = false,
    super.key,
  });
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final String? title;
  final bool showBack;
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
      if (widget.showBack)
        Semantics(
          label: 'Voltar à tela anterior',
          container: true,
          button: true,
          excludeSemantics: true,
          onTap: () => Navigator.maybePop(context),
          child: TextButton(
            onPressed: () => Navigator.maybePop(context),
            child: const ExcludeSemantics(child: Text('Voltar')),
          ),
        ),
      Expanded(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          controller: controller,
          padding: widget.padding,
          child: widget.title == null
              ? widget.child
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        widget.title!,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    const SizedBox(height: 16),
                    widget.child,
                  ],
                ),
        ),
      ),
      Row(
        children: [
          Expanded(
            child: Semantics(
              label: 'Rolar para cima',
              container: true,
              button: true,
              excludeSemantics: true,
              onTap: () => move(-1),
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
              container: true,
              button: true,
              excludeSemantics: true,
              onTap: () => move(1),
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
