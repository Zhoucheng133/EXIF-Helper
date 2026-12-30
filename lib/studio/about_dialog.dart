import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'design.dart';

Future<void> showExifAboutDialog(BuildContext context) async {
  final info = await PackageInfo.fromPlatform();
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (_) => ExifAboutDialog(
      version: info.version,
      onGitHub: () => launchUrl(
        Uri.parse('https://github.com/Zhoucheng133/EXIF-Helper'),
        mode: LaunchMode.externalApplication,
      ),
    ),
  );
}

class ExifAboutDialog extends StatelessWidget {
  const ExifAboutDialog({
    required this.version,
    required this.onGitHub,
    super.key,
  });

  final String version;
  final VoidCallback onGitHub;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final title = Theme.of(context).textTheme.titleMedium!;
    const appName = 'EXIF Helper';

    return Dialog(
      backgroundColor: colors.surface,
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SizedBox(
        width: 352,
        child: SingleChildScrollView(
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 20),
                child: Column(
                  children: [
                    Image.asset('assets/icon.png', width: 84, height: 84),
                    const SizedBox(height: 10),
                    Text(
                      appName,
                      textAlign: TextAlign.center,
                      style: title.copyWith(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'v$version',
                      style: title.copyWith(color: colors.primary),
                    ),
                    const SizedBox(height: 24),
                    Material(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16),
                      clipBehavior: Clip.antiAlias,
                      child: ListTileTheme.merge(
                        iconColor: colors.primary,
                        titleTextStyle: title,
                        minTileHeight: 50,
                        minLeadingWidth: 20,
                        horizontalTitleGap: 12,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                        ),
                        child: Column(
                          children: [
                            ListTile(
                              leading: const Icon(Icons.code_rounded),
                              title: const Text('GitHub'),
                              trailing: const Icon(
                                Icons.open_in_new_rounded,
                                size: 17,
                              ),
                              onTap: onGitHub,
                            ),
                            Divider(
                              height: 1,
                              indent: 48,
                              color: colors.outlineVariant,
                            ),
                            ListTile(
                              leading: const Icon(Icons.description_outlined),
                              title: Text(
                                MaterialLocalizations.of(
                                  context,
                                ).licensesPageTitle,
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => showLicensePage(
                                context: context,
                                applicationName: appName,
                                applicationVersion: version,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      '© ${DateTime.now().year} 周诚  ·  MIT License',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Positioned(top: 10, right: 10, child: CloseButton()),
            ],
          ),
        ),
      ),
    );
  }
}
