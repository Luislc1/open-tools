import 'dart:math';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/theme/tokens.dart';
import '../../shared/widgets/tool_header.dart';
import '../theme/plate_color.dart';

/// O que a placa do início entrega à rota que um atalho abre, para ela virar o
/// cabeçalho. Vai no `extra` da navegação.
final class PlateEntry {
  const PlateEntry({
    required this.rect,
    required this.face,
    required this.title,
    required this.reduced,
    this.color,
  });

  /// Onde a placa está, na tela.
  final Rect rect;

  /// A frente da placa.
  final WidgetBuilder face;

  /// O título do verso, igual ao do cabeçalho da rota aberta.
  final String title;

  /// Com "Reduzir Movimento", só transparência.
  final bool reduced;

  /// A cor do verso, se não for a padrão do tema.
  final Color? color;
}

/// Dá às rotas de um módulo a entrada da placa virando, sem o módulo saber.
/// Uma rota com página própria fica como está.
RouteBase withPlateEntry(RouteBase route) {
  if (route is! GoRoute) return route;
  final builder = route.builder;
  if (builder == null || route.pageBuilder != null) return route;
  return GoRoute(
    path: route.path,
    name: route.name,
    parentNavigatorKey: route.parentNavigatorKey,
    redirect: route.redirect,
    onExit: route.onExit,
    caseSensitive: route.caseSensitive,
    routes: route.routes,
    pageBuilder: (context, state) => _PlatePage(
      key: state.pageKey,
      name: state.name ?? state.path,
      entry: state.extra is PlateEntry ? state.extra! as PlateEntry : null,
      // Um contexto abaixo da página, como o `builder` receberia.
      child: Builder(builder: (context) => builder(context, state)),
    ),
  );
}

class _PlatePage extends Page<Object?> {
  const _PlatePage({
    required this.child,
    required this.entry,
    super.key,
    super.name,
  });

  final Widget child;
  final PlateEntry? entry;

  @override
  Route<Object?> createRoute(BuildContext context) => _PlateRoute(this);
}

/// Uma rota do iOS que, aberta por um atalho, troca a entrada pela placa que
/// vira. Depois de aberta, é como as outras: voltar e gesto da borda iguais.
class _PlateRoute extends PageRoute<Object?>
    with MaterialRouteTransitionMixin<Object?> {
  _PlateRoute(_PlatePage page) : super(settings: page);

  _PlatePage get _page => settings as _PlatePage;

  PlateEntry? get _entry => _page.entry;

  bool _arrived = false;

  /// Vale também para voltar antes de chegar: a virada se desfaz de onde está.
  bool get _entering => _entry != null && !_arrived;

  @override
  Widget buildContent(BuildContext context) => _page.child;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => switch (_arrived ? null : _entry) {
    // Sem a placa, e depois de chegar, as durações do iOS.
    null => super.transitionDuration,
    PlateEntry(reduced: true) => AppMotion.flipReduced,
    _ => AppMotion.flip + AppMotion.flipContent,
  };

  @override
  void install() {
    super.install();
    // O controlador, e não `animation`: esta passa por "completa" no quadro em
    // que a rota é medida fora da tela.
    controller!.addStatusListener(_onStatus);
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _arrived) return;
    _arrived = true;
    controller!.duration = transitionDuration;
  }

  @override
  void dispose() {
    controller?.removeStatusListener(_onStatus);
    super.dispose();
  }

  /// Enquanto a placa vira, a tela de baixo fica parada.
  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      _entry == null ? super.delegatedTransition : _previousTransition;

  Widget? _previousTransition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    bool allowSnapshotting,
    Widget? child,
  ) => _entering
      ? child
      : super.delegatedTransition?.call(
          context,
          animation,
          secondaryAnimation,
          allowSnapshotting,
          child,
        );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final entry = _entry;
    final entering = _entering;
    final page = super.buildTransitions(
      context,
      entering ? kAlwaysCompleteAnimation : animation,
      secondaryAnimation,
      child,
    );
    if (entry == null) return page;
    final flips = entering && !entry.reduced;
    // A estrutura não muda ao terminar, para a página não perder o estado.
    return Stack(
      fit: StackFit.expand,
      children: [
        if (flips) _Flip(animation: animation, entry: entry),
        FadeTransition(
          key: const ValueKey('plate-page'),
          opacity: !entering
              ? kAlwaysCompleteAnimation
              : entry.reduced
              ? animation
              : animation.drive(
                  CurveTween(
                    curve: Interval(
                      AppMotion.flip.inMicroseconds /
                          (AppMotion.flip + AppMotion.flipContent)
                              .inMicroseconds,
                      1,
                      curve: Curves.easeOut,
                    ),
                  ),
                ),
          alwaysIncludeSemantics: true,
          child: page,
        ),
      ],
    );
  }
}

/// O início some e a placa gira no eixo horizontal: aos 90 graus troca de face
/// e chega ao alto como cabeçalho. Só desenho: não recebe toque nem foco.
class _Flip extends StatelessWidget {
  const _Flip({required this.animation, required this.entry});

  final Animation<double> animation;
  final PlateEntry entry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final media = MediaQuery.of(context);
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    final header = Size(
      media.size.width,
      media.padding.top +
          (large ? AppPlate.headerLargeHeight : AppPlate.headerHeight),
    );
    final total = (AppMotion.flip + AppMotion.flipContent).inMicroseconds;
    // Desenhada uma vez: a cada quadro só mudam o lugar e o giro.
    final front = SizedBox.fromSize(
      size: entry.rect.size,
      child: Builder(builder: entry.face),
    );
    final back = SizedBox.fromSize(
      size: header,
      child: PlateColor(
        color: entry.color,
        child: ToolHeader(title: entry.title),
      ),
    );
    return IgnorePointer(
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, _) {
            final elapsed = animation.value * total;
            final t = AppMotion.flipCurve.transform(
              min(1, elapsed / AppMotion.flip.inMicroseconds),
            );
            final rect = Rect.lerp(entry.rect, Offset.zero & header, t)!;
            final showsBack = t >= 0.5;
            return Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: colors.background.withValues(
                      alpha: min(
                        1,
                        elapsed / AppMotion.flipExit.inMicroseconds,
                      ),
                    ),
                  ),
                ),
                // A placa saiu do lugar: a de baixo não aparece atrás dela.
                Positioned.fromRect(
                  rect: entry.rect,
                  child: ColoredBox(color: colors.background),
                ),
                Positioned.fromRect(
                  rect: rect,
                  child: Transform(
                    key: const ValueKey('plate-flip'),
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 1 / AppMotion.flipPerspective)
                      // O verso já vem meia volta adiantado, para ficar de pé.
                      ..rotateX(pi * t - (showsBack ? pi : 0)),
                    child: Material(
                      type: MaterialType.transparency,
                      child: FittedBox(
                        fit: BoxFit.fill,
                        child: showsBack ? back : front,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
