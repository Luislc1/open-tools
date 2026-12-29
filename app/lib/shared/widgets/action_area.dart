import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// A margem da ação principal no pé da tela.
class ActionArea extends StatelessWidget {
  const ActionArea({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        10,
        AppSizes.screenMargin,
        max(AppSizes.actionMinBottom, safe + AppSizes.actionAboveSafeArea),
      ),
      child: child,
    );
  }
}
