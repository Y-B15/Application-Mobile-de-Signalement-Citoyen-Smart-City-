import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'fx_motion.dart';
import 'fx_palette.dart';

typedef FxDraw = void Function(Canvas canvas, Size size);

/// Un morceau d'effet : un dessin statique (mis en cache) + un mouvement.
class FxPiece {
  const FxPiece(this.draw, {this.motion = FxMotion.none});
  final FxDraw draw;
  final FxMotion motion;
}

/// Les effets visuels (Figma : calques « FX · … »).
enum FxKind {
  thermal,
  fluted,
  caustics,
  halftone,
  mountains,
  blueprint,
  felt,
  dither,
  grainy,
  paper,
  topo,
  grass,
  noise,
  impress,
  dotmatrix,
  sky,
  pixel,
  stipple,
  lens,
  ascii,
  iridescent,
  blurphoto,
  aurora,
  sparkles,
  vignette,
  scanlines,
}

class FxOpts {
  const FxOpts({this.hot = false, this.cx, this.cy, this.radius});

  /// thermal : variante « chaude » (rouge à la place du vert).
  final bool hot;

  /// iridescent : centre et rayon de la sphère (en pixels).
  final double? cx;
  final double? cy;
  final double? radius;
}

Color _a(Color c, double a) => c.withAlpha((a.clamp(0.0, 1.0) * 255).round());

Paint _p(Color c,
    {double blur = 0, bool stroke = false, double width = 1}) {
  final p = Paint()
    ..color = c
    ..isAntiAlias = true
    ..style = stroke ? PaintingStyle.stroke : PaintingStyle.fill
    ..strokeWidth = width;
  if (blur > 0) p.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
  return p;
}

double _rnd(math.Random r, double a, double b) => a + r.nextDouble() * (b - a);

List<FxPiece> buildFxPieces(
    FxKind kind, FxPalette p, Size s, int seed, FxOpts o) {
  switch (kind) {
    case FxKind.thermal:
      return _thermal(p, s, o);
    case FxKind.fluted:
      return _fluted(p, s);
    case FxKind.caustics:
      return _caustics(p, s, seed);
    case FxKind.halftone:
      return _halftone(p, s);
    case FxKind.mountains:
      return _mountains(p, s, seed);
    case FxKind.blueprint:
      return _blueprint(p, s);
    case FxKind.felt:
      return _felt(p, s, seed);
    case FxKind.dither:
      return _dither(p, s);
    case FxKind.grainy:
      return _grainy(p, s, seed);
    case FxKind.paper:
      return _paper(p, s, seed);
    case FxKind.topo:
      return _topo(p, s, seed);
    case FxKind.grass:
      return _grass(p, s, seed);
    case FxKind.noise:
      return _noise(p, s, seed);
    case FxKind.impress:
      return _impress(p, s, seed);
    case FxKind.dotmatrix:
      return _dotmatrix(p, s, seed);
    case FxKind.sky:
      return _sky(p, s, seed);
    case FxKind.pixel:
      return _pixel(p, s, seed);
    case FxKind.stipple:
      return _stipple(p, s, seed);
    case FxKind.lens:
      return _lens(p, s);
    case FxKind.ascii:
      return _ascii(p, s);
    case FxKind.iridescent:
      return _iridescent(p, s, o);
    case FxKind.aurora:
      return _aurora(p, s);
    case FxKind.sparkles:
      return _sparkles(p, s, seed);
    case FxKind.vignette:
      return _vignette(s);
    case FxKind.scanlines:
      return _scanlines(s);
    case FxKind.blurphoto:
      return const <FxPiece>[]; // dessiné avec une vraie image (voir FxZone)
  }
}

/// Fondu du bas de la zone vers la couleur de fond.
FxPiece fxFadePiece(FxPalette p, double from) => FxPiece((c, z) {
      final top = z.height * from;
      final r = Rect.fromLTWH(0, top, z.width, z.height - top + 1);
      c.drawRect(
        r,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_a(p.bg, 0), _a(p.bg, 1)],
          ).createShader(r),
      );
    });

