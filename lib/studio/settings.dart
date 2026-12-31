import 'package:flutter/material.dart';
import '../i18n/strings.dart';
import 'design.dart';

class Preferences extends StatefulWidget {
  const Preferences({
    required this.language,
    required this.mode,
    required this.onSettings,
    required this.onSample,
    required this.onAbout,
    super.key,
  });
  final int language, mode;
  final void Function(int, int) onSettings;
  final VoidCallback onSample, onAbout;
  @override
  State<Preferences> createState() => _PreferencesState();
}

class _PreferencesState extends State<Preferences> {
  late int lang = widget.language;
  late int mode = widget.mode;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.tr('settings')),
    content: SingleChildScrollView(
      child: SizedBox(
        width: 350,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Section(context.tr('theme')),
            Segments(
              labels: ['system', 'light', 'dark'].map(context.tr).toList(),
              current: mode,
              onSelect: (v) {
                setState(() => mode = v);
                widget.onSettings(lang, v);
              },
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: Text(context.tr('language'))),
                DropdownButton<int>(
                  value: lang,
                  borderRadius: BorderRadius.circular(10),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  focusColor: Colors.transparent,
                  underline: const SizedBox.shrink(),
                  items: [
                    for (final (i, l) in languages.indexed)
                      DropdownMenuItem(value: i, child: Text(l.$2)),
                  ],
                  onChanged: (v) {
                    setState(() => lang = v!);
                    widget.onSettings(lang, mode);
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                border: Border.all(color: context.border),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.landscape_outlined),
                    title: Text(context.tr('restoreSample')),
                    onTap: () {
                      Navigator.pop(context);
                      widget.onSample();
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: Text(context.tr('about')),
                    onTap: widget.onAbout,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    actions: [
      FilledButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.tr('ok')),
      ),
    ],
  );
}
