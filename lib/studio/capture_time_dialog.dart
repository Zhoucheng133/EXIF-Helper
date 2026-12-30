import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../i18n/strings.dart';
import 'design.dart';

String _twoDigits(int value) => value.toString().padLeft(2, '0');

enum _CalendarPanel { days, months, years }

class CaptureTimeDialog extends StatefulWidget {
  const CaptureTimeDialog({super.key, required this.initialValue});

  final String initialValue;

  @override
  State<CaptureTimeDialog> createState() => _CaptureTimeDialogState();
}

class _CaptureTimeDialogState extends State<CaptureTimeDialog> {
  late DateTime day;
  late final List<FixedExtentScrollController> clock;
  var panel = _CalendarPanel.days;

  @override
  void initState() {
    super.initState();
    // Keep EXIF wall-clock values independent of the device's time zone and DST.
    final now = DateTime.now();
    final parts = widget.initialValue.trim().split(' ');
    final date = DateTime.tryParse('${parts.first}T00:00:00Z');
    day =
        date != null &&
            date.year >= 1 &&
            date.year <= 9999 &&
            date.toIso8601String().startsWith('${parts.first}T')
        ? date
        : DateTime.utc(now.year, now.month, now.day);
    final time = parts.length == 2 ? parts.last.split(':') : <String>[];
    clock = List.generate(3, (i) {
      final value = i < time.length ? int.tryParse(time[i]) : null;
      final valid = value != null && value >= 0 && value < _limit(i);
      return FixedExtentScrollController(initialItem: valid ? value : 0);
    });
  }

  @override
  void dispose() {
    for (final field in clock) {
      field.dispose();
    }
    super.dispose();
  }

  int _limit(int index) => index == 0 ? 24 : 60;

  void _setMonth(int year, int month) {
    final last = DateTime.utc(year, month + 1, 0);
    setState(() {
      day = DateTime.utc(year, month, day.day.clamp(1, last.day));
      panel = _CalendarPanel.days;
    });
  }

  void _confirm() {
    final date = day.toIso8601String().substring(0, 10);
    final time = clock.indexed
        .map((entry) => _twoDigits(entry.$2.selectedItem % _limit(entry.$1)))
        .join(':');
    Navigator.pop(context, '$date $time');
  }