// ───────────────────────── 1. thermal gradients ─────────────────────────
List<FxPiece> _thermal(FxPalette p, Size s, FxOpts o) {
  final w = s.width, h = s.height;
  final a = o.hot ? p.red : p.prim;
  final k = p.isDark ? 1.0 : 1.7;
  double kk(double v) => math.min(1.0, v * k);
  return [
    FxPiece((c, z) {
      final r = Offset.zero & z;
      c.drawRect(
        r,
        Paint()
          ..shader = LinearGradient(
            colors: [_a(a, kk(.15)), _a(p.amber, kk(.26)), _a(p.red, kk(.36))],
            stops: const [0, .65, 1],
          ).createShader(r),
      );
    }),
    FxPiece(
      (c, z) => c.drawOval(
          Rect.fromLTWH(w * .3, -h * .3, w * .95, h * .95),
          _p(_a(a, kk(.36)), blur: 30)),
      motion: const FxMotion(dx: 14, dy: 10, period: 18, scale: .04),
    ),
    FxPiece(
      (c, z) => c.drawOval(
          Rect.fromLTWH(w * .42, h * .02, w * .68, h * .62),
          _p(_a(p.amber, p.isDark ? .5 : .65), blur: 25)),
      motion: const FxMotion(dx: 12, dy: 8, period: 14, phase: .33, scale: .05),
    ),
    FxPiece(
      (c, z) => c.drawOval(
          Rect.fromLTWH(w * .6, h * .16, w * .38, h * .38),
          _p(_a(p.red, p.isDark ? .7 : .85), blur: 17)),
      motion: const FxMotion(dx: 10, dy: 8, period: 22, phase: .66, scale: .08),
    ),
    FxPiece(
      (c, z) {
        for (var i = 1; i <= 4; i++) {
          c.drawOval(
            Rect.fromCenter(
                center: Offset(w * .8, h * .36),
                width: i * 72.0,
                height: i * 52.0),
            _p(_a(p.ink, .35 / i), stroke: true),
          );
        }
      },
      motion: const FxMotion(scale: .05, period: 8, fadeMin: .6),
    ),
  ];
}

// ───────────────────────── 2. fluted glass ─────────────────────────
List<FxPiece> _fluted(FxPalette p, Size s) {
  final w = s.width, h = s.height;
  return [
    FxPiece(
      (c, z) => c.drawOval(Rect.fromLTWH(-40, -40, w * .7, h * .9),
          _p(_a(p.prim, p.isDark ? .45 : .5), blur: 20)),
      motion: const FxMotion(dx: 30, period: 18),
    ),
    FxPiece(
      (c, z) => c.drawOval(Rect.fromLTWH(w * .5, h * .1, w * .6, h * .8),
          _p(_a(p.amber, p.isDark ? .35 : .45), blur: 20)),
      motion: const FxMotion(dx: 30, period: 18, phase: .5),
    ),
    FxPiece(
      (c, z) => c.drawOval(Rect.fromLTWH(w * .2, h * .4, w * .5, h * .6),
          _p(_a(p.blue, .4), blur: 22)),
      motion: const FxMotion(dx: 20, dy: 6, period: 14, phase: .25),
    ),
    FxPiece((c, z) {
      const n = 18;
      final sw = z.width / n;
      for (var i = 0; i < n; i++) {
        final r = Rect.fromLTWH(i * sw, 0, sw, z.height);
        c.drawRect(
          r,
          Paint()
            ..shader = LinearGradient(
              colors: [
                _a(Colors.white, p.isDark ? .14 : .45),
                _a(Colors.white, .03),
                p.isDark ? _a(Colors.black, .2) : _a(p.prim, .1),
              ],
              stops: const [0, .6, 1],
            ).createShader(r),
        );
      }
    }),
  ];
}

// ───────────────────────── 3. water caustics ─────────────────────────
FxDraw _waves(FxPalette p, int seed, int count) => (c, z) {
      final r = math.Random(seed);
      for (var k = 0; k < count; k++) {
        final y = r.nextDouble() * z.height;
        final path = Path()..moveTo(-40, y);
        var x = -40.0;
        while (x < z.width + 40) {
          final dx = _rnd(r, 40, 80);
          path.cubicTo(
              x + dx * .3, y + (r.nextDouble() - .5) * 40,
              x + dx * .7, y + (r.nextDouble() - .5) * 40,
              x + dx, y + (r.nextDouble() - .5) * 16);
          x += dx;
        }
        c.drawPath(
          path,
          _p(_a(Colors.white, p.isDark ? .25 : .55),
              stroke: true, width: _rnd(r, .8, 2.4)),
        );
      }
    };

