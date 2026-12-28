import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import '../i18n/strings.dart';
import 'design.dart';
import 'photo.dart';

/// macOS draws the traffic lights over this row. Windows needs caption buttons.
class WindowBar extends StatelessWidget {
  const WindowBar({super.key}) : preview = false;
  const WindowBar.preview({super.key}) : preview = true;

  final bool preview;

  @override
  Widget build(BuildContext context) {
    final windows = Theme.of(context).platform == TargetPlatform.windows;
    return SizedBox(
      height: kWindowCaptionHeight,
      width: double.infinity,
      child: ColoredBox(
        color: preview ? Colors.black : Colors.transparent,
        child: windows
            ? WindowCaption(
                brightness: preview
                    ? Brightness.dark
                    : context.colors.brightness,
                backgroundColor: Colors.transparent,
              )
            : const DragToMoveArea(child: SizedBox.expand()),
      ),
    );
  }
}

class DocumentToolbar extends StatelessWidget {
  const DocumentToolbar({
    required this.photo,
    required this.onClosePhoto,
    required this.onSettings,
    required this.onExport,
    super.key,
  });

  final Photo? photo;
  final VoidCallback? onClosePhoto, onSettings, onExport;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DragToMoveArea(child: SizedBox.expand()),
          _actions(context),
        ],
      ),
    );
  }

  Widget _actions(BuildContext context) {
    final close = context.tr('closePhoto');
    final save = context.tr('export');
    final labelStyle = Theme.of(
      context,
    ).textTheme.labelLarge!.copyWith(fontWeight: FontWeight.normal);
    const brandStyle = TextStyle(
      fontSize: 17,
      letterSpacing: -.5,
      fontWeight: FontWeight.bold,
    );
    double textWidth(String text, TextStyle style) => TextPainter.computeWidth(
      text: TextSpan(
        text: text,
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    ).ceilToDouble();
    final labelWidth = [close, save]
        .map((label) => textWidth(label, labelStyle))
        .reduce((a, b) => a > b ? a : b);
    final buttonWidth = (labelWidth + 18 + 8 + 24).clamp(
      0.0,
      MediaQuery.sizeOf(context).width * .18,
    );
    // Reserve the same space for both translations, icon, gap and padding.
    final buttonStyle = ButtonStyle(
      textStyle: WidgetStatePropertyAll(labelStyle),
      minimumSize: const WidgetStatePropertyAll(Size(40, 36)),
      fixedSize: WidgetStatePropertyAll(Size(buttonWidth, 36)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 12),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Equal side columns keep the document centered even with a long filename.
          final leftWidth =
              36 + 6 + textWidth('EXIF Helper', brandStyle) + 16 + buttonWidth;
          final titleWidth = (constraints.maxWidth - 2 * (leftWidth + 16))
              .clamp(150.0, constraints.maxWidth);
          return Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    IgnorePointer(
                      child: Image.asset(
                        'assets/icon.png',
                        width: 36,
                        cacheWidth: 108,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Flexible(
                      child: IgnorePointer(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('EXIF Helper', style: brandStyle),
                        ),
                      ),
                    ),
                    if (photo != null) ...[
                      const SizedBox(width: 16),
                      OutlinedButton.icon(
                        onPressed: onClosePhoto,
                        style: buttonStyle,
                        icon: const Icon(Icons.close_rounded, size: 18),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(close),
                        ),
                      ),
                      const SizedBox(width: 16),
                    ],
                  ],
                ),
              ),
              if (photo != null)
                SizedBox(
                  width: titleWidth,
                  child: IgnorePointer(child: _DocumentTitle(photo!)),
                ),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      tooltip: context.tr('settings'),
                      onPressed: onSettings,
                      icon: Icon(
                        Icons.settings_outlined,
                        size: 20,
                        color: context.subtle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: onExport,
                      style: buttonStyle,
                      icon: const Icon(Icons.save_rounded, size: 18),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(save),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DocumentTitle extends StatelessWidget {
  const _DocumentTitle(this.photo);
  final Photo photo;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              photo.filename,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
          if (photo.sample) ...[
            const SizedBox(width: 7),
            DecoratedBox(
              decoration: BoxDecoration(
                color: context.tint,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                child: Text(
                  context.tr('sample'),
                  style: TextStyle(
                    color: context.colors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
      const SizedBox(height: 2),
      Text(
        '${photo.width} × ${photo.height}   ·   ${photo.format.toUpperCase()}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 11.5, color: context.subtle),
      ),
    ],
  );
}
