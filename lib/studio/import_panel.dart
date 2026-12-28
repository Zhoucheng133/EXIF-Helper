import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../i18n/strings.dart';
import 'design.dart';

class ImportPanel extends StatelessWidget {
  const ImportPanel({
    super.key,
    required this.desktop,
    required this.onOpen,
    this.error,
  });
  final bool desktop;
  final VoidCallback? onOpen;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);
    return ColoredBox(
      color: context.canvas,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            radius: .85,
            colors: [context.tint, context.canvas],
          ),
        ),
        child: LayoutBuilder(
          builder: (context, size) {
            final small = size.maxWidth < 600;
            final short = size.maxHeight < 460;
            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: math.max(16, math.max(safe.left, safe.right)),
                  vertical: math.max(16, safe.bottom),
                ),
                child: Container(
                  width: 580,
                  padding: EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: short
                        ? 18
                        : small
                        ? 34
                        : 50,
                  ),
                  decoration: BoxDecoration(
                    color: context.colors.surface.withValues(alpha: .9),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: context.border),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xff333071).withValues(alpha: .07),
                        blurRadius: 40,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ExcludeSemantics(
                        child: GestureDetector(
                          onTap: onOpen,
                          child: MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: SizedBox(
                              height: short
                                  ? 86
                                  : small
                                  ? 138
                                  : 166,
                              child: const FittedBox(
                                child: CustomPaint(
                                  size: Size(256, 166),
                                  painter: _PhotoStack(),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: short ? 8 : 24),
                      Text(
                        context.tr(desktop ? 'drop' : 'choosePhoto'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: small || short ? 20 : 25,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'JPEG  ·  PNG',
                        style: TextStyle(
                          color: context.subtle,
                          fontSize: 13,
                          letterSpacing: 1.2,
                        ),
                      ),
                      SizedBox(height: short ? 14 : 26),
                      FilledButton.icon(
                        onPressed: onOpen,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(178, 48),
                          textStyle: const TextStyle(
                            fontFamily: 'PuHui',
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        icon: const Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 20,
                        ),
                        label: Text(context.tr('open')),
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: context.colors.error),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// A decorative stack of prints, independent of the user's photo and sample.
class _PhotoStack extends CustomPainter {
  const _PhotoStack();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    void frame(double x, double y, double angle, Color color) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      final rect = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-79, -56, 158, 112),
        const Radius.circular(11),
      );
      canvas.drawShadow(
        Path()..addRRect(rect),
        const Color(0x38302a72),
        6,
        false,
      );
      canvas.drawRRect(rect, paint..color = color);
      canvas.restore();
    }

    frame(109, 79, -.19, const Color(0xffa6b0fa));
    frame(147, 78, .17, const Color(0xffd2d7ff));
    frame(128, 91, 0, Colors.white);
    canvas.save();
    const photo = Rect.fromLTWH(56, 42, 144, 91);
    canvas.clipRRect(RRect.fromRectAndRadius(photo, const Radius.circular(6)));
    canvas.drawRect(
      photo,
      paint
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff8985f4), Color(0xffffc7b3), Color(0xffffdfb5)],
        ).createShader(photo),
    );
    paint.shader = null;
    canvas.drawCircle(
      const Offset(157, 80),
      15,
      paint..color = const Color(0xffffeece),
    );
    canvas.drawPath(
      Path()
        ..moveTo(56, 103)
        ..lineTo(83, 83)
        ..lineTo(110, 100)
        ..lineTo(129, 89)
        ..lineTo(153, 100)
        ..lineTo(187, 75)
        ..lineTo(200, 83)
        ..lineTo(200, 134)
        ..lineTo(56, 134)
        ..close(),
      paint..color = const Color(0xff8c7bcc),
    );
    canvas.drawPath(
      Path()
        ..moveTo(56, 96)
        ..lineTo(76, 102)
        ..lineTo(103, 71)
        ..lineTo(148, 116)
        ..lineTo(200, 91)
        ..lineTo(200, 134)
        ..lineTo(56, 134)
        ..close(),
      paint..color = const Color(0xff514eac),
    );
    canvas.drawPath(
      Path()
        ..moveTo(89, 87)
        ..lineTo(103, 71)
        ..lineTo(119, 87)
        ..lineTo(104, 81)
        ..lineTo(100, 87)
        ..lineTo(98, 83)
        ..close(),
      paint..color = const Color(0xffffebdf),
    );
    canvas.drawPath(
      Path()
        ..moveTo(56, 111)
        ..quadraticBezierTo(130, 136, 200, 102)
        ..lineTo(200, 134)
        ..lineTo(56, 134)
        ..close(),
      paint..color = const Color(0xff323674),
    );
    canvas.restore();
    for (final (x, y, r) in [
      (13.0, 53.0, 9.0),
      (224.0, 25.0, 7.0),
      (235.0, 108.0, 12.0),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(x - r, y)
          ..quadraticBezierTo(x, y, x, y - r)
          ..quadraticBezierTo(x, y, x + r, y)
          ..quadraticBezierTo(x, y, x, y + r)
          ..quadraticBezierTo(x, y, x - r, y),
        paint..color = const Color(0xff8786ef),
      );
    }
  }

  @override
  bool shouldRepaint(_PhotoStack oldDelegate) => false;
}
