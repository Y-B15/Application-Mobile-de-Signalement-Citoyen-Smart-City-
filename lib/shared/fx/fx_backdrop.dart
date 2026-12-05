import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'fx_art.dart';
import 'fx_palette.dart';

/// Où poser la zone d'effet.
enum FxPos { top, bottom, full }

/// Une couche d'effet (Figma : calque « FX · … » d'un écran).
class FxLayerSpec {
  const FxLayerSpec(
    this.kind, {
    this.height,
    this.pos = FxPos.top,
    this.fade,
    this.opacity = 1,
    this.y = 0,
    this.hot = false,
    this.cx,
    this.cy,
    this.radius,
    this.overlay = false,
  });

  final FxKind kind;

  /// Hauteur de la zone (null = tout l'écran).
  final double? height;
  final FxPos pos;

  /// Début du fondu vers la couleur de fond (0 à 1 de la hauteur ; null = aucun).
  final double? fade;
  final double opacity;
  final double y;
  final bool hot;
  final double? cx;
  final double? cy;
  final double? radius;

  /// true : dessinée AU-DESSUS du contenu (scanlines, objectif).
  final bool overlay;
}

/// Un jeu de couches par écran (voir le tableau « écran → effets »).
enum FxPreset {
  onboarding1,
  onboarding2,
  onboarding3,
  login,
  register,
  forgot,
  resetSent,
  newReport,
  camera,
  confirmation,
  detail,
  myArea,
  notifications,
  emptyNotifications,
  settings,
  editProfile,
  comments,
  badges,
  stats,
  categories,
  urgentForm,
  urgentConfirm,
  dashboard,
}

const Map<FxPreset, List<FxLayerSpec>> _presets = {
  FxPreset.onboarding1: [
    FxLayerSpec(FxKind.thermal, height: 300, fade: .5),
    FxLayerSpec(FxKind.noise, height: 300, opacity: .8),
  ],
  FxPreset.onboarding2: [FxLayerSpec(FxKind.topo, height: 300, fade: .5)],
  FxPreset.onboarding3: [
    FxLayerSpec(FxKind.sky, height: 300, fade: .6),
    FxLayerSpec(FxKind.grass, height: 140, pos: FxPos.bottom, opacity: .9),
  ],
  FxPreset.login: [
    FxLayerSpec(FxKind.aurora, height: 240, pos: FxPos.bottom),
    FxLayerSpec(FxKind.fluted, height: 280, fade: .55),
    FxLayerSpec(FxKind.noise, height: 280, opacity: .8),
  ],
  FxPreset.register: [
    FxLayerSpec(FxKind.aurora, height: 240, pos: FxPos.bottom),
    FxLayerSpec(FxKind.dither, height: 240, fade: .5, opacity: .9),
  ],
  FxPreset.forgot: [
    FxLayerSpec(FxKind.aurora, height: 240, pos: FxPos.bottom),
    FxLayerSpec(FxKind.paper, height: 300, fade: .6),
  ],
  FxPreset.resetSent: [
    FxLayerSpec(FxKind.aurora, height: 240, pos: FxPos.bottom),
    FxLayerSpec(FxKind.caustics, height: 320, fade: .55),
    FxLayerSpec(FxKind.sparkles, height: 300),
  ],
  FxPreset.newReport: [FxLayerSpec(FxKind.dotmatrix, height: 220, fade: .5)],
  FxPreset.camera: [
    FxLayerSpec(FxKind.lens, overlay: true, opacity: .6),
    FxLayerSpec(FxKind.scanlines, overlay: true),
  ],
  FxPreset.confirmation: [
    FxLayerSpec(FxKind.aurora, height: 240, pos: FxPos.bottom),
    FxLayerSpec(FxKind.impress, height: 420, fade: .7, opacity: .8),
    FxLayerSpec(FxKind.iridescent, height: 420, fade: .7, cy: 200, radius: 92),
    FxLayerSpec(FxKind.sparkles, height: 380),
  ],
  FxPreset.detail: [FxLayerSpec(FxKind.blurphoto, height: 260, fade: .45)],
  FxPreset.myArea: [FxLayerSpec(FxKind.stipple, height: 260, fade: .6)],
  FxPreset.notifications: [FxLayerSpec(FxKind.felt, height: 260, fade: .6)],
  FxPreset.emptyNotifications: [
    FxLayerSpec(FxKind.ascii, height: 420, y: 90, fade: .6),
    FxLayerSpec(FxKind.scanlines, overlay: true),
  ],
  FxPreset.settings: [FxLayerSpec(FxKind.paper, height: 240, fade: .6)],
  FxPreset.editProfile: [
    FxLayerSpec(FxKind.aurora, height: 240, pos: FxPos.bottom),
    FxLayerSpec(FxKind.grainy, height: 240, fade: .55, opacity: .9),
  ],
  FxPreset.comments: [FxLayerSpec(FxKind.noise, opacity: .9)],
  FxPreset.badges: [
    FxLayerSpec(FxKind.sparkles, height: 260),
    FxLayerSpec(FxKind.iridescent, height: 260, fade: .6, opacity: .8, cx: 290, cy: 110, radius: 44),
  ],
  FxPreset.stats: [FxLayerSpec(FxKind.halftone, height: 220, fade: .5)],
  FxPreset.categories: [FxLayerSpec(FxKind.pixel, height: 240, fade: .6)],
  FxPreset.urgentForm: [
    FxLayerSpec(FxKind.aurora, height: 240, pos: FxPos.bottom),
    FxLayerSpec(FxKind.thermal, height: 280, fade: .55, hot: true),
  ],
  FxPreset.urgentConfirm: [
    FxLayerSpec(FxKind.aurora, height: 240, pos: FxPos.bottom),
    FxLayerSpec(FxKind.caustics, height: 320, fade: .55),
  ],
  FxPreset.dashboard: [
    FxLayerSpec(FxKind.blueprint, opacity: .6),
    FxLayerSpec(FxKind.thermal, height: 360, fade: .55, opacity: .7),
  ],
};