  @override
  Widget build(BuildContext context) {
    final t = MaterialLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final shortMonth = DateFormat('LLL', locale.toString());
    return Dialog(
      backgroundColor: context.colors.surface,
      insetPadding: const EdgeInsets.all(12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SizedBox(
        width: 368,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(
                    Icons.calendar_month_rounded,
                    color: context.colors.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      context.tr('captureTime'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 48,
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          _selector(
                            _CalendarPanel.years,
                            DateFormat.y(locale.toString()).format(day),
                          ),
                          const SizedBox(width: 5),
                          _selector(
                            _CalendarPanel.months,
                            shortMonth.format(day),
                          ),
                        ],
                      ),
                    ),
                    Visibility(
                      maintainSize: true,
                      maintainState: true,
                      maintainAnimation: true,
                      visible: panel == _CalendarPanel.days,
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: t.previousMonthTooltip,
                            onPressed: day.year == 1 && day.month == 1
                                ? null
                                : () => _setMonth(day.year, day.month - 1),
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          IconButton(
                            tooltip: t.nextMonthTooltip,
                            onPressed: day.year == 9999 && day.month == 12
                                ? null
                                : () => _setMonth(day.year, day.month + 1),
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 244,
                child: switch (panel) {
                  _CalendarPanel.days => _calendar(t),
                  _CalendarPanel.months => _months(
                    locale.languageCode == 'zh'
                        ? shortMonth
                        : DateFormat('LLLL', locale.toString()),
                  ),
                  _CalendarPanel.years => _YearGrid(
                    year: day.year,
                    onSelected: (year) => _setMonth(year, day.month),
                  ),
                },
              ),
              const Divider(height: 18),
              _clockWheels(t),
              const SizedBox(height: 12),
              OverflowBar(
                alignment: MainAxisAlignment.end,
                spacing: 12,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(context.tr('cancel')),
                  ),
                  FilledButton(
                    onPressed: _confirm,
                    child: Text(context.tr('ok')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _selector(_CalendarPanel target, String text) {
    final active = panel == target;
    return Flexible(
      child: TextButton(
        style: TextButton.styleFrom(
          visualDensity: VisualDensity.standard,
          minimumSize: const Size(40, 40),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          backgroundColor: active ? context.tint : null,
        ),
        onPressed: () =>
            setState(() => panel = active ? _CalendarPanel.days : target),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  text,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            Icon(
              active ? Icons.expand_less_rounded : Icons.expand_more_rounded,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _months(DateFormat format) => Column(
    children: [
      for (var row = 0; row < 4; row++)
        Expanded(
          child: Row(
            spacing: 12,
            children: [
              for (var i = 1; i <= 3; i++)
                Expanded(child: _monthButton(row * 3 + i, format)),
            ],
          ),
        ),
    ],
  );

  Widget _monthButton(int month, DateFormat format) => TextButton(
    onPressed: () => _setMonth(day.year, month),
    style: TextButton.styleFrom(
      visualDensity: VisualDensity.standard,
      minimumSize: const Size(40, 44),
      backgroundColor: month == day.month ? context.tint : null,
      padding: const EdgeInsets.symmetric(horizontal: 4),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(format.format(DateTime.utc(day.year, month))),
    ),
  );

  Widget _calendar(MaterialLocalizations t) {
    final start = t.firstDayOfWeekIndex;
    final offset = (DateTime.utc(day.year, day.month).weekday - start) % 7;
    final count = DateTime.utc(day.year, day.month + 1, 0).day;
    final now = DateTime.now();
    return Column(
      children: [
        SizedBox(
          height: 28,
          child: Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Center(
                    child: Text(
                      t.narrowWeekdays[(start + i) % 7],
                      style: TextStyle(color: context.subtle, fontSize: 12),
                    ),
                  ),
                ),
            ],
          ),
        ),
        for (var row = 0; row < 6; row++)
          SizedBox(
            height: 36,
            child: Row(
              children: [
                for (var i = 1; i <= 7; i++)
                  Expanded(child: _cell(row * 7 + i - offset, count, now, t)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _cell(int number, int count, DateTime now, MaterialLocalizations t) {
    if (number < 1 || number > count) return const SizedBox.shrink();
    final date = DateTime.utc(day.year, day.month, number);
    final selected = number == day.day;
    final today =
        now.year == day.year && now.month == day.month && now.day == number;
    return Semantics(
      selected: selected,
      label: t.formatFullDate(date),
      child: Center(
        child: SizedBox.square(
          dimension: 36,
          child: TextButton(
            onPressed: () => setState(() => day = date),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              shape: const CircleBorder(),
              backgroundColor: selected ? context.colors.primary : null,
              foregroundColor: selected
                  ? context.colors.onPrimary
                  : context.colors.onSurface,
              side: today && !selected
                  ? BorderSide(color: context.colors.primary)
                  : null,
            ),
            child: ExcludeSemantics(child: Text('$number')),
          ),
        ),
      ),
    );
  }

  Widget _clockWheels(MaterialLocalizations t) {
    final labels = [
      t.timePickerHourLabel,
      t.timePickerMinuteLabel,
      context.tr('second'),
    ];
    const extent = 36.0;
    return Column(
      children: [
        Row(
          children: [
            for (final label in labels)
              Expanded(
                child: Center(
                  child: Text(
                    label,
                    style: TextStyle(color: context.subtle, fontSize: 12),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: extent * 3,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                height: extent,
                decoration: BoxDecoration(
                  color: context.tint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (var i = 0; i < 2; i++)
                      Text(
                        ':',
                        style: TextStyle(
                          fontSize: 18,
                          color: context.colors.primary,
                        ),
                      ),
                  ],
                ),
              ),
              ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  scrollbars: false,
                  dragDevices: {
                    ...ScrollConfiguration.of(context).dragDevices,
                    PointerDeviceKind.mouse,
                  },
                ),
                child: Row(
                  children: [
                    for (final (i, label) in labels.indexed)
                      Expanded(child: _wheel(i, label, extent)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _wheel(int index, String label, double extent) {
    final controller = clock[index];
    return Semantics(
      label: label,
      child: ListWheelScrollView.useDelegate(
        key: ValueKey('clock-$index'),
        controller: controller,
        itemExtent: extent,
        physics: const FixedExtentScrollPhysics(),
        diameterRatio: 2.4,
        useMagnifier: true,
        magnification: 1.12,
        overAndUnderCenterOpacity: .38,
        childDelegate: ListWheelChildBuilderDelegate(
          builder: (context, item) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (MediaQuery.disableAnimationsOf(context)) {
                controller.jumpToItem(item);
              } else {
                controller.animateToItem(
                  item,
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOutCubic,
                );
              }
            },
            child: Center(
              child: Text(
                _twoDigits(item % _limit(index)),
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _YearGrid extends StatefulWidget {
  const _YearGrid({required this.year, required this.onSelected});
  final int year;
  final ValueChanged<int> onSelected;

  @override
  State<_YearGrid> createState() => _YearGridState();
}

class _YearGridState extends State<_YearGrid> {
  late final scroll = ScrollController(
    initialScrollOffset: (((widget.year - 1) ~/ 4 - 2) * 44.0).clamp(
      0.0,
      double.infinity,
    ),
  );

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GridView.builder(
    controller: scroll,
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 4,
      mainAxisExtent: 44,
    ),
    itemCount: 9999,
    itemBuilder: (context, i) => TextButton(
      onPressed: () => widget.onSelected(i + 1),
      style: TextButton.styleFrom(
        backgroundColor: i + 1 == widget.year ? context.tint : null,
      ),
      child: Text('${i + 1}'),
    ),
  );
}
