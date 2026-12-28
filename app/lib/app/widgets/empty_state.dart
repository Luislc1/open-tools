import 'package:material_ui/material_ui.dart';

/// Mensagem centralizada, com rolagem para caber com fonte ampliada.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.message, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: kTabLabelPadding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              ?action,
            ],
          ),
        ),
      ),
    );
  }
}