/// Horloge partagée par toutes les couches d'un écran (une seule boucle de 60 s).
class _FxClockScope extends InheritedWidget {
  const _FxClockScope({required this.clock, required super.child});

  final Animation<double> clock;

  static Animation<double> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_FxClockScope>()?.clock ??
      const AlwaysStoppedAnimation<double>(0);

  @override
  bool updateShouldNotify(_FxClockScope old) => old.clock != clock;
}

/// Fond d'écran « effets visuels » : place les couches derrière (et parfois
/// devant) [child].
///
/// - Les effets sont décoratifs : `IgnorePointer` + `ExcludeSemantics`.
/// - Sur un thème sombre, une vignette est ajoutée (sauf appareil photo).
/// - Si l'utilisateur a demandé « réduire les animations », rien ne bouge.
class FxBackdrop extends StatefulWidget {
  const FxBackdrop({
    super.key,
    required this.preset,
    required this.child,
    this.imageUrl,
    this.vignette = true,
  });

  final FxPreset preset;
  final Widget child;

  /// Photo du signalement (effet « blurphoto »).
  final String? imageUrl;
  final bool vignette;

  @override
  State<FxBackdrop> createState() => _FxBackdropState();
}

class _FxBackdropState extends State<FxBackdrop> with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  );
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce != _reduced || (!reduce && !_clock.isAnimating)) {
      _reduced = reduce;
      if (reduce) {
        _clock.stop();
      } else {
        _clock.repeat();
      }
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final specs = _presets[widget.preset] ?? const <FxLayerSpec>[];
    final behind = [for (final s in specs) if (!s.overlay) s];
    final front = [for (final s in specs) if (s.overlay) s];
    final dark = Theme.of(context).brightness == Brightness.dark;
    final withVignette = widget.vignette && dark && widget.preset != FxPreset.camera;

    Widget stack(List<FxLayerSpec> list, {bool vignetteFirst = false}) => IgnorePointer(
          child: ExcludeSemantics(
            child: TweenAnimationBuilder<double>(
              key: ValueKey<Object>((widget.preset, widget.imageUrl)),
              tween: Tween<double>(begin: 0, end: 1),
              duration: const Duration(milliseconds: 400),
              builder: (context, v, child) => Opacity(opacity: v, child: child),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (vignetteFirst)
                    const FxZone(spec: FxLayerSpec(FxKind.vignette)),
                  for (final s in list) FxZone(spec: s, imageUrl: widget.imageUrl),
                ],
              ),
            ),
          ),
        );

    return _FxClockScope(
      clock: _clock,
      child: Stack(
        fit: StackFit.expand,
        children: [
          stack(behind, vignetteFirst: withVignette),
          widget.child,
          if (front.isNotEmpty) stack(front),
        ],
      ),
    );
  }
}

/// Une couche d'effet positionnée dans la pile.
class FxZone extends StatefulWidget {
  const FxZone({super.key, required this.spec, this.imageUrl});

  final FxLayerSpec spec;
  final String? imageUrl;

  @override
  State<FxZone> createState() => _FxZoneState();
}

class _FxZoneState extends State<FxZone> {
  Size? _size;
  FxPalette? _pal;
  List<FxPiece> _pieces = const [];

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    final pal = FxPalette.of(context);
    final clock = _FxClockScope.of(context);

