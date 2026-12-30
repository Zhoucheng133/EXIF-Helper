import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';

import '../i18n/strings.dart';
import '../services/photo_files.dart';
import 'design.dart';
import 'photo.dart';
import 'window_bar.dart';

class PhotoCanvas extends StatefulWidget {
  const PhotoCanvas({
    super.key,
    required this.photo,
    required this.layer,
    required this.overlay,
    required this.compact,
    this.fullscreen = false,
  });
  final Photo photo;
  final Layer? layer;
  final bool overlay, compact, fullscreen;

  @override
  State<PhotoCanvas> createState() => _PhotoCanvasState();
}

// Keep the outgoing PNG until its exit animation finishes. Each style can
// reverse independently, including when the user changes tools mid-transition.
class _LayerTransition {
  _LayerTransition(TickerProvider vsync, this.layer)
    : controller = AnimationController(
        vsync: vsync,
        value: layer == null ? 0 : 1,
        duration: const Duration(milliseconds: 280),
      ) {
    controller.addStatusListener((status) {
      if (status == AnimationStatus.dismissed) layer = null;
    });
  }

  final AnimationController controller;
  Layer? layer;
  double get progress => Curves.easeInOutCubic.transform(controller.value);

  void update(Layer? next, {required bool animate}) {
    if (next != null) layer = next;
    if (!animate) {
      layer = next;
      controller.value = next == null ? 0 : 1;
    } else if (next != null) {
      controller.forward();
    } else {
      controller.reverse();
    }
  }
}