List<FxPiece> _caustics(FxPalette p, Size s, int seed) {
  return [
    FxPiece((c, z) {
      final r = Offset.zero & z;
      c.drawRect(
        r,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _a(p.blue, p.isDark ? .18 : .22),
              _a(p.mint, p.isDark ? .1 : .2),
            ],
          ).createShader(r),
      );
    }),
    FxPiece(_waves(p, seed, 8),
        motion: const FxMotion(dx: 16, period: 9, fadeMin: .8)),
    FxPiece(_waves(p, seed + 11, 8),
        motion: const FxMotion(dx: 16, period: 13, phase: .5, fadeMin: .8)),
  ];
}

// ───────────────────────── 4. halftone ─────────────────────────
List<FxPiece> _halftone(FxPalette p, Size s) {
  return [
    FxPiece(
      (c, z) {
        const g = 10.0;
        final paint = _p(_a(p.ink, p.isDark ? .55 : .45));
        var row = 0;
        for (var y = g / 2; y < z.height; y += g) {
          final off = (row % 2) * g / 2;
          for (var x = g / 2 + off; x < z.width; x += g) {
            final f = math.max(0.0, 1 - y / z.height) *
                (.55 + .45 * math.sin(x / z.width * math.pi));
            final r = (f * 4.2 * 2).round() / 2;
            if (r <= .5) continue;
            c.drawCircle(Offset(x, y), r, paint);
          }
          row++;
        }
      },
      motion: const FxMotion(fadeMin: .75, period: 4),
    ),
  ];
}

// ───────────────────────── 5. monochrome landscapes ─────────────────────────
List<FxPiece> _mountains(FxPalette p, Size s, int seed) {
  final pieces = <FxPiece>[];
  for (var l = 0; l < 5; l++) {
    pieces.add(FxPiece(
      (c, z) {
        final r = math.Random(seed + l * 31);
        final base = z.height * (.45 + l * .12);
        final path = Path()
          ..moveTo(0, z.height)
          ..lineTo(0, base);
        var x = 0.0;
        while (x < z.width) {
          x += _rnd(r, 18, 44);
          path.lineTo(math.min(x, z.width), base - (4 + r.nextDouble() * (60 - l * 8)));
        }
        path
          ..lineTo(z.width, z.height)
          ..close();
        c.drawPath(path, _p(_a(p.ink, .07 + l * .07)));
      },
      motion: FxMotion(dx: 2.0 + l * 1.5, period: 26.0 + l * 6, phase: l * .2),
    ));
  }
  return pieces;
}

// ───────────────────────── 6. blueprint grids ─────────────────────────
List<FxPiece> _blueprint(FxPalette p, Size s) {
  return [
    FxPiece((c, z) {
      final minor = _p(_a(p.ink, .09), stroke: true, width: .6);
      final major = _p(_a(p.ink, .22), stroke: true, width: .8);
      for (var x = 0.0; x <= z.width; x += 12) {
        c.drawLine(Offset(x, 0), Offset(x, z.height), x % 60 == 0 ? major : minor);
      }
      for (var y = 0.0; y <= z.height; y += 12) {
        c.drawLine(Offset(0, y), Offset(z.width, y), y % 60 == 0 ? major : minor);
      }
    }),
    // Balayage lumineux lent.
    FxPiece(
      (c, z) {
        final r = Rect.fromLTWH(z.width / 2 - 20, 0, 40, z.height);
        c.drawRect(
          r,
          Paint()
            ..shader = LinearGradient(colors: [
              _a(p.ink, 0),
              _a(p.ink, .12),
              _a(p.ink, 0),
            ]).createShader(r),
        );
      },
      motion: FxMotion(dx: s.width * .45, period: 9),
    ),
  ];
}

// ───────────────────────── 7. felt ─────────────────────────
List<Offset> _specks(math.Random r, Size z, int n) =>
    [for (var i = 0; i < n; i++) Offset(r.nextDouble() * z.width, r.nextDouble() * z.height)];

