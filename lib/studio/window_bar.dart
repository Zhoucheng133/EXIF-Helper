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
    final labelWidth = [close, save]
        .map(
          (label) => TextPainter.computeWidth(
            text: TextSpan(text: label, style: labelStyle),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          ),
        )
        .reduce((a, b) => a > b ? a : b);
    // Reserve the same space for both translations, icon, gap and padding.
    final buttonStyle = ButtonStyle(
      textStyle: WidgetStatePropertyAll(labelStyle),
      minimumSize: const WidgetStatePropertyAll(Size(40, 36)),
      fixedSize: WidgetStatePropertyAll(
        Size(
          (labelWidth.ceilToDouble() + 18 + 8 + 24).clamp(
            0.0,
            MediaQuery.sizeOf(context).width * .18,
          ),
          36,
        ),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 12),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          IgnorePointer(
            child: Image.asset('assets/icon.png', width: 36, cacheWidth: 108),
          ),
          const SizedBox(width: 6),
          const IgnorePointer(
            child: Text(
              'EXIF Helper',
              style: TextStyle(
                fontSize: 17,
                letterSpacing: -.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (photo != null) ...[
            const SizedBox(width: 16),
            OutlinedButton.icon(
              onPressed: onClosePhoto,
              style: buttonStyle,
              icon: const Icon(Icons.close_rounded, size: 18),
              label: FittedBox(fit: BoxFit.scaleDown, child: Text(close)),
            ),
          ],
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: IgnorePointer(
                child: photo == null
                    ? const SizedBox.shrink()
                    : _DocumentTitle(photo!),
              ),
            ),
          ),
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
            label: FittedBox(fit: BoxFit.scaleDown, child: Text(save)),
          ),
        ],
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
