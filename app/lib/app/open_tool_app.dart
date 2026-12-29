import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../shared/theme/tokens.dart';
import 'composition.dart';
import 'navigation/app_router.dart';
import 'profile/profile_view_model.dart';
import 'settings/theme_controller.dart';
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

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(widget.composition.resume()),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ToolCatalog>.value(value: widget.composition.catalog),
        ChangeNotifierProvider<ThemeController>.value(
          value: widget.composition.theme,
        ),
        ChangeNotifierProvider(
          create: (_) => ProfileViewModel(widget.composition.profileRepository),
        ),
      ],
      child: Builder(
        builder: (context) => MaterialApp.router(
          debugShowCheckedModeBanner: false,
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            // As do material_ui; as geradas pelo l10n são as do SDK antigo.
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: const [Locale('pt', 'BR')],
          theme: buildAppTheme(Brightness.light),
          darkTheme: buildAppTheme(Brightness.dark),
          themeMode: context.select<ThemeController, ThemeMode>((t) => t.mode),
          // A troca vale na hora, sem uma mistura dos dois temas no meio.
          themeAnimationStyle: AnimationStyle.noAnimation,
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: systemOverlayFor(Theme.of(context).brightness),
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: AppTextScale.max,
              child: child!,
            ),
          ),
          routerConfig: _router,
        ),
      ),
    );
  }
}