List<FxPiece> _felt(FxPalette p, Size s, int seed) {
  return [
    FxPiece((c, z) {
      c.drawRect(Offset.zero & z,
          _p(_a(p.isDark ? const Color(0xFF2B2F36) : const Color(0xFFE9E4DA), p.isDark ? .7 : .6)));
      final r = math.Random(seed);
      for (var i = 0; i < 260; i++) {
        final x = r.nextDouble() * z.width, y = r.nextDouble() * z.height;
        final ang = r.nextDouble() * 6.28, l = _rnd(r, 3, 12);
        final light = r.nextBool();
        c.drawLine(
          Offset(x, y),
          Offset(x + math.cos(ang) * l, y + math.sin(ang) * l),
          _p(
            _a(
              light
                  ? (p.isDark ? Colors.white : const Color(0xFF7A6F5C))
                  : (p.isDark ? Colors.black : Colors.white),
              .22,
            ),
            stroke: true,
          )..strokeCap = StrokeCap.round,
        );
      }
      final pts = _specks(r, z, 700);
      c.drawPoints(ui.PointMode.points, pts,
          _p(_a(p.isDark ? Colors.white : Colors.black, .08), stroke: true, width: 1));
    }),
  ];
}

// ───────────────────────── 8. dithered images ─────────────────────────
List<FxPiece> _dither(FxPalette p, Size s) {
  const bayer = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
  ];
  return [
    FxPiece(
      (c, z) {
        const cell = 4.0;
        final path = Path();
        for (var j = 0; j * cell < z.height; j++) {
          for (var i = 0; i * cell < z.width; i++) {
            final v = (1 - (j * cell) / z.height) * (.35 + .65 * (i * cell / z.width));
            if (v * 16 > bayer[j % 4][i % 4] + .5) {
              path.addRect(Rect.fromLTWH(i * cell, j * cell, cell, cell));
            }
          }
        }
        c.drawPath(path, _p(_a(p.ink, p.isDark ? .6 : .5)));
      },
      motion: const FxMotion(fadeMin: .8, period: 6),
    ),
  ];
}

// ───────────────────────── 9. grainy gradients ─────────────────────────
List<FxPiece> _grainy(FxPalette p, Size s, int seed) {
  return [
    FxPiece((c, z) {
      final r = Offset.zero & z;
      c.drawRect(
        r,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              _a(p.prim, .35),
              _a(p.mint, p.isDark ? .2 : .4),
              _a(p.amber, p.isDark ? .3 : .4),
            ],
            stops: const [0, .5, 1],
          ).createShader(r),
      );
    }),
    ..._grain(p, s, seed, 480),
  ];
}

/// Grain de pellicule : deux jeux de points qui clignotent en alternance.
List<FxPiece> _grain(FxPalette p, Size s, int seed, int n) {
  FxDraw draw(int sd) => (c, z) {
        final pts = _specks(math.Random(sd), z, n);
        c.drawPoints(ui.PointMode.points, pts,
            _p(_a(p.isDark ? Colors.white : Colors.black, .16), stroke: true, width: 1.2));
      };
  return [
    FxPiece(draw(seed + 1), motion: const FxMotion(fadeMin: 0, period: .5)),
    FxPiece(draw(seed + 2), motion: const FxMotion(fadeMin: 0, period: .5, phase: .5)),
  ];
}

// ───────────────────────── 10. paper ─────────────────────────
List<FxPiece> _paper(FxPalette p, Size s, int seed) {
  return [
    FxPiece((c, z) {
      c.drawRect(Offset.zero & z,
          _p(_a(p.isDark ? const Color(0xFF262A31) : const Color(0xFFF1ECE0), .75)));
      final r = math.Random(seed);
      for (var i = 0; i < 120; i++) {
        final x = r.nextDouble() * z.width, y = r.nextDouble() * z.height;
        final l = _rnd(r, 8, 34), a = (r.nextDouble() - .5) * .6;
        c.drawLine(
          Offset(x, y),
          Offset(x + math.cos(a) * l, y + math.sin(a) * l),
          _p(_a(p.isDark ? Colors.white : const Color(0xFF8A7F68), .14),
              stroke: true, width: .8),
        );
      }
      c.drawPoints(ui.PointMode.points, _specks(r, z, 500),
          _p(_a(p.isDark ? Colors.white : Colors.black, .06), stroke: true, width: 1));
    }),
  ];
}

