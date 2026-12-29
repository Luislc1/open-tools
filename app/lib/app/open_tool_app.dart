import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../shared/theme/tokens.dart';
import 'composition.dart';
import 'navigation/app_router.dart';
import 'theme/app_theme.dart';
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
        debugShowCheckedModeBanner: false,
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          // As do material_ui; as geradas pelo l10n são as do SDK antigo.
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: const [Locale('pt', 'BR')],
        // Segue o sistema. A escolha manual é da T-11.
        theme: buildAppTheme(Brightness.light),
        darkTheme: buildAppTheme(Brightness.dark),
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: systemOverlayFor(Theme.of(context).brightness),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: AppTextScale.max,
            child: child!,
          ),
        ),
        routerConfig: _router,
      ),
    );
  }
}
