import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../models/tree_species.dart';

/// Draws a charming vector tree that smoothly grows from seed (0.0) to full tree (1.0),
/// or renders as a withered dry tree when [isWithered] is true.
class GrowingTreeWidget extends StatelessWidget {
  final TreeSpecies species;
  final double progress; // 0.0 -> 1.0
  final bool isWithered;
  final bool isBreak;
  final double size;

  const GrowingTreeWidget({
    super.key,
    required this.species,
    required this.progress,
    this.isWithered = false,
    this.isBreak = false,
    this.size = 150,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _TreePainter(
          species: species,
          progress: progress.clamp(0.0, 1.0),
          isWithered: isWithered,
          isBreak: isBreak,
        ),
      ),
    );
  }
}

class _TreePainter extends CustomPainter {
  final TreeSpecies species;
  final double progress;
  final bool isWithered;
  final bool isBreak;

  _TreePainter({
    required this.species,
    required this.progress,
    required this.isWithered,
    required this.isBreak,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final groundY = h * 0.84;

    // Ground island mound
    final groundPaint = Paint()
      ..color = isWithered
          ? const Color(0xFF57534E).withValues(alpha: 0.45)
          : (isBreak
              ? AppConstants.accentTeal.withValues(alpha: 0.25)
              : const Color(0xFF10B981).withValues(alpha: 0.22));
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, groundY + h * 0.03),
        width: w * 0.68,
        height: h * 0.14,
      ),
      groundPaint,
    );

    final grassPaint = Paint()
      ..color = isWithered
          ? const Color(0xFF78716C).withValues(alpha: 0.55)
          : (isBreak
              ? AppConstants.accentTeal.withValues(alpha: 0.45)
              : species.primaryColor.withValues(alpha: 0.4));
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, groundY),
        width: w * 0.5,
        height: h * 0.08,
      ),
      grassPaint,
    );

    if (isBreak) {
      _drawBreakCup(canvas, cx, groundY, w, h);
      return;
    }

    if (isWithered) {
      _drawWitheredTree(canvas, cx, groundY, w, h);
      return;
    }

    // Stage 0: Seed / sprouting mound
    if (progress < 0.18) {
      final t = (progress / 0.18).clamp(0.0, 1.0);
      _drawSeedSprout(canvas, cx, groundY, w, h, t);
      return;
    }

    // Normalized growth from sprout (0.18) to full canopy (1.0)
    final g = ((progress - 0.18) / 0.82).clamp(0.0, 1.0);
    final curvedG = Curves.easeOutCubic.transform(g);

    switch (species.style) {
      case 'pine':
        _drawPine(canvas, cx, groundY, w, h, curvedG);
        break;
      case 'cypress':
        _drawCypress(canvas, cx, groundY, w, h, curvedG);
        break;
      case 'palm':
        _drawPalm(canvas, cx, groundY, w, h, curvedG);
        break;
      case 'cactus':
        _drawCactus(canvas, cx, groundY, w, h, curvedG);
        break;
      case 'bamboo':
        _drawBamboo(canvas, cx, groundY, w, h, curvedG);
        break;
      case 'blossom':
        _drawCanopyTree(canvas, cx, groundY, w, h, curvedG, withBlossoms: true);
        break;
      case 'wisteria':
        _drawWisteria(canvas, cx, groundY, w, h, curvedG);
        break;
      case 'canopy':
      default:
        _drawCanopyTree(canvas, cx, groundY, w, h, curvedG, withBlossoms: false);
        break;
    }
  }

  void _drawSeedSprout(Canvas canvas, double cx, double groundY, double w, double h, double t) {
    final seedPaint = Paint()..color = species.trunkColor;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, groundY - h * 0.02), width: w * 0.1, height: h * 0.06),
      seedPaint,
    );

    final stemH = h * (0.08 + 0.12 * t);
    final stemPaint = Paint()
      ..color = species.primaryColor
      ..strokeWidth = w * 0.03
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(cx, groundY - h * 0.02)
      ..quadraticBezierTo(cx - w * 0.02, groundY - stemH * 0.5, cx, groundY - stemH);
    canvas.drawPath(path, stemPaint);

    // Two tiny cotyledon leaves
    final leafSize = w * (0.06 + 0.07 * t);
    final leafPaint = Paint()..color = species.secondaryColor;
    canvas.save();
    canvas.translate(cx, groundY - stemH);
    canvas.rotate(-0.65);
    canvas.drawOval(Rect.fromLTWH(-leafSize, -leafSize * 0.5, leafSize, leafSize * 0.55), leafPaint);
    canvas.restore();

    canvas.save();
    canvas.translate(cx, groundY - stemH);
    canvas.rotate(0.65);
    canvas.drawOval(Rect.fromLTWH(0, -leafSize * 0.5, leafSize, leafSize * 0.55), leafPaint);
    canvas.restore();
  }

  void _drawPine(Canvas canvas, double cx, double groundY, double w, double h, double g) {
    final trunkH = h * (0.14 + 0.18 * g);
    final trunkW = w * (0.055 + 0.03 * g);
    final trunkPaint = Paint()..color = species.trunkColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - trunkW / 2, groundY - trunkH, trunkW, trunkH),
        Radius.circular(trunkW * 0.35),
      ),
      trunkPaint,
    );

    final layers = 3;
    final colors = [species.primaryColor, species.secondaryColor, species.accentColor];
    final baseBottom = groundY - trunkH * 0.65;
    final totalTreeH = h * (0.28 + 0.34 * g);

    for (int i = 0; i < layers; i++) {
      final layerProgress = ((g * 1.35) - (i * 0.18)).clamp(0.0, 1.0);
      if (layerProgress <= 0.02) continue;

      final tierY = baseBottom - (totalTreeH * 0.28 * i);
      final tierH = totalTreeH * (0.48 - i * 0.06) * layerProgress;
      final tierW = w * (0.44 - i * 0.09) * (0.45 + 0.55 * layerProgress);

      final path = Path()
        ..moveTo(cx, tierY - tierH)
        ..lineTo(cx - tierW / 2, tierY)
        ..quadraticBezierTo(cx, tierY + tierH * 0.1, cx + tierW / 2, tierY)
        ..close();

      canvas.drawPath(path, Paint()..color = colors[i == 2 ? 1 : 0]);

      // Subtle highlight edge on right half
      final highlightPath = Path()
        ..moveTo(cx, tierY - tierH)
        ..lineTo(cx, tierY + tierH * 0.05)
        ..lineTo(cx + tierW * 0.45, tierY - tierH * 0.03)
        ..close();
      canvas.drawPath(
        highlightPath,
        Paint()..color = colors[i == 2 ? 2 : 1].withValues(alpha: 0.45),
      );
    }
  }

  void _drawCanopyTree(
    Canvas canvas,
    double cx,
    double groundY,
    double w,
    double h,
    double g, {
    required bool withBlossoms,
  }) {
    final trunkH = h * (0.22 + 0.22 * g);
    final trunkW = w * (0.06 + 0.045 * g);
    final trunkPaint = Paint()..color = species.trunkColor;

    // Slight tapered trunk
    final trunkPath = Path()
      ..moveTo(cx - trunkW * 0.62, groundY)
      ..lineTo(cx - trunkW * 0.38, groundY - trunkH)
      ..lineTo(cx + trunkW * 0.38, groundY - trunkH)
      ..lineTo(cx + trunkW * 0.62, groundY)
      ..close();
    canvas.drawPath(trunkPath, trunkPaint);

    // Branches for fuller look
    if (g > 0.35) {
      final branchPaint = Paint()
        ..color = species.trunkColor
        ..strokeWidth = trunkW * 0.45
        ..strokeCap = StrokeCap.round;
      final bScale = ((g - 0.35) / 0.65).clamp(0.0, 1.0);
      canvas.drawLine(
        Offset(cx, groundY - trunkH * 0.72),
        Offset(cx - w * 0.14 * bScale, groundY - trunkH * 1.05),
        branchPaint,
      );
      canvas.drawLine(
        Offset(cx, groundY - trunkH * 0.68),
        Offset(cx + w * 0.14 * bScale, groundY - trunkH * 1.02),
        branchPaint,
      );
    }

    final canopyCenterY = groundY - trunkH - h * 0.07 * g;
    final baseR = w * (0.1 + 0.13 * g);

    final mainPaint = Paint()..color = species.primaryColor;
    final lightPaint = Paint()..color = species.secondaryColor;
    final accentPaint = Paint()..color = species.accentColor;

    canvas.drawCircle(Offset(cx - baseR * 0.72, canopyCenterY + baseR * 0.18), baseR * 0.78, mainPaint);
    canvas.drawCircle(Offset(cx + baseR * 0.72, canopyCenterY + baseR * 0.18), baseR * 0.78, mainPaint);
    canvas.drawCircle(Offset(cx, canopyCenterY - baseR * 0.28), baseR * 0.92, mainPaint);

    canvas.drawCircle(Offset(cx - baseR * 0.32, canopyCenterY - baseR * 0.22), baseR * 0.65, lightPaint);
    canvas.drawCircle(Offset(cx + baseR * 0.42, canopyCenterY - baseR * 0.05), baseR * 0.52, lightPaint);

    if (g > 0.55) {
      final sparkleAlpha = ((g - 0.55) / 0.45).clamp(0.0, 1.0);
      final dotPaint = Paint()..color = accentPaint.color.withValues(alpha: withBlossoms ? 0.9 * sparkleAlpha : 0.65 * sparkleAlpha);
      final offsets = [
        Offset(cx - baseR * 0.6, canopyCenterY - baseR * 0.05),
        Offset(cx + baseR * 0.55, canopyCenterY - baseR * 0.2),
        Offset(cx - baseR * 0.1, canopyCenterY - baseR * 0.7),
        Offset(cx + baseR * 0.15, canopyCenterY + baseR * 0.15),
        Offset(cx - baseR * 0.35, canopyCenterY + baseR * 0.35),
      ];
      for (final o in offsets) {
        canvas.drawCircle(o, w * 0.022, dotPaint);
      }

      // Falling sakura petals at high growth
      if (withBlossoms && g > 0.75) {
        final petalPaint = Paint()..color = species.secondaryColor.withValues(alpha: 0.75);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx - w * 0.28, groundY - h * 0.22), width: w * 0.04, height: w * 0.02),
          petalPaint,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx + w * 0.25, groundY - h * 0.12), width: w * 0.036, height: w * 0.018),
          petalPaint,
        );
      }
    }
  }

  void _drawBamboo(Canvas canvas, double cx, double groundY, double w, double h, double g) {
    final stalkConfigs = [
      (dx: -w * 0.12, heightFactor: 0.48, tilt: -0.06),
      (dx: 0.0, heightFactor: 0.64, tilt: 0.02),
      (dx: w * 0.11, heightFactor: 0.42, tilt: 0.08),
    ];

    for (final cfg in stalkConfigs) {
      final stalkH = h * cfg.heightFactor * (0.3 + 0.7 * g);
      final stalkW = w * 0.042;
      canvas.save();
      canvas.translate(cx + cfg.dx, groundY);
      canvas.rotate(cfg.tilt);

      final segments = 4;
      final segH = stalkH / segments;
      for (int i = 0; i < segments; i++) {
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(-stalkW / 2, -(i + 1) * segH + 1, stalkW, segH - 2.5),
          Radius.circular(stalkW * 0.3),
        );
        canvas.drawRRect(
          rect,
          Paint()..color = i.isEven ? species.primaryColor : species.secondaryColor,
        );
      }

      // Leaves on top nodes
      if (g > 0.35) {
        final leafPaint = Paint()..color = species.accentColor.withValues(alpha: 0.9);
        final topY = -stalkH;
        for (final dir in [-1.0, 1.0]) {
          canvas.save();
          canvas.translate(0, topY + segH * 0.5);
          canvas.rotate(dir * 0.75);
          canvas.drawOval(
            Rect.fromLTWH(dir > 0 ? 0 : -w * 0.12, -w * 0.025, w * 0.12 * g, w * 0.045 * g),
            leafPaint,
          );
          canvas.restore();
        }
      }

      canvas.restore();
    }
  }

  void _drawWisteria(Canvas canvas, double cx, double groundY, double w, double h, double g) {
    final trunkH = h * (0.24 + 0.22 * g);
    final trunkW = w * (0.055 + 0.035 * g);
    final trunkPaint = Paint()..color = species.trunkColor;

    final trunkPath = Path()
      ..moveTo(cx - trunkW * 0.6, groundY)
      ..quadraticBezierTo(cx - trunkW * 0.2, groundY - trunkH * 0.55, cx, groundY - trunkH)
      ..quadraticBezierTo(cx + trunkW * 0.2, groundY - trunkH * 0.55, cx + trunkW * 0.6, groundY)
      ..close();
    canvas.drawPath(trunkPath, trunkPaint);

    final canopyY = groundY - trunkH;
    final span = w * (0.14 + 0.18 * g);

    // Top crown
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, canopyY - h * 0.04 * g), width: span * 2.1, height: h * 0.22 * g),
      Paint()..color = species.primaryColor,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, canopyY - h * 0.08 * g), width: span * 1.6, height: h * 0.14 * g),
      Paint()..color = species.secondaryColor.withValues(alpha: 0.7),
    );

    // Cascading lavender vines
    if (g > 0.3) {
      final vineScale = ((g - 0.3) / 0.7).clamp(0.0, 1.0);
      final vines = [-0.75, -0.45, -0.18, 0.12, 0.42, 0.72];
      for (int i = 0; i < vines.length; i++) {
        final vx = cx + span * vines[i];
        final vineLen = h * (0.16 + (i.isEven ? 0.1 : 0.04)) * vineScale;
        final drops = 4;
        for (int d = 0; d < drops; d++) {
          final dy = canopyY + (vineLen / drops) * d;
          final r = w * (0.032 - d * 0.005);
          canvas.drawCircle(
            Offset(vx, dy),
            math.max(r, 2.0),
            Paint()..color = d.isEven ? species.secondaryColor : species.accentColor,
          );
        }
      }
    }
  }

  void _drawCypress(Canvas canvas, double cx, double groundY, double w, double h, double g) {
    final trunkH = h * (0.1 + 0.1 * g);
    final trunkW = w * 0.055;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - trunkW / 2, groundY - trunkH, trunkW, trunkH),
        Radius.circular(trunkW * 0.3),
      ),
      Paint()..color = species.trunkColor,
    );

    final bodyH = h * (0.34 + 0.32 * g);
    final bodyW = w * (0.16 + 0.09 * g);
    final baseY = groundY - trunkH * 0.7;

    final bodyRect = Rect.fromCenter(
      center: Offset(cx, baseY - bodyH * 0.5),
      width: bodyW,
      height: bodyH,
    );
    canvas.drawOval(bodyRect, Paint()..color = species.primaryColor);

    final highlight = Rect.fromCenter(
      center: Offset(cx + bodyW * 0.12, baseY - bodyH * 0.54),
      width: bodyW * 0.52,
      height: bodyH * 0.78,
    );
    canvas.drawOval(highlight, Paint()..color = species.secondaryColor.withValues(alpha: 0.75));
  }

  void _drawPalm(Canvas canvas, double cx, double groundY, double w, double h, double g) {
    final trunkH = h * (0.28 + 0.28 * g);
    final trunkPath = Path()
      ..moveTo(cx - w * 0.04, groundY)
      ..quadraticBezierTo(cx - w * 0.08, groundY - trunkH * 0.5, cx + w * 0.02, groundY - trunkH)
      ..lineTo(cx + w * 0.06, groundY - trunkH)
      ..quadraticBezierTo(cx - w * 0.02, groundY - trunkH * 0.5, cx + w * 0.04, groundY)
      ..close();
    canvas.drawPath(trunkPath, Paint()..color = species.trunkColor);

    final crownX = cx + w * 0.04;
    final crownY = groundY - trunkH;
    final frondLen = w * (0.18 + 0.16 * g);
    final angles = [-2.5, -2.0, -1.2, -0.5, 0.2, 0.7];
    for (int i = 0; i < angles.length; i++) {
      canvas.save();
      canvas.translate(crownX, crownY);
      canvas.rotate(angles[i]);
      canvas.drawOval(
        Rect.fromLTWH(0, -w * 0.032, frondLen, w * 0.064),
        Paint()..color = i.isEven ? species.primaryColor : species.secondaryColor,
      );
      canvas.restore();
    }

    if (g > 0.55) {
      final nutPaint = Paint()..color = species.accentColor.withValues(alpha: 0.9);
      canvas.drawCircle(Offset(crownX - w * 0.025, crownY + w * 0.025), w * 0.028, nutPaint);
      canvas.drawCircle(Offset(crownX + w * 0.025, crownY + w * 0.03), w * 0.025, nutPaint);
    }
  }

  void _drawCactus(Canvas canvas, double cx, double groundY, double w, double h, double g) {
    final stemH = h * (0.28 + 0.34 * g);
    final stemW = w * (0.11 + 0.04 * g);
    final mainPaint = Paint()..color = species.primaryColor;
    final hiPaint = Paint()..color = species.secondaryColor.withValues(alpha: 0.55);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - stemW / 2, groundY - stemH, stemW, stemH),
        Radius.circular(stemW / 2),
      ),
      mainPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx + stemW * 0.05, groundY - stemH + 4, stemW * 0.28, stemH - 8),
        Radius.circular(stemW * 0.2),
      ),
      hiPaint,
    );

    if (g > 0.35) {
      final armPaint = Paint()
        ..color = species.primaryColor
        ..strokeWidth = stemW * 0.65
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      final armScale = ((g - 0.35) / 0.65).clamp(0.0, 1.0);
      final leftArm = Path()
        ..moveTo(cx - stemW * 0.3, groundY - stemH * 0.45)
        ..quadraticBezierTo(
          cx - w * 0.19 * armScale,
          groundY - stemH * 0.45,
          cx - w * 0.19 * armScale,
          groundY - stemH * 0.72,
        );
      canvas.drawPath(leftArm, armPaint);

      final rightArm = Path()
        ..moveTo(cx + stemW * 0.3, groundY - stemH * 0.35)
        ..quadraticBezierTo(
          cx + w * 0.18 * armScale,
          groundY - stemH * 0.35,
          cx + w * 0.18 * armScale,
          groundY - stemH * 0.6,
        );
      canvas.drawPath(rightArm, armPaint);
    }

    if (g > 0.65) {
      canvas.drawCircle(
        Offset(cx, groundY - stemH - w * 0.015),
        w * 0.045,
        Paint()..color = species.accentColor,
      );
    }
  }

  void _drawWitheredTree(Canvas canvas, double cx, double groundY, double w, double h) {
    final branchPaint = Paint()
      ..color = AppConstants.witheredBrown
      ..strokeWidth = w * 0.055
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final trunkPath = Path()
      ..moveTo(cx, groundY)
      ..quadraticBezierTo(cx - w * 0.03, groundY - h * 0.22, cx + w * 0.02, groundY - h * 0.42);
    canvas.drawPath(trunkPath, branchPaint);

    final subPaint = Paint()
      ..color = AppConstants.witheredBrown.withValues(alpha: 0.9)
      ..strokeWidth = w * 0.032
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(cx - w * 0.01, groundY - h * 0.26),
      Offset(cx - w * 0.18, groundY - h * 0.4),
      subPaint,
    );
    canvas.drawLine(
      Offset(cx - w * 0.11, groundY - h * 0.34),
      Offset(cx - w * 0.14, groundY - h * 0.46),
      subPaint..strokeWidth = w * 0.02,
    );
    canvas.drawLine(
      Offset(cx + w * 0.01, groundY - h * 0.31),
      Offset(cx + w * 0.19, groundY - h * 0.42),
      subPaint..strokeWidth = w * 0.028,
    );
    canvas.drawLine(
      Offset(cx + w * 0.11, groundY - h * 0.37),
      Offset(cx + w * 0.16, groundY - h * 0.49),
      subPaint..strokeWidth = w * 0.018,
    );

    // Fallen dry leaves
    final leafPaint = Paint()..color = const Color(0xFF92400E).withValues(alpha: 0.55);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx - w * 0.14, groundY + h * 0.01), width: w * 0.06, height: w * 0.028),
      leafPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx + w * 0.16, groundY), width: w * 0.05, height: w * 0.024),
      leafPaint,
    );
  }

  void _drawBreakCup(Canvas canvas, double cx, double groundY, double w, double h) {
    final cupW = w * 0.28;
    final cupH = h * 0.22;
    final cupTop = groundY - cupH - h * 0.02;

    // Warm cup body
    final cupPaint = Paint()..color = AppConstants.accentTeal.withValues(alpha: 0.85);
    final cupPath = Path()
      ..moveTo(cx - cupW / 2, cupTop)
      ..lineTo(cx + cupW / 2, cupTop)
      ..lineTo(cx + cupW * 0.38, cupTop + cupH)
      ..quadraticBezierTo(cx, cupTop + cupH + h * 0.03, cx - cupW * 0.38, cupTop + cupH)
      ..close();
    canvas.drawPath(cupPath, cupPaint);

    // Handle
    final handlePaint = Paint()
      ..color = AppConstants.accentTeal.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.035;
    canvas.drawArc(
      Rect.fromLTWH(cx + cupW * 0.3, cupTop + cupH * 0.22, w * 0.1, cupH * 0.52),
      -math.pi / 2,
      math.pi,
      false,
      handlePaint,
    );

    // Steam curls
    final steamPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.022
      ..strokeCap = StrokeCap.round;

    for (final dx in [-w * 0.06, 0.0, w * 0.06]) {
      final steam = Path()
        ..moveTo(cx + dx, cupTop - h * 0.04)
        ..quadraticBezierTo(cx + dx - w * 0.03, cupTop - h * 0.12, cx + dx + w * 0.02, cupTop - h * 0.19);
      canvas.drawPath(steam, steamPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TreePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.species.id != species.id ||
        oldDelegate.isWithered != isWithered ||
        oldDelegate.isBreak != isBreak;
  }
}