// ───────────────────────── 11. topographic lines ─────────────────────────
List<FxPiece> _topo(FxPalette p, Size s, int seed) {
  return [
    FxPiece(
      (c, z) {
        final r = math.Random(seed);
        final cx = z.width * .72, cy = z.height * .38;
        final p1 = r.nextDouble() * 6, p2 = r.nextDouble() * 6;
        for (var i = 1; i <= 16; i++) {
          final path = Path();
          for (var k = 0; k <= 72; k++) {
            final t = k / 72 * math.pi * 2;
            final rad = i * 15 *
                (1 + .16 * math.sin(3 * t + p1) + .09 * math.sin(5 * t + p2));
            final x = cx + math.cos(t) * rad * 1.5, y = cy + math.sin(t) * rad;
            if (k == 0) {
              path.moveTo(x, y);
            } else {
              path.lineTo(x, y);
            }
          }
          path.close();
          final strong = i % 4 == 0;
          c.drawPath(path,
              _p(_a(p.ink, strong ? .5 : .26), stroke: true, width: strong ? 1.4 : .8));
        }
      },
      motion: const FxMotion(dx: 6, dy: 4, period: 40, scale: .015),
    ),
  ];
}

// ───────────────────────── 12. grass ─────────────────────────
List<FxPiece> _grass(FxPalette p, Size s, int seed) {
  final cols = p.isDark
      ? const [Color(0xFF59CF84), Color(0xFF3FA866), Color(0xFF2F7D4E)]
      : const [Color(0xFF15803D), Color(0xFF22A04F), Color(0xFF0F766E)];
  FxDraw half(int sd) => (c, z) {
        final r = math.Random(sd);
        for (var i = 0; i < 170; i++) {
          final x = r.nextDouble() * z.width;
          final h = _rnd(r, 14, 52);
          final lean = (r.nextDouble() - .5) * 18;
          final path = Path()
            ..moveTo(x, z.height)
            ..quadraticBezierTo(x + lean * .2, z.height - h * .6, x + lean, z.height - h);
          c.drawPath(
            path,
            _p(_a(cols[r.nextInt(3)], _rnd(r, .35, .75)),
                stroke: true, width: _rnd(r, 1, 2.4))
              ..strokeCap = StrokeCap.round,
          );
        }
      };
  return [
    FxPiece(half(seed), motion: const FxMotion(dx: 3, period: 4)),
    FxPiece(half(seed + 7), motion: const FxMotion(dx: 3, period: 4, phase: .5)),
  ];
}

// ───────────────────────── 13. noise texture ─────────────────────────
List<FxPiece> _noise(FxPalette p, Size s, int seed) =>
    _grain(p, s, seed, math.min(1400, (s.width * s.height / 260).round()));

// ───────────────────────── 14. impressionist paintings ─────────────────────────
List<FxPiece> _impress(FxPalette p, Size s, int seed) {
  return [
    FxPiece((c, z) {
      final r = math.Random(seed);
      final cols = [p.prim, p.mint, p.amber, p.blue, p.red];
      for (var i = 0; i < 260; i++) {
        final x = r.nextDouble() * z.width, y = r.nextDouble() * z.height * .95;
        final rx = _rnd(r, 7, 23), ry = _rnd(r, 2.5, 7);
        final a = (r.nextDouble() * 60 - 30) * math.pi / 180;
        c.save();
        c.translate(x, y);
        c.rotate(a);
        c.drawOval(Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
            _p(_a(cols[r.nextInt(5)], _rnd(r, .18, .48))));
        c.restore();
      }
    }),
  ];
}

// ───────────────────────── 15. dot matrix ─────────────────────────
List<FxPiece> _dotmatrix(FxPalette p, Size s, int seed) {
  final r = math.Random(seed);
  const g = 12.0;
  final off = <Offset>[], on = <Offset>[], acc = <Offset>[];
  for (var y = g / 2; y < s.height; y += g) {
    for (var x = g / 2; x < s.width; x += g) {
      final f = (1 - y / s.height) * (.4 + .6 * math.sin(x * .02 + y * .01).abs());
      if (r.nextDouble() < f * .9) {
        if (r.nextDouble() < .06) {
          acc.add(Offset(x, y));
        } else {
          on.add(Offset(x, y));
        }
      } else {
        off.add(Offset(x, y));
      }
    }
  }
  FxDraw dots(List<Offset> pts, Color col) => (c, z) {
        c.drawPoints(
          ui.PointMode.points,
          pts,
          _p(col, stroke: true, width: 4.4)..strokeCap = StrokeCap.round,
        );
      };
  return [
    FxPiece(dots(off, _a(p.ink, .12))),
    FxPiece(dots(on, _a(p.ink, .55)),
        motion: const FxMotion(fadeMin: .7, period: 4)),
    FxPiece(dots(acc, _a(p.amber, .9)),
        motion: const FxMotion(fadeMin: .3, period: 2.4)),
  ];
}

