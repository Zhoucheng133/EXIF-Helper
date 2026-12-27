import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../i18n/strings.dart';
import 'design.dart';

class Preferences extends StatefulWidget {
  const Preferences({
    required this.language,
    required this.mode,
    required this.onSettings,
    required this.onSample,
    super.key,
  });
  final int language, mode;
  final void Function(int, int) onSettings;
  final VoidCallback onSample;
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
            const Divider(height: 25),
            ListTile(
              leading: const Icon(Icons.landscape_outlined),
              title: Text(context.tr('restoreSample')),
              onTap: () {
                Navigator.pop(context);
                widget.onSample();
              },
            ),
            ListTile(
              leading: const Icon(Icons.code_rounded),
              title: Text(context.tr('source')),
              onTap: () => launchUrl(
                Uri.parse('https://github.com/Zhoucheng133/EXIF-Helper'),
                mode: LaunchMode.externalApplication,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(context.tr('about')),
              onTap: () async {
                final info = await PackageInfo.fromPlatform();
                if (context.mounted) {
                  showAboutDialog(
                    context: context,
                    applicationVersion: info.version,
                    applicationIcon: Image.asset('assets/icon.png', width: 52),
                  );
                }
              },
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