class _PhotoCanvasState extends State<PhotoCanvas>
    with TickerProviderStateMixin {
  Layer? get barLayer => widget.layer?.overlay == false ? widget.layer : null;
  Layer? get overlayLayer =>
      widget.layer?.overlay == true ? widget.layer : null;

  late final barTransition = _LayerTransition(this, barLayer);
  late final overlayTransition = _LayerTransition(this, overlayLayer);
  late final transitions = Listenable.merge([
    barTransition.controller,
    overlayTransition.controller,
  ]);

  @override
  void didUpdateWidget(PhotoCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layer == widget.layer) return;
    final animate = !MediaQuery.disableAnimationsOf(context);
    barTransition.update(barLayer, animate: animate);
    overlayTransition.update(overlayLayer, animate: animate);
  }

  final transform = TransformationController();
  bool original = false;
  Size viewport = Size.zero;

  @override
  void dispose() {
    barTransition.controller.dispose();
    overlayTransition.controller.dispose();
    transform.dispose();
    super.dispose();
  }

  void zoom(double factor) {
    final scale = transform.value.getMaxScaleOnAxis();
    final next = (scale * factor).clamp(1.0, 6.0);
    final delta = next / scale;
    final center = viewport.center(Offset.zero);
    transform.value = next == 1
        ? Matrix4.identity()
        : (Matrix4.identity()
            ..translateByDouble(
              center.dx * (1 - delta),
              center.dy * (1 - delta),
              0,
              1,
            )
            ..scaleByDouble(delta, delta, 1, 1)
            ..multiply(transform.value));
  }

  Widget picture(BuildContext context, Widget? child) {
    final photo = widget.photo;
    final imageRatio = photo.height / photo.width;
    final bar = original ? null : barTransition.layer;
    final overlay = original ? null : overlayTransition.layer;
    final ratio = imageRatio + (bar?.ratio ?? 0) * barTransition.progress;
    final maxDecode = widget.fullscreen ? 3600 : 2000;
    return LayoutBuilder(
      builder: (context, box) {
        viewport = box.biggest;
        final width = min(viewport.width, viewport.height / ratio);
        final height = width * ratio;
        return InteractiveViewer(
          transformationController: transform,
          minScale: 1,
          maxScale: 6,
          panEnabled: true,
          clipBehavior: Clip.none,
          child: Center(
            child: Container(
              width: width,
              height: height,
              decoration: const BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: Color(0x1b101633),
                    blurRadius: 28,
                    offset: Offset(0, 12),
                  ),
                  BoxShadow(
                    color: Color(0x14101633),
                    blurRadius: 5,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: GestureDetector(
                onDoubleTap: () =>
                    zoom(transform.value.getMaxScaleOnAxis() > 1 ? 0 : 2),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      height: width * imageRatio,
                      child: Image.file(
                        File(photo.path),
                        fit: BoxFit.fill,
                        cacheWidth:
                            photo.width >= photo.height &&
                                photo.width > maxDecode
                            ? maxDecode
                            : null,
                        cacheHeight:
                            photo.height > photo.width &&
                                photo.height > maxDecode
                            ? maxDecode
                            : null,
                        errorBuilder: (_, _, _) =>
                            Center(child: Text(context.tr('unsupported'))),
                      ),
                    ),
                    if (overlay != null)
                      Positioned(
                        key: const ValueKey('overlay'),
                        left: 0,
                        right: 0,
                        bottom: width * (ratio - imageRatio),
                        height: width * overlay.ratio,
                        child: Opacity(
                          opacity: overlayTransition.progress,
                          child: _watermark(overlay),
                        ),
                      ),
                    if (bar != null)
                      Positioned(
                        key: const ValueKey('bar'),
                        left: 0,
                        right: 0,
                        top: width * imageRatio,
                        height: width * bar.ratio,
                        child: _watermark(bar),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _watermark(Layer layer) => Image.memory(
    layer.png,
    fit: BoxFit.fill,
    gaplessPlayback: true,
    filterQuality: FilterQuality.medium,
  );

  Widget toolbar(BuildContext context) {
    final compact = widget.compact;
    Widget button(IconData icon, String key, VoidCallback action) => IconButton(
      padding: EdgeInsets.zero,
      iconSize: compact ? 18 : 19,
      constraints: BoxConstraints.tightFor(
        width: compact ? 35 : 40,
        height: compact ? 34 : 38,
      ),
      tooltip: context.tr(key),
      onPressed: action,
      icon: Icon(icon),
    );
    return Material(
      color: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: BorderSide(color: context.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            button(Icons.remove_rounded, 'zoomOut', () => zoom(0.8)),
            InkWell(
              onTap: () => zoom(0),
              borderRadius: BorderRadius.circular(6),
              child: ValueListenableBuilder(
                valueListenable: transform,
                builder: (context, m, child) => SizedBox(
                  width: 53,
                  child: Text(
                    '${(m.getMaxScaleOnAxis() * 100).round()}%',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
            button(Icons.add_rounded, 'zoomIn', () => zoom(1.25)),
            SizedBox(
              height: 18,
              child: VerticalDivider(width: 14, color: context.border),
            ),
            button(Icons.fit_screen_outlined, 'fit', () => zoom(0)),
            if (widget.layer != null)
              Listener(
                onPointerDown: (_) => setState(() => original = true),
                onPointerUp: (_) => setState(() => original = false),
                onPointerCancel: (_) => setState(() => original = false),
                child: button(Icons.compare_rounded, 'compare', () {}),
              ),
            button(
              widget.fullscreen
                  ? Icons.fullscreen_exit_rounded
                  : Icons.fullscreen_rounded,
              widget.fullscreen ? 'cancel' : 'full',
              () {
                if (widget.fullscreen) {
                  Navigator.pop(context);
                  return;
                }
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (context) => Scaffold(
                      backgroundColor: Colors.black,
                      body: SafeArea(
                        child: PhotoCanvas(
                          photo: widget.photo,
                          layer: widget.layer,
                          overlay: widget.layer?.overlay ?? widget.overlay,
                          compact: widget.compact,
                          fullscreen: true,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final compact = widget.compact;
    final photo = widget.photo;
    final margin = compact ? 12.0 : 32.0;
    final switching =
        widget.layer != null && widget.layer!.overlay != widget.overlay;
    final showFileInfo = !desktop && !compact && !widget.fullscreen;
    final top = compact && !widget.fullscreen ? 10.0 : margin;
    return ColoredBox(
      color: widget.fullscreen ? Colors.black : context.canvas,
      child: Stack(
        children: [
          if (!widget.fullscreen)
            Positioned.fill(child: CustomPaint(painter: _Dots(context.night))),
          Positioned.fill(
            child: ClipRect(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  margin,
                  showFileInfo ? 68 : top,
                  margin,
                  compact ? 68 : 94,
                ),
                child: AnimatedBuilder(
                  animation: transitions,
                  builder: picture,
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: switching ? 1 : 0),
                duration: switching
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                builder: (context, opacity, child) => opacity == 0
                    ? const SizedBox.shrink()
                    : Opacity(opacity: opacity, child: child),
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (desktop && widget.fullscreen)
            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: WindowBar.preview(),
            ),
          if (showFileInfo)
            Positioned(
              left: 28,
              right: 28,
              top: 21,
              child: Row(
                children: [
                  Icon(Icons.image_outlined, size: 18, color: context.subtle),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            photo.filename,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (photo.sample) ...[
                          const SizedBox(width: 9),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: context.colors.primary.withValues(
                                alpha: .09,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              context.tr('sample'),
                              style: TextStyle(
                                fontSize: 11,
                                color: context.colors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Text(
                    '${photo.width} × ${photo.height}   ·   ${photo.format.toUpperCase()}',
                    style: TextStyle(color: context.subtle, fontSize: 13),
                  ),
                ],
              ),
            ),
          if (compact && photo.sample && !widget.fullscreen)
            Positioned(
              left: 16,
              top: 14,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  child: Text(
                    context.tr('sample'),
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
              ),
            ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.only(bottom: compact ? 6 : 23),
              child: FittedBox(fit: BoxFit.scaleDown, child: toolbar(context)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dots extends CustomPainter {
  _Dots(this.dark);
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()
      ..color = dark ? const Color(0x19ffffff) : const Color(0x19838a9b);
    for (double x = 12; x < size.width; x += 22) {
      for (double y = 12; y < size.height; y += 22) {
        canvas.drawCircle(Offset(x, y), .85, ink);
      }
    }
  }

  @override
  bool shouldRepaint(_Dots oldDelegate) => oldDelegate.dark != dark;
}