    Widget zone(double width, double height) {
      final size = Size(width, height);
      if (_size != size || _pal != pal) {
        _size = size;
        _pal = pal;
        final opts = FxOpts(hot: spec.hot, cx: spec.cx, cy: spec.cy, radius: spec.radius);
        final seed = spec.kind.index * 7919 + (height.round() % 97) + 1;
        _pieces = [
          ...buildFxPieces(spec.kind, pal, size, seed, opts),
          if (spec.fade != null) fxFadePiece(pal, spec.fade!),
        ];
      }

      Widget content;
      if (spec.kind == FxKind.blurphoto) {
        content = _BlurPhoto(url: widget.imageUrl, clock: clock, size: size, palette: pal, fade: spec.fade);
      } else {
        content = Stack(
          fit: StackFit.expand,
          children: [for (final piece in _pieces) _PieceView(piece: piece, size: size, clock: clock)],
        );
      }
      content = ClipRect(child: SizedBox(width: width, height: height, child: content));
      return spec.opacity < 1 ? Opacity(opacity: spec.opacity, child: content) : content;
    }

    return LayoutBuilder(
      builder: (context, cons) {
        final w = cons.maxWidth.isFinite ? cons.maxWidth : MediaQuery.sizeOf(context).width;
        final fullH = cons.maxHeight.isFinite ? cons.maxHeight : MediaQuery.sizeOf(context).height;
        final h = spec.height ?? fullH;
        final child = zone(w, h);
        switch (spec.pos) {
          case FxPos.bottom:
            return Align(alignment: Alignment.bottomCenter, child: child);
          case FxPos.full:
            return child;
          case FxPos.top:
            return Align(
              alignment: Alignment.topCenter,
              child: Padding(padding: EdgeInsets.only(top: spec.y), child: child),
            );
        }
      },
    );
  }
}

class _PiecePainter extends CustomPainter {
  _PiecePainter(this.draw);
  final FxDraw draw;

  @override
  void paint(Canvas canvas, Size size) => draw(canvas, size);

  @override
  bool shouldRepaint(_PiecePainter old) => old.draw != draw;
}

class _PieceView extends StatelessWidget {
  const _PieceView({required this.piece, required this.size, required this.clock});

  final FxPiece piece;
  final Size size;
  final Animation<double> clock;

  @override
  Widget build(BuildContext context) {
    final art = RepaintBoundary(
      child: CustomPaint(
        size: size,
        isComplex: true,
        willChange: false,
        painter: _PiecePainter(piece.draw),
      ),
    );
    final m = piece.motion;
    if (m.isStatic) return art;
    return AnimatedBuilder(
      animation: clock,
      child: art,
      builder: (context, child) {
        final v = m.at(clock.value * 60);
        Widget w = child!;
        if (m.spin > 0 || m.scale != 0) {
          final origin = m.pivot == null
              ? null
              : Offset(m.pivot!.dx - size.width / 2, m.pivot!.dy - size.height / 2);
          w = m.spin > 0
              ? Transform.rotate(angle: v.r, origin: origin, child: w)
              : Transform.scale(scale: v.s, origin: origin, child: w);
        }
        if (m.dx != 0 || m.dy != 0) {
          w = Transform.translate(offset: Offset(v.x, v.y), child: w);
        }
        if (m.fadeMin < 1) w = Opacity(opacity: math.min(1.0, math.max(0.0, v.o)), child: w);
        return w;
      },
    );
  }
}

/// Photo du signalement floutée (Figma : « Blurred photos »), avec un très lent
/// zoom « Ken Burns ».
class _BlurPhoto extends StatelessWidget {
  const _BlurPhoto({
    required this.url,
    required this.clock,
    required this.size,
    required this.palette,
    required this.fade,
  });

  final String? url;
  final Animation<double> clock;
  final Size size;
  final FxPalette palette;
  final double? fade;

  @override
  Widget build(BuildContext context) {
    final u = url;
    if (u == null || u.isEmpty) return const SizedBox.shrink();
    final fadeFrom = fade ?? 1;
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedBuilder(
          animation: clock,
          builder: (context, child) {
            final t = clock.value * 60 / 20; // boucle de 20 s
            final k = 1.03 + .03 * (0.5 + 0.5 * math.sin(t * 2 * math.pi));
            return Transform.scale(scale: k, child: child);
          },
          child: Opacity(
            opacity: palette.isDark ? .6 : .7,
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 13, sigmaY: 13),
              child: Image.network(
                u,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
        ),
        if (fade != null)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [palette.bg.withAlpha(0), palette.bg],
                  stops: [fadeFrom, 1],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
