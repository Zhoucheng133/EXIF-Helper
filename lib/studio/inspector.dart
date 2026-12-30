import 'dart:io';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../i18n/strings.dart';
import '../services/geocoding.dart';
import 'capture_time_field.dart';
import 'design.dart';
import 'photo.dart';

const icons = {
  'camMake': Icons.branding_watermark_outlined,
  'camModel': Icons.photo_camera_outlined,
  'lenModel': Icons.camera_roll_outlined,
  'focal': Icons.straighten_rounded,
  'fNum': Icons.camera_outlined,
  'exposureTime': Icons.shutter_speed_outlined,
  'iso': Icons.iso_outlined,
  'captureTime': Icons.schedule_rounded,
  'gps': Icons.location_on_outlined,
};

class Inspector extends StatelessWidget {
  const Inspector({
    super.key,
    required this.photo,
    required this.tool,
    required this.mark,
    required this.refresh,
    required this.edit,
    required this.onPlace,
    required this.locating,
    required this.error,
    required this.compact,
    required this.windowed,
  });
  final Photo photo;
  final Tool tool;
  final Watermark mark;
  final VoidCallback refresh, edit;
  final ValueChanged<bool> onPlace;
  final bool locating, compact, windowed;
  final GeoError? error;

  @override
  Widget build(BuildContext context) {
    final available = photo.available;
    final all = available.every(mark.selected.contains);
    final showLocation = mark.selected.contains('gps') && photo.hasGps;
    return SingleChildScrollView(
      key: ValueKey((photo, tool)),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        compact ? 18 : 24,
        compact || windowed ? 8 : 17,
        compact ? 18 : 24,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (tool == Tool.mark) ...[
            Section(context.tr('style')),
            const SizedBox(height: 10),
            Row(
              spacing: 12,
              children: [
                for (final overlay in [false, true])
                  Expanded(
                    child: _StyleTile(
                      photo: photo,
                      overlay: overlay,
                      dark: mark.dark,
                      imageHeight: compact ? 55 : (windowed ? 70 : 78),
                      selected: overlay == mark.overlay,
                      onTap: () {
                        mark.overlay = overlay;
                        refresh();
                      },
                    ),
                  ),
              ],
            ),
            if (!mark.overlay) ...[
              SizedBox(height: windowed ? 12 : 18),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      context.tr('background'),
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Segments(
                      swatches: true,
                      labels: [context.tr('white'), context.tr('black')],
                      current: mark.dark ? 1 : 0,
                      onSelect: (i) {
                        mark.dark = i == 1;
                        refresh();
                      },
                    ),
                  ),
                ],
              ),
            ],
            Divider(height: windowed ? 24 : 35),
            Section(
              context.tr('fields'),
              trailing: TextButton(
                onPressed: available.isEmpty
                    ? null
                    : () {
                        if (all) {
                          mark.selected.removeAll(available);
                          onPlace(false);
                          return;
                        } else {
                          mark.selected.addAll(available);
                        }
                        refresh();
                      },
                child: Text(context.tr(all ? 'none' : 'all')),
              ),
            ),
            if (available.isEmpty)
              Text(
                context.tr('empty'),
                style: TextStyle(color: context.subtle, fontSize: 13),
              ),
            if (available.isNotEmpty && !available.any(mark.selected.contains))
              Text(
                context.tr('choose'),
                style: TextStyle(color: context.colors.error, fontSize: 13),
              ),
            const SizedBox(height: 4),
            for (final key in fields)
              _Field(
                dense: windowed,
                name: key,
                value: key == 'gps' && mark.place != null
                    ? mark.place!
                    : photo.display(key),
                checked: available.contains(key) && mark.selected.contains(key),
                onTap: available.contains(key)
                    ? () {
                        if (!mark.selected.remove(key)) mark.selected.add(key);
                        if (key == 'gps' && !mark.selected.contains(key)) {
                          onPlace(false);
                        } else {
                          refresh();
                        }
                      }
                    : null,
              ),
            if (showLocation) ...[
              const SizedBox(height: 10),
              Segments(
                labels: [context.tr('coordinates'), context.tr('place')],
                current: locating || error != null || mark.place != null
                    ? 1
                    : 0,
                onSelect: (i) => onPlace(i == 1),
              ),
              const SizedBox(height: 10),
              if (locating) const LinearProgressIndicator(),
              if (error != null)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        Localizations.localeOf(context).languageCode == 'zh'
                            ? error!.zh
                            : error!.en,
                        style: TextStyle(
                          color: context.colors.error,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => onPlace(true),
                      child: Text(context.tr('retry')),
                    ),
                  ],
                ),
              if (mark.address case final address?) ...[
                for (final part in address.parts.entries)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(context.tr(part.key)),
                    subtitle: Text(part.value),
                    value: mark.includesPart(part.key),
                    onChanged: mark.canTogglePart(part.key)
                        ? (_) {
                            mark.togglePart(part.key);
                            refresh();
                          }
                        : null,
                  ),
                const SizedBox(height: 8),
              ],
              const _Attribution(),
            ],
            if (available.length < fields.length)
              TextButton.icon(
                onPressed: edit,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: Text(context.tr('editMissing')),
              ),
          ] else if (tool == Tool.edit)
            _EditForm(
              photo: photo,
              onChange: refresh,
              onClearPlace: () => onPlace(false),
            )
          else ...[
            const SizedBox(height: 18),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.tint,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.verified_user_outlined,
                  size: 32,
                  color: context.colors.primary,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              context.tr('clean'),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              context.tr('privacy'),
              style: TextStyle(
                fontSize: 14,
                height: 1.6,
                color: context.subtle,
              ),
            ),
            const Divider(height: 36),
            Section(context.tr('detected')),
            if (available.isEmpty)
              Text(
                context.tr('noExif'),
                style: TextStyle(color: context.subtle),
              ),
            for (final key in available)
              _Field(name: key, value: photo.display(key), dense: windowed),
          ],
        ],
      ),
    );
  }
}

