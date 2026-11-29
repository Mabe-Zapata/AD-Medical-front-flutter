import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:medicalbooking_portal/core/design/tokens.dart';

const monthNames = [
  'Enero',
  'Febrero',
  'Marzo',
  'Abril',
  'Mayo',
  'Junio',
  'Julio',
  'Agosto',
  'Septiembre',
  'Octubre',
  'Noviembre',
  'Diciembre',
];

/// A date chosen from three lists, day, month and year, instead of a calendar. Each list filters as the person types
/// (`1996` narrows the years at once) and opens in a short box, so it never covers the screen.
///
/// The parent receives a date only once all three are chosen; a day that the month does not have (31 of February)
/// becomes the last day of that month, and a date outside [firstDate]..[lastDate] is moved to the nearest bound. With
/// [optional], a clear button empties the field and reports null.
class DateListsField extends StatefulWidget {
  const DateListsField({
    super.key,
    required this.value,
    required this.onChanged,
    required this.firstDate,
    required this.lastDate,
    this.label,
    this.errorText,
    this.optional = false,
    this.fieldKey,
  });

  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final DateTime firstDate;
  final DateTime lastDate;

  /// Shown above the three lists, for example "Desde".
  final String? label;
  final String? errorText;
  final bool optional;

  /// Put on the row of lists, so a test can find them.
  final Key? fieldKey;

  @override
  State<DateListsField> createState() => _DateListsFieldState();
}

class _DateListsFieldState extends State<DateListsField> {
  int? _day;
  int? _month;
  int? _year;

  @override
  void initState() {
    super.initState();
    _showValue(widget.value);
  }

  @override
  void didUpdateWidget(covariant DateListsField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) _showValue(widget.value);
  }

  void _showValue(DateTime? date) {
    _day = date?.day;
    _month = date?.month;
    _year = date?.year;
  }

  int _daysIn(int year, int month) => DateTime(year, month + 1, 0).day;

  void _choose({int? day, int? month, int? year}) {
    setState(() {
      _day = day ?? _day;
      _month = month ?? _month;
      _year = year ?? _year;
    });
    final y = _year, m = _month, d = _day;
    if (y == null || m == null || d == null) return;
    var date = DateTime(y, m, d > _daysIn(y, m) ? _daysIn(y, m) : d);
    if (date.isBefore(widget.firstDate)) date = widget.firstDate;
    if (date.isAfter(widget.lastDate)) date = widget.lastDate;
    setState(() => _showValue(date));
    widget.onChanged(date);
  }

  void _clear() {
    setState(() => _showValue(null));
    widget.onChanged(null);
  }

  @override
  Widget build(BuildContext context) {
    final lastDay = _year != null && _month != null ? _daysIn(_year!, _month!) : 31;
    final hasValue = _day != null || _month != null || _year != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label != null) ...[
          Text(widget.label!, style: const TextStyle(fontWeight: FontWeight.w700, color: Tokens.slate900)),
          const SizedBox(height: 6),
        ],
        Row(
          key: widget.fieldKey,
          children: [
            Expanded(
              flex: 3,
              child: _DatePart<int>(
                key: ValueKey('day-$_day-$lastDay'),
                label: 'Día',
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
                selected: _day != null && _day! <= lastDay ? _day : null,
                entries: [for (var d = 1; d <= lastDay; d++) DropdownMenuEntry(value: d, label: '$d')],
                onSelected: (value) => _choose(day: value),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 4,
              child: _DatePart<int>(
                key: ValueKey('month-$_month'),
                label: 'Mes',
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[A-Za-zÁÉÍÓÚáéíóúÑñ]'))],
                selected: _month,
                entries: [for (var m = 1; m <= 12; m++) DropdownMenuEntry(value: m, label: monthNames[m - 1])],
                onSelected: (value) => _choose(month: value),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 4,
              child: _DatePart<int>(
                key: ValueKey('year-$_year'),
                label: 'Año',
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
                selected: _year,
                entries: [
                  for (var y = widget.lastDate.year; y >= widget.firstDate.year; y--)
                    DropdownMenuEntry(value: y, label: '$y'),
                ],
                onSelected: (value) => _choose(year: value),
              ),
            ),
            if (widget.optional && hasValue)
              IconButton(
                tooltip: 'Quitar fecha',
                onPressed: _clear,
                icon: const Icon(Icons.close, size: 18),
              ),
          ],
        ),
        if (widget.errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 12),
            child: Text(widget.errorText!, style: const TextStyle(color: Tokens.danger, fontSize: 12)),
          ),
      ],
    );
  }
}

/// One of the day, month or year lists. The text it shows is kept here, so an unmatched entry (a typed `99`) is cleared
/// when the person leaves the list.
class _DatePart<T> extends StatefulWidget {
  const _DatePart({
    super.key,
    required this.label,
    required this.selected,
    required this.entries,
    required this.onSelected,
    required this.inputFormatters,
  });

  final String label;
  final List<TextInputFormatter> inputFormatters;
  final T? selected;
  final List<DropdownMenuEntry<T>> entries;
  final ValueChanged<T?> onSelected;

  @override
  State<_DatePart<T>> createState() => _DatePartState<T>();
}

class _DatePartState<T> extends State<_DatePart<T>> {
  final _text = TextEditingController();
  final _focus = FocusNode();

  String get _selectedLabel {
    for (final entry in widget.entries) {
      if (entry.value == widget.selected) return entry.label;
    }
    return '';
  }

  @override
  void initState() {
    super.initState();
    _text.text = _selectedLabel;
    _focus.addListener(_onFocusChanged);
  }

  /// Leaving the list with text that is not the chosen entry clears it back to the current choice.
  void _onFocusChanged() {
    if (_focus.hasFocus) return;
    final shown = _selectedLabel;
    if (_text.text != shown) _text.text = shown;
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChanged);
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DropdownMenu<T>(
    controller: _text,
    focusNode: _focus,
    label: Text(widget.label),
    dropdownMenuEntries: widget.entries,
    enableFilter: true,
    enableSearch: true,
    inputFormatters: widget.inputFormatters,
    requestFocusOnTap: true,
    menuHeight: 240,
    expandedInsets: EdgeInsets.zero,
    onSelected: widget.onSelected,
  );
}
