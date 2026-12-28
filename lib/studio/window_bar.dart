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
    required this.onPhotoAction,
    required this.onSettings,
    required this.onExport,
    super.key,
  });

  final Photo? photo;
  final VoidCallback? onPhotoAction, onSettings, onExport;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 980;
    return SizedBox(
      height: 56,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DragToMoveArea(child: SizedBox.expand()),
          _actions(context, narrow),
        ],
      ),
    );
  }

  Widget _actions(BuildContext context, bool narrow) => Padding(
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
        const SizedBox(width: 16),
        if (narrow)
          IconButton(
            tooltip: context.tr(photo == null ? 'open' : 'closePhoto'),
            onPressed: onPhotoAction,
            icon: Icon(
              photo == null ? Icons.folder_open_rounded : Icons.close_rounded,
              size: 20,
            ),
          )
        else
          OutlinedButton.icon(
            onPressed: onPhotoAction,
            icon: Icon(
              photo == null ? Icons.folder_open_rounded : Icons.close_rounded,
              size: 18,
            ),
            label: Text(context.tr(photo == null ? 'open' : 'closePhoto')),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(40, 36),
              padding: const EdgeInsets.symmetric(horizontal: 13),
            ),
          ),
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
          icon: Icon(Icons.settings_outlined, size: 20, color: context.subtle),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: onExport,
          style: FilledButton.styleFrom(
            minimumSize: const Size(40, 36),
            padding: const EdgeInsets.symmetric(horizontal: 15),
          ),
          icon: const Icon(Icons.file_download_outlined, size: 18),
          label: Text(
            context.tr('export'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    ),
  );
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