class _Attribution extends StatelessWidget {
  const _Attribution();
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('lookup').replaceAll('@provider', 'Photon'),
          style: TextStyle(fontSize: 12, height: 1.5, color: context.subtle),
        ),
        InkWell(
          onTap: () => launchUrl(
            Uri.parse('https://www.openstreetmap.org/copyright'),
            mode: LaunchMode.externalApplication,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              '© OpenStreetMap contributors',
              style: TextStyle(color: context.colors.primary, fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.dense,
    required this.name,
    required this.value,
    this.checked,
    this.onTap,
  });
  final String name, value;
  final bool dense;
  final bool? checked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final missing = value.isEmpty;
    final ink = missing
        ? context.subtle.withValues(alpha: .58)
        : context.subtle;
    return Semantics(
      checked: checked,
      enabled: onTap != null || checked == null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: dense ? 40 : 43),
          child: Row(
            children: [
              Icon(icons[name], size: 18, color: ink),
              const SizedBox(width: 10),
              Expanded(
                flex: 4,
                child: Text(
                  context.tr(name),
                  style: TextStyle(color: missing ? ink : null, fontSize: 14),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 6,
                child: Tooltip(
                  message: missing ? '' : value,
                  child: Text(
                    missing ? context.tr('missing') : value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: TextStyle(fontSize: 12.5, color: ink),
                  ),
                ),
              ),
              if (checked != null) ...[
                const SizedBox(width: 14),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  width: 34,
                  height: 20,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: checked!
                        ? context.colors.primary
                        : missing
                        ? context.border
                        : context.subtle.withValues(alpha: .45),
                  ),
                  alignment: checked!
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  padding: const EdgeInsets.all(3),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                    child: SizedBox.square(dimension: 14),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StyleTile extends StatelessWidget {
  const _StyleTile({
    required this.photo,
    required this.overlay,
    required this.dark,
    required this.selected,
    required this.onTap,
    required this.imageHeight,
  });
  final Photo photo;
  final double imageHeight;
  final bool overlay, dark, selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = overlay || dark ? Colors.white : const Color(0xff262933);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: BoxDecoration(
            color: selected ? context.tint : null,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? context.colors.primary : context.border,
              width: 1.6,
            ),
          ),
          padding: const EdgeInsets.all(5),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(7),
                child: SizedBox(
                  height: imageHeight,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.file(
                        File(photo.path),
                        fit: BoxFit.cover,
                        cacheWidth: 320,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          color: overlay
                              ? Colors.black38
                              : dark
                              ? Colors.black
                              : Colors.white,
                          child: Row(
                            children: [
                              Icon(Icons.camera, size: 10, color: ink),
                              const SizedBox(width: 4),
                              Container(width: 22, height: 3, color: ink),
                              const Spacer(),
                              for (int i = 0; i < 3; i++)
                                Container(
                                  width: 9,
                                  height: 2,
                                  margin: const EdgeInsets.only(left: 3),
                                  color: ink,
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (selected)
                        Positioned(
                          top: 5,
                          right: 5,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: context.colors.primary,
                            ),
                            child: Icon(
                              Icons.check_rounded,
                              size: 12,
                              color: context.colors.onPrimary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 7, bottom: 2),
                child: Text(
                  context.tr(overlay ? 'overlay' : 'bar'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: selected ? context.colors.primary : context.subtle,
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditForm extends StatefulWidget {
  const _EditForm({
    required this.photo,
    required this.onChange,
    required this.onClearPlace,
  });
  final Photo photo;
  final VoidCallback onChange, onClearPlace;
  @override
  State<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends State<_EditForm> {
  int reset = 0;
  Photo get photo => widget.photo;

  Widget field(String key, {String? hint, String? unit}) {
    final invalid = photo.changed(key) && !photo.valid(key);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TextFormField(
        key: ValueKey((reset, key)),
        initialValue: photo.draft[key],
        textInputAction: TextInputAction.next,
        style: const TextStyle(fontSize: 14),
        keyboardType:
            const [
              'iso',
              'focal',
              'focal35',
              'fNum',
              ...gpsFields,
            ].contains(key)
            ? TextInputType.numberWithOptions(
                signed: gpsFields.contains(key),
                decimal: true,
              )
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: context.tr(key),
          hintText: hint,
          suffixText: unit,
          errorText: invalid ? context.tr('invalid') : null,
          errorMaxLines: 2,
          floatingLabelBehavior: FloatingLabelBehavior.always,
        ),
        onChanged: (text) {
          photo.draft[key] = text;
          if (gpsFields.contains(key)) {
            widget.onClearPlace();
          } else {
            widget.onChange();
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Section(
        context.tr('device'),
        trailing: TextButton(
          onPressed: !photo.dirty
              ? null
              : () {
                  photo.reset();
                  setState(() => reset++);
                  widget.onClearPlace();
                },
          child: Text(context.tr('reset')),
        ),
      ),
      Text(
        context.tr('editHint'),
        style: TextStyle(color: context.subtle, fontSize: 12.5, height: 1.5),
      ),
      field('camMake'),
      field('camModel'),
      field('lenMake'),
      field('lenModel'),
      const SizedBox(height: 16),
      Section(context.tr('exposure')),
      Row(
        spacing: 10,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: field('fNum', hint: '2.8')),
          Expanded(
            child: field('exposureTime', hint: '1/250', unit: 's'),
          ),
        ],
      ),
      Row(
        spacing: 10,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: field('iso', hint: '100')),
          Expanded(child: field('focal', unit: 'mm')),
        ],
      ),
      field('focal35', unit: 'mm'),
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: CaptureTimeField(
          key: ValueKey((reset, 'captureTime')),
          photo: photo,
          onChange: widget.onChange,
        ),
      ),
      const SizedBox(height: 16),
      Section(
        context.tr('gps'),
        trailing: TextButton(
          onPressed: () {
            for (final key in gpsFields) {
              photo.draft[key] = '';
            }
            setState(() => reset++);
            widget.onClearPlace();
          },
          child: Text(context.tr('clearGps')),
        ),
      ),
      Row(
        spacing: 10,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: field('latitude', hint: '±90°')),
          Expanded(child: field('longitude', hint: '±180°')),
        ],
      ),
      field('altitude', unit: 'm'),
      if (photo.invalid == 'locationError')
        Text(
          context.tr('locationError'),
          style: TextStyle(color: context.colors.error),
        ),
    ],
  );
}
