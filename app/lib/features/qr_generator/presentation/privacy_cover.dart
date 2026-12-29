import 'package:material_ui/material_ui.dart';

import '../../../shared/theme/tokens.dart';

/// Cobre a tela quando o app sai da frente, para o que é sensível não aparecer
/// na miniatura que o iPhone guarda.
class PrivacyCover extends StatefulWidget {
  const PrivacyCover({super.key, required this.active, required this.child});

  /// Há o que esconder agora.
  final bool active;
  final Widget child;

  static const coverKey = ValueKey('privacy-cover');

  @override
  State<PrivacyCover> createState() => _PrivacyCoverState();
}

class _PrivacyCoverState extends State<PrivacyCover> {
  late final AppLifecycleListener _lifecycle;
  bool _away = false;

  @override
  void initState() {
    super.initState();
    // Já no primeiro aviso, `inactive`: depois dele o app para de desenhar.
    _lifecycle = AppLifecycleListener(
      onInactive: () => _set(true),
      onResume: () => _set(false),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _set(bool away) {
    if (mounted && away != _away) setState(() => _away = away);
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      widget.child,
      if (_away && widget.active)
        ColoredBox(
          key: PrivacyCover.coverKey,
          color: context.colors.background,
        ),
    ],
  );
}