// ───────────────────────── 16. cloudy sky ─────────────────────────
List<FxPiece> _sky(FxPalette p, Size s, int seed) {
  final r = math.Random(seed);
  final pieces = <FxPiece>[
    FxPiece((c, z) {
      final rect = Offset.zero & z;
      c.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _a(p.isDark ? const Color(0xFF27476E) : const Color(0xFF9CD2F0),
                  p.isDark ? .55 : .7),
              _a(p.isDark ? const Color(0xFF15181D) : const Color(0xFFEAF6FB), 0),
            ],
          ).createShader(rect),
      );
    }),
  ];
  for (var i = 0; i < 9; i++) {
    final w = _rnd(r, 90, 210), h = _rnd(r, 34, 68);
    final x = r.nextDouble() * (s.width - 40) - 30;
    final y = 10 + r.nextDouble() * (s.height * .6);
    final dir = i.isEven ? 1.0 : -1.0;
    pieces.add(FxPiece(
      (c, z) => c.drawOval(Rect.fromLTWH(x, y, w, h),
          _p(_a(Colors.white, p.isDark ? .16 : .85), blur: 8)),
      motion: FxMotion(dx: 24 * dir, period: 40 + i * 4.0, phase: i * .11),
    ));
  }
  return pieces;
}

// ───────────────────────── 17. pixel mosaic ─────────────────────────
List<FxPiece> _pixel(FxPalette p, Size s, int seed) {
  final r = math.Random(seed);
  const cell = 24.0;
  final cols = [p.prim, p.mint, p.amber, p.blue];
  final groups = <List<(Rect, Color)>>[[], [], []];
  for (var y = 0.0; y < s.height; y += cell) {
    for (var x = 0.0; x < s.width; x += cell) {
      final f = 1 - y / s.height;
      if (r.nextDouble() > .25 + .6 * f) continue;
      final a = math.min(.6, (.08 + .3 * f * r.nextDouble()) * (p.isDark ? 1.3 : 1));
      groups[r.nextInt(3)].add((
        Rect.fromLTWH(x + 1, y + 1, cell - 2, cell - 2),
        _a(cols[r.nextInt(4)], a),
      ));
    }
  }
  return [
    for (var g = 0; g < 3; g++)
      FxPiece(
        (c, z) {
          for (final (rect, col) in groups[g]) {
            c.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(3)), _p(col));
          }
        },
        motion: FxMotion(fadeMin: .5, period: 3.0 + g, phase: g * .33),
      ),
  ];
}

// ───────────────────────── 19. stippled gradients ─────────────────────────
List<FxPiece> _stipple(FxPalette p, Size s, int seed) {
  final r = math.Random(seed);
  final small = <Offset>[], mid = <Offset>[], big = <Offset>[];
  for (var i = 0; i < 2600; i++) {
    final x = r.nextDouble() * s.width, y = r.nextDouble() * s.height;
    final pr = math.pow(1 - y / s.height, 1.5) * (.5 + .5 * x / s.width);
    if (r.nextDouble() > pr) continue;
    final k = r.nextDouble();
    (k < .6 ? small : (k < .88 ? mid : big)).add(Offset(x, y));
  }
  FxDraw dots(List<Offset> pts, double d) => (c, z) {
        c.drawPoints(ui.PointMode.points, pts,
            _p(_a(p.ink, .6), stroke: true, width: d)..strokeCap = StrokeCap.round);
      };
  return [
    FxPiece(dots(small, 1.6), motion: const FxMotion(fadeMin: .8, period: 7)),
    FxPiece(dots(mid, 2.4), motion: const FxMotion(fadeMin: .8, period: 7, phase: .4)),
    FxPiece(dots(big, 3.4), motion: const FxMotion(fadeMin: .8, period: 7, phase: .8)),
  ];
}

