import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import 'composition.dart';
import 'navigation/app_router.dart';
import 'tool_catalog.dart';

class OpenToolApp extends StatefulWidget {
  const OpenToolApp({super.key, required this.composition});

  final AppComposition composition;

  @override
  State<OpenToolApp> createState() => _OpenToolAppState();
}

class _OpenToolAppState extends State<OpenToolApp> {
  late final GoRouter _router = buildAppRouter(widget.composition.catalog);

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Provider<ToolCatalog>.value(
      value: widget.composition.catalog,
      child: MaterialApp.router(
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          // As do material_ui; as geradas pelo l10n são as do SDK antigo.
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: const [Locale('pt', 'BR')],
        routerConfig: _router,
      ),
    );
  }
}
