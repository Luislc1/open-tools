import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Título grande de uma aba, com uma ação opcional que desce de linha quando
/// não cabe ao lado.
class TabTitle extends StatelessWidget {
  const TabTitle(this.title, {super.key, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.screenMargin),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              header: true,
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: AppTextScale.large,
                child: Text(title, style: AppText.title),
              ),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}