// ───────────────────────── 20. lens distortion ─────────────────────────
List<FxPiece> _lens(FxPalette p, Size s) {
  final w = s.width, h = s.height;
  final cx = w / 2, cy = h * .46;
  return [
    FxPiece((c, z) {
      final line = _p(_a(Colors.white, .14), stroke: true);
      for (var i = -4; i <= 4; i++) {
        final x = cx + i * 44;
        c.drawPath(
            Path()
              ..moveTo(x, 40)
              ..quadraticBezierTo(x + i * 10, cy, x, h - 120),
            line);
      }
      for (var j = -4; j <= 4; j++) {
        final y = cy + j * 48;
        c.drawPath(
            Path()
              ..moveTo(20, y)
              ..quadraticBezierTo(cx, y + j * 12, w - 20, y),
            line);
      }
    }),
    FxPiece(
      (c, z) => c.drawCircle(Offset(cx - 2.5, cy), 128,
          _p(_a(const Color(0xFFFF4D6D), .5), stroke: true, width: 2)),
      motion: const FxMotion(dx: 1.2, period: 3),
    ),
    FxPiece(
      (c, z) => c.drawCircle(Offset(cx + 2.5, cy), 128,
          _p(_a(const Color(0xFF22D3EE), .5), stroke: true, width: 2)),
      motion: const FxMotion(dx: 1.2, period: 3, phase: .5),
    ),
    FxPiece((c, z) =>
        c.drawCircle(Offset(cx, cy), 128, _p(_a(Colors.white, .4), stroke: true))),
    ..._vignette(s, strength: .55),
  ];
}

// ───────────────────────── 21. ASCII art ─────────────────────────
List<FxPiece> _ascii(FxPalette p, Size s) {
  const ramp = ' .:-=+*#%@';
  final cols = (s.width / 6).floor(), rows = (s.height / 11).floor();
  String field(double shift) {
    final b = StringBuffer();
    for (var j = 0; j < rows; j++) {
      for (var i = 0; i < cols; i++) {
        final x = i / cols, y = j / rows;
        final d = math.sqrt(math.pow(x - .5, 2) + math.pow((y - .5) * 1.4, 2));
        final f = math.max(0.0, 1 - d * 2.1) *
                (.65 + .35 * math.sin(i * .55 + shift) * math.cos(j * .7 + shift)) +
            .08 * math.sin(i * .3 + j * .5 + shift);
        b.write(ramp[math.min(9, math.max(0, (f * 10).floor()))]);
      }
      b.write('\n');
    }
    return b.toString();
  }

  FxDraw text(String t) => (c, z) {
        final tp = TextPainter(
          text: TextSpan(
            text: t,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 10,
              height: 1.1,
              letterSpacing: 0,
              color: _a(p.ink, p.isDark ? .5 : .4),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(c, Offset.zero);
      };
  return [
    FxPiece(text(field(0)), motion: const FxMotion(fadeMin: 0, period: 6)),
    FxPiece(text(field(1.7)), motion: const FxMotion(fadeMin: 0, period: 6, phase: .5)),
  ];
}

// ───────────────────────── 22. iridescent 3D ─────────────────────────
List<FxPiece> _iridescent(FxPalette p, Size s, FxOpts o) {
  final cx = o.cx ?? s.width / 2, cy = o.cy ?? s.height * .5;
  final rad = o.radius ?? math.min(s.width, s.height) * .3;
  const cols = [
    Color(0xFFF9A8D4),
    Color(0xFF67E8F9),
    Color(0xFFBEF264),
    Color(0xFFC4B5FD),
    Color(0xFFF9A8D4),
  ];
  Shader sweep(double r, double alpha) => SweepGradient(
        colors: [for (final c in cols) _a(c, alpha)],
      ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r));
  final pivot = Offset(cx, cy);
  return [
    FxPiece(
      (c, z) => c.drawCircle(
        Offset(cx, cy),
        rad * 1.5,
        Paint()
          ..shader = sweep(rad * 1.5, p.isDark ? .45 : .55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 19),
      ),
      motion: FxMotion(spin: 20, pivot: pivot),
    ),
    FxPiece((c, z) => c.drawCircle(Offset(cx, cy + 16), rad,
        _p(_a(const Color(0xFF6D4DB0), .35), blur: 14))),
    FxPiece(
      (c, z) => c.drawCircle(Offset(cx, cy), rad, Paint()..shader = sweep(rad, .95)),
      motion: FxMotion(spin: 20, pivot: pivot),
    ),
    FxPiece((c, z) {
      // Relief : bord assombri puis reflet blanc.
      c.drawCircle(
        Offset(cx, cy),
        rad,
        Paint()
          ..shader = RadialGradient(
            colors: [_a(const Color(0xFF1B1B4B), 0), _a(const Color(0xFF1B1B4B), .25)],
            stops: const [.6, 1],
          ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: rad)),
      );
      c.drawOval(
        Rect.fromLTWH(cx - rad * .62, cy - rad * .8, rad * .7, rad * .4),
        _p(_a(Colors.white, .7), blur: 4),
      );
    }, motion: const FxMotion(dx: 3, dy: 2, period: 7)),
  ];
}

