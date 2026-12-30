import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../i18n/strings.dart';
import 'capture_time_dialog.dart';
import 'photo.dart';

class CaptureTimeField extends StatefulWidget {
  const CaptureTimeField({
    super.key,
    required this.photo,
    required this.onChange,
  });

  final Photo photo;
  final VoidCallback onChange;

  @override
  State<CaptureTimeField> createState() => _CaptureTimeFieldState();
}

class _CaptureTimeFieldState extends State<CaptureTimeField> {
  late final _controller = TextEditingController(
    text: widget.photo.value('captureTime'),
  );
  final _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _change(String text) {
    widget.photo.draft['captureTime'] = text;
    widget.onChange();
  }

  Future<void> _pick() async {
    _focus.unfocus();
    final result = await showDialog<String>(
      context: context,
      builder: (_) => CaptureTimeDialog(initialValue: _controller.text),
    );
    if (!mounted || result == null) return;
    _controller.text = result;
    _change(result);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _focus,
      builder: (context, _) {
        final invalid =
            widget.photo.changed('captureTime') &&
            !widget.photo.valid('captureTime') &&
            (!_focus.hasFocus || _controller.text.length >= 19);
        return TextFormField(
          controller: _controller,
          focusNode: _focus,
          textInputAction: TextInputAction.next,
          keyboardType: TextInputType.number,
          inputFormatters: [TextInputFormatter.withFunction(_formatTimestamp)],
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            labelText: context.tr('captureTime'),
            hintText: 'YYYY-MM-DD HH:mm:ss',
            errorText: invalid
                ? "${context.tr('invalid')} · YYYY-MM-DD HH:mm:ss"
                : null,
            errorMaxLines: 2,
            floatingLabelBehavior: FloatingLabelBehavior.always,
            suffixIcon: IconButton(
              tooltip: context.tr('captureTime'),
              onPressed: _pick,
              icon: const Icon(Icons.calendar_month_rounded, size: 20),
            ),
          ),
          onChanged: _change,
        );
      },
    );
  }
}

// Insert separators only when appending digits. Editing the middle of a date
// must not shift later digits into a different month, day or time component.
TextEditingValue _formatTimestamp(TextEditingValue old, TextEditingValue next) {
  if (!next.composing.isCollapsed ||
      !next.selection.isCollapsed ||
      next.selection.end != next.text.length) {
    return next;
  }
  final text = next.text;
  if (text.isEmpty || old.text.startsWith(text)) return next;
  final compact = RegExp(r'^\d{1,14}$').hasMatch(text);
  final timestamp = RegExp(
    r'^\d{4}[-:/]\d{2}[-:/]\d{2}[ T]\d{2}:\d{2}:\d{2}$',
  ).hasMatch(text);
  final appending =
      text.length == old.text.length + 1 &&
      text.startsWith(old.text) &&
      RegExp(r'\d$').hasMatch(text);
  if (!compact && !timestamp && !appending) return next;

  const separators = {4: '-', 6: '-', 8: ' ', 10: ':', 12: ':'};
  final digits = text.replaceAll(RegExp(r'[-:/ T]'), '');
  if (!RegExp(r'^\d{1,14}$').hasMatch(digits)) return next;
  final result = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    result.write(separators[i] ?? '');
    result.write(digits[i]);
  }
  final formatted = result.toString();
  if (formatted == text ||
      (!timestamp && !formatted.startsWith(old.text) && !compact)) {
    return next;
  }
  return TextEditingValue(
    text: formatted,
    selection: TextSelection.collapsed(offset: formatted.length),
  );
}
