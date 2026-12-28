import 'dart:math';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../i18n/strings.dart';
import '../services/geocoding.dart';
import '../services/native_core.dart';
import '../services/photo_files.dart';
import 'design.dart';
import 'inspector.dart';
import 'photo.dart';
import 'preview.dart';
import 'settings.dart';
import 'window_bar.dart';

class Workspace extends StatefulWidget {
  const Workspace({
    super.key,
    required this.desktop,
    required this.language,
    required this.themeMode,
    required this.onSettings,
  });
  final bool desktop;
  final int language, themeMode;
  final void Function(int, int) onSettings;

  @override
  State<Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<Workspace> {
  final mark = Watermark();
  final geo = GeoCoder();
  Photo? photo;
  Tool tool = Tool.mark;
  Layer? layer;
  bool busy = false, dragging = false, locating = false;
  GeoError? geoError;
  String? loadError;
  int previewId = 0, lookupId = 0;

  void _notify(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  String _failure(Object error, String fallback) {
    if (error is CoreFailure) {
      final message = context.tr(error.reason);
      if (message != error.reason ||
          Localizations.localeOf(context).languageCode == 'zh') {
        return message;
      }
    }
    return context.tr(fallback);
  }

  Future<bool> _confirm() async {
    if (photo?.dirty != true) return true;
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            content: Text(context.tr('changed')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(context.tr('cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(context.tr('discard')),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _closePhoto() async {
    if (busy || photo == null || !await _confirm() || !mounted) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      previewId++;
      _resetLocation();
      mark.selected.remove('gps');
      photo = null;
      layer = null;
      loadError = null;
      tool = Tool.mark;
    });
  }

  Future<void> _open({String? path, bool sample = false}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (!await _confirm() || !mounted) return;
      if (path == null && !sample) {
        bool? gallery = false;
        if (!widget.desktop) {
          gallery = await showModalBottomSheet<bool>(
            context: context,
            showDragHandle: true,
            builder: (ctx) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (option, icon, key) in [
                    (true, Icons.photo_library_outlined, 'gallery'),
                    (false, Icons.folder_outlined, 'files'),
                  ])
                    ListTile(
                      leading: Icon(icon),
                      title: Text(ctx.tr(key)),
                      onTap: () => Navigator.pop(ctx, option),
                    ),
                ],
              ),
            ),
          );
          if (gallery == null) return;
        }
        path = await PhotoFiles.pick(gallery: gallery);
        if (path == null) return;
      }
      final next = await PhotoFiles.open(path);
      if (!mounted) return;
      previewId++;
      _resetLocation();
      mark.selected.remove('gps');
      setState(() {
        photo = next;
        layer = null;
        loadError = null;
      });
      await _preview();
    } catch (e) {
      if (!mounted) return;
      final message = _failure(e, 'unsupported');
      if (photo == null) {
        loadError = message;
      } else {
        _notify(message);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _preview() async {
    final current = photo;
    final id = ++previewId;
    if (current == null ||
        tool != Tool.mark ||
        current.invalid != null ||
        (mark.selected.contains('gps') && geoError != null)) {
      setState(() => layer = null);
      return;
    }
    // A late result must never replace the user's latest selection.
    try {
      final next = await mark.preview(current);
      if (mounted && previewId == id) setState(() => layer = next);
    } catch (e) {
      if (mounted && previewId == id) {
        setState(() => layer = null);
        _notify(_failure(e, 'failed'));
      }
    }
  }

  void _refresh() {
    setState(() {});
    if (tool == Tool.mark) _preview();
  }

  void _resetLocation() {
    lookupId++;
    locating = false;
    geoError = null;
    mark.address = null;
  }

  Future<void> _lookup(bool enabled) async {
    _resetLocation();
    final item = photo!;
    if (!enabled || !item.hasGps) {
      _refresh();
      return;
    }
    final id = lookupId;
    setState(() => locating = true);
    try {
      final lat = item.number('latitude')!;
      final lon = item.number('longitude')!;
      final address = await geo.lookup(lat, lon);
      if (mounted && lookupId == id) mark.address = address;
    } on GeoError catch (e) {
      if (mounted && lookupId == id) geoError = e;
    } finally {
      if (mounted && lookupId == id) {
        locating = false;
        _refresh();
      }
    }
  }

  void _select(Tool next) {
    if (tool == next) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (locating) _resetLocation();
    setState(() => tool = next);
    _preview();
  }

  Future<void> _save() async {
    final current = photo;
    if (current == null || busy || locating) return;
    if (tool != Tool.remove && current.invalid != null) {
      final key = current.invalid!;
      _notify(
        key == 'locationError'
            ? context.tr(key)
            : '${context.tr(key)} · ${context.tr("invalid")}',
      );
      _select(Tool.edit);
      return;
    }
    if (tool == Tool.edit && !current.dirty) {
      _notify(context.tr('noChange'));
      return;
    }
    if (tool == Tool.mark &&
        mark.selected.contains('gps') &&
        geoError != null) {
      _notify(
        Localizations.localeOf(context).languageCode == 'zh'
            ? geoError!.zh
            : geoError!.en,
      );
      return;
    }
    if (tool == Tool.mark && !current.available.any(mark.selected.contains)) {
      _notify(context.tr('choose'));
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => busy = true);
    try {
      final result = await PhotoFiles.export(current, tool, mark);
      if (mounted && result != null) {
        _notify(
          result == 'saved'
              ? context.tr(result)
              : '${context.tr("success")}   $result',
        );
      }
    } catch (e) {
      if (mounted) _notify(_failure(e, 'saveFail'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _settings() => showDialog<void>(
    context: context,
    builder: (context) => Preferences(
      language: widget.language,
      mode: widget.themeMode,
      onSettings: widget.onSettings,
      onSample: () => _open(sample: true),
    ),
  );

  Widget _tabs(bool compact) {
    return Row(
      mainAxisSize: compact ? MainAxisSize.max : MainAxisSize.min,
      children: [
        for (final (index, item) in Tool.values.indexed)
          Flexible(
            fit: compact ? FlexFit.tight : FlexFit.loose,
            child: Semantics(
              button: true,
              selected: item == tool,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Material(
                  color: tool == item ? context.tint : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _select(item),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 4 : 14,
                        vertical: 10,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              [
                                Icons.photo_size_select_large_rounded,
                                Icons.tune_rounded,
                                Icons.shield_outlined,
                              ][index],
                              size: 18,
                              color: tool == item
                                  ? context.colors.primary
                                  : context.subtle,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              context.tr(item.name),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: tool == item
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: tool == item
                                    ? context.colors.primary
                                    : context.subtle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _mobileHeader(bool compact, double width) {
    final tiny = width < 950;
    return SizedBox(
      height: compact ? 56 : 64,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 22),
        child: Row(
          children: [
            Image.asset(
              'assets/icon.png',
              width: compact ? 38 : 46,
              cacheWidth: 128,
            ),
            const SizedBox(width: 5),
            SizedBox(
              width: compact ? min(96, max(54, width - 225)) : 112,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'EXIF Helper',
                  style: TextStyle(
                    fontSize: compact ? 17 : 21,
                    letterSpacing: -.65,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            if (!compact && photo != null) ...[
              const SizedBox(width: 15),
              Expanded(flex: 3, child: Center(child: _tabs(false))),
            ] else
              const Spacer(),
            const SizedBox(width: 5),
            IconButton(
              tooltip: context.tr('settings'),
              onPressed: _settings,
              icon: Icon(
                Icons.settings_outlined,
                color: context.subtle,
                size: 21,
              ),
            ),
            if (photo != null) ...[
              SizedBox(width: compact ? 1 : 10),
              if (tiny)
                IconButton(
                  tooltip: context.tr('closePhoto'),
                  onPressed: _closePhoto,
                  icon: const Icon(Icons.close_rounded),
                )
              else
                OutlinedButton.icon(
                  onPressed: _closePhoto,
                  icon: const Icon(Icons.close_rounded, size: 19),
                  label: Text(context.tr('closePhoto')),
                ),
              SizedBox(width: compact ? 6 : 12),
              if (tiny)
                IconButton.filled(
                  tooltip: context.tr('export'),
                  onPressed: photo == null || locating ? null : _save,
                  style: IconButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: const Color(0xff595be3),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.file_download_outlined, size: 20),
                )
              else
                FilledButton.icon(
                  onPressed: photo == null || locating ? null : _save,
                  icon: const Icon(Icons.file_download_outlined, size: 19),
                  label: Text(
                    context.tr('export'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  static Widget _pageTransition(Widget child, Animation<double> animation) {
    return FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween<double>(begin: .985, end: 1).animate(animation),
        child: child,
      ),
    );
  }

  Widget _workspace(BoxConstraints size) {
    final insets = MediaQuery.paddingOf(context);
    final width = size.maxWidth - insets.horizontal;
    final height = MediaQuery.sizeOf(context).height - insets.vertical;
    final compact = width < 600 || (width < 815 && height > width * .7);
    final windowed = widget.desktop && !compact;
    final item = photo;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final panel = item == null
        ? const SizedBox.shrink()
        : Inspector(
            photo: tool == Tool.remove ? item.original : item,
            tool: tool,
            mark: mark,
            refresh: _refresh,
            edit: () => _select(Tool.edit),
            onPlace: _lookup,
            locating: locating,
            error: geoError,
            windowed: windowed,
            compact: compact,
          );
    final preview = item == null
        ? ColoredBox(
            color: context.canvas,
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: max(24, max(insets.left, insets.right)),
                  vertical: max(24, insets.bottom),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.add_photo_alternate_outlined,
                      color: context.colors.primary,
                      size: 56,
                    ),
                    const SizedBox(height: 16),
                    if (windowed) ...[
                      Text(
                        context.tr('drop'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      'JPEG  ·  PNG',
                      style: TextStyle(color: context.subtle),
                    ),
                    const SizedBox(height: 22),
                    FilledButton.icon(
                      onPressed: busy ? null : _open,
                      icon: const Icon(Icons.folder_open_rounded, size: 18),
                      label: Text(context.tr('open')),
                    ),
                    if (loadError != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        loadError!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: context.colors.error),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          )
        : PhotoCanvas(
            key: ObjectKey(item),
            photo: item,
            layer: layer,
            overlay: mark.overlay,
            compact: compact,
          );
    final body = AbsorbPointer(
      absorbing: busy,
      child: Column(
        children: [
          if (!windowed)
            SafeArea(bottom: false, child: _mobileHeader(compact, width)),
          if (busy)
            const LinearProgressIndicator(minHeight: 2)
          else
            const Divider(),
          Expanded(
            child: AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 400),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: _pageTransition,
              child: ColoredBox(
                key: ValueKey(item != null),
                color: context.colors.surface,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (item == null)
                      Expanded(child: preview)
                    else if (compact) ...[
                      if (!keyboard)
                        SizedBox(
                          height: min(height * .415, 440),
                          child: ColoredBox(
                            color: context.canvas,
                            child: SafeArea(
                              top: false,
                              bottom: false,
                              child: preview,
                            ),
                          ),
                        ),
                      SafeArea(
                        top: false,
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: _tabs(true),
                        ),
                      ),
                      const Divider(),
                      Expanded(child: SafeArea(top: false, child: panel)),
                    ] else
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: ColoredBox(
                                color: context.canvas,
                                child: SafeArea(
                                  top: false,
                                  right: false,
                                  child: preview,
                                ),
                              ),
                            ),
                            VerticalDivider(width: 1, color: context.border),
                            SizedBox(
                              width:
                                  insets.right +
                                  (width * .305).clamp(
                                    windowed ? 350 : 335,
                                    394,
                                  ),
                              child: windowed
                                  ? Column(
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.all(12),
                                          child: _tabs(true),
                                        ),
                                        const Divider(),
                                        Expanded(child: panel),
                                      ],
                                    )
                                  : SafeArea(
                                      top: false,
                                      left: false,
                                      child: panel,
                                    ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
    if (!windowed) return body;
    // Keep dragging and the window controls available during file operations.
    return Column(
      children: [
        const WindowBar(),
        DocumentToolbar(
          photo: item,
          onPhotoAction: busy ? null : (item == null ? _open : _closePhoto),
          onSettings: busy ? null : _settings,
          onExport: busy || item == null || locating ? null : _save,
        ),
        Expanded(child: body),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget content = Stack(
      children: [
        Positioned.fill(
          child: LayoutBuilder(builder: (_, size) => _workspace(size)),
        ),
        if (dragging)
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                alignment: Alignment.center,
                color: context.tint.withValues(alpha: .92),
                child: Text(
                  context.tr('drop'),
                  style: TextStyle(
                    fontSize: 24,
                    color: context.colors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    if (widget.desktop) {
      content = DropTarget(
        onDragEntered: (_) => setState(() => dragging = true),
        onDragExited: (_) => setState(() => dragging = false),
        onDragDone: (details) {
          setState(() => dragging = false);
          if (details.files.isNotEmpty) _open(path: details.files.first.path);
        },
        child: content,
      );
    }
    return CallbackShortcuts(
      bindings: {
        for (final meta in [true, false]) ...{
          SingleActivator(
            LogicalKeyboardKey.keyO,
            control: !meta,
            meta: meta,
          ): () =>
              _open(),
          SingleActivator(LogicalKeyboardKey.keyS, control: !meta, meta: meta):
              _save,
        },
      },
      child: Focus(autofocus: true, child: Scaffold(body: content)),
    );
  }
}