// ───────────────────────── extras ─────────────────────────
List<FxPiece> _aurora(FxPalette p, Size s) {
  final w = s.width, h = s.height;
  final a = p.isDark ? .38 : .34;
  FxPiece blob(Rect r, Color col, double alpha, FxMotion m) =>
      FxPiece((c, z) => c.drawOval(r, _p(_a(col, alpha), blur: 27)), motion: m);
  return [
    blob(Rect.fromLTWH(-w * .2, h * .25, w * .7, h * .9), p.prim, a,
        const FxMotion(dx: 24, dy: 8, period: 16)),
    blob(Rect.fromLTWH(w * .25, h * .35, w * .65, h * .8), p.blue, a,
        const FxMotion(dx: -24, dy: 8, period: 20, phase: .3)),
    blob(Rect.fromLTWH(w * .6, h * .3, w * .6, h * .9), p.amber, a * .9,
        const FxMotion(dx: 20, dy: -8, period: 24, phase: .6)),
    blob(Rect.fromLTWH(w * .1, h * .7, w * .5, h * .5), const Color(0xFFC4B5FD), a * .8,
        const FxMotion(dx: -16, dy: 10, period: 18, phase: .8)),
    FxPiece((c, z) {
      final r = Rect.fromLTWH(0, 0, z.width, z.height * .5);
      c.drawRect(
        r,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_a(p.bg, 1), _a(p.bg, 0)],
          ).createShader(r),
      );
    }),
  ];
}

List<FxPiece> _sparkles(FxPalette p, Size s, int seed) {
  final r = math.Random(seed);
  final cols = [p.amber, p.mint, const Color(0xFFF9A8D4), const Color(0xFFC4B5FD), Colors.white];
  final groups = <List<(Offset, double, Color, double)>>[[], [], []];
  for (var i = 0; i < 30; i++) {
    groups[i % 3].add((
      Offset(r.nextDouble() * s.width, r.nextDouble() * s.height * .9),
      _rnd(r, 2.5, 9.5),
      cols[r.nextInt(5)],
      _rnd(r, .55, .95),
    ));
  }
  Path star(Offset c, double rad) => Path()
    ..moveTo(c.dx, c.dy - rad)
    ..quadraticBezierTo(c.dx, c.dy, c.dx + rad, c.dy)
    ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + rad)
    ..quadraticBezierTo(c.dx, c.dy, c.dx - rad, c.dy)
    ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - rad)
    ..close();
  return [
    for (var g = 0; g < 3; g++)
      FxPiece(
        (c, z) {
          for (final (pos, rad, col, a) in groups[g]) {
            c.drawPath(star(pos, rad), _p(_a(col, a)));
          }
        },
        motion: FxMotion(fadeMin: .2, period: 1.8 + g * .7, phase: g * .33),
      ),
  ];
}

List<FxPiece> _vignette(Size s, {double strength = .42}) {
  final k = strength;
  void edge(Canvas c, Rect r, Alignment b, Alignment e) {
    c.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: b,
          end: e,
          colors: [_a(Colors.black, k), _a(Colors.black, 0)],
        ).createShader(r),
    );
  }

  return [
    FxPiece((c, z) {
      edge(c, Rect.fromLTWH(0, 0, z.width * .3, z.height), Alignment.centerLeft, Alignment.centerRight);
      edge(c, Rect.fromLTWH(z.width * .7, 0, z.width * .3, z.height), Alignment.centerRight, Alignment.centerLeft);
      edge(c, Rect.fromLTWH(0, 0, z.width, z.height * .18), Alignment.topCenter, Alignment.bottomCenter);
      edge(c, Rect.fromLTWH(0, z.height * .82, z.width, z.height * .18), Alignment.bottomCenter, Alignment.topCenter);
    }),
  ];
}

List<FxPiece> _scanlines(Size s) {
  return [
    FxPiece(
      (c, z) {
        final line = _p(_a(Colors.white, .05), stroke: true);
        for (var y = 0.0; y < z.height; y += 3) {
          c.drawLine(Offset(0, y), Offset(z.width, y), line);
        }
      },
      motion: const FxMotion(dy: 1.5, period: 1.2),
    ),
  ];
}
