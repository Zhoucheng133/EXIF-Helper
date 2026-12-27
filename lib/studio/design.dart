import 'package:flutter/material.dart';

extension ColorsOfStudio on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  bool get night => colors.brightness == Brightness.dark;
  Color get canvas => night ? const Color(0xff15161a) : const Color(0xfff2f3f7);
  Color get subtle => night ? const Color(0xffb1b4c1) : const Color(0xff696e80);
  Color get tint => night ? const Color(0xff343452) : const Color(0xffeeefff);
  Color get border => night ? const Color(0xff383941) : const Color(0xffe3e5ec);
}

ThemeData studioTheme(Brightness brightness) {
  final night = brightness == Brightness.dark;
  final colors = ColorScheme.fromSeed(
    seedColor: const Color(0xff5b5ce7),
    brightness: brightness,
    primary: night ? const Color(0xffb5b8ff) : const Color(0xff5557d9),
    surface: night ? const Color(0xff202127) : Colors.white,
    onSurface: night ? const Color(0xfffafaff) : const Color(0xff222433),
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
  return ThemeData(
    brightness: brightness,
    colorScheme: colors,
    scaffoldBackgroundColor: colors.surface,
    fontFamily: 'PuHui',
    iconTheme: IconThemeData(color: colors.onSurface, size: 20),
    splashFactory: InkSparkle.splashFactory,
    listTileTheme: const ListTileThemeData(
      mouseCursor: WidgetStatePropertyAll(SystemMouseCursors.basic),
      contentPadding: EdgeInsets.symmetric(horizontal: 12),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xff595be3),
        foregroundColor: Colors.white,
        minimumSize: const Size(40, 42),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        shape: shape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(44, 42),
        shape: shape,
        foregroundColor: colors.onSurface,
        side: BorderSide(
          color: night ? Colors.white24 : const Color(0xffd8dbe5),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(30, 36),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        textStyle: const TextStyle(fontSize: 13, fontFamily: 'PuHui'),
        shape: shape,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: night ? const Color(0xff2a2b31) : const Color(0xfff6f7fa),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: BorderSide(color: colors.primary),
      ),
    ),
    dividerTheme: DividerThemeData(
      space: 1,
      thickness: 1,
      color: night ? Colors.white12 : const Color(0xffe9eaf0),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: shape,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
  );
}

class Section extends StatelessWidget {
  const Section(this.title, {this.trailing, super.key});
  final String title;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 38),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

class Segments extends StatelessWidget {
  const Segments({
    required this.labels,
    required this.current,
    required this.onSelect,
    this.swatches = false,
    super.key,
  });
  final List<String> labels;
  final int current;
  final ValueChanged<int> onSelect;
  final bool swatches;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: context.canvas,
      borderRadius: BorderRadius.circular(11),
    ),
    child: Row(
      children: [
        for (int i = 0; i < labels.length; i++)
          Expanded(
            child: Semantics(
              selected: i == current,
              button: true,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                decoration: BoxDecoration(
                  color: i == current ? context.colors.surface : null,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: i == current
                      ? const [
                          BoxShadow(
                            color: Color(0x13000000),
                            blurRadius: 5,
                            offset: Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => onSelect(i),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 4,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (swatches) ...[
                            Container(
                              width: 15,
                              height: 15,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i == 0 ? Colors.white : Colors.black,
                                border: Border.all(color: context.border),
                              ),
                            ),
                            const SizedBox(width: 7),
                          ],
                          Flexible(
                            child: Text(
                              labels[i],
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: i == current
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: i == current
                                    ? context.colors.onSurface
                                    : context.subtle,
                              ),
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
      ],
    ),
  );
}
