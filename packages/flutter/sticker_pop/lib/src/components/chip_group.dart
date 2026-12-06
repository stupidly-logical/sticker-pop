import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../icons/pop_icons.g.dart';
import '../theme/pop_text.dart';
import '../tokens/pop_tokens.g.dart';
import 'selection.dart';

/// Which chips a folded [PopChipGroup] shows: indexes into the values, in
/// the order to show them, and how many are hidden behind "More (N)".
@immutable
class PopChipFold {
  const PopChipFold(this.shown, this.hidden);

  final List<int> shown;
  final int hidden;
}

/// The folding rule every platform shares. Given each chip's width (in
/// order), the width of a "More (N)" chip for a given N, and the space
/// available, it shows as many chips as fit in [maxRows] rows together with
/// "More (N)", at most [maxClosed]. When every chip fits (and there are no
/// more than [maxClosed]), nothing is hidden and there is no "More". The
/// picked chip is always shown: if it isn't among the first ones, it takes
/// the last shown place. Rows wrap like `Wrap` with [spacing] between chips.
PopChipFold popFoldChips({
  required List<double> widths,
  required double Function(int hidden) moreWidth,
  required double maxWidth,
  int? selectedIndex,
  double spacing = PopSpace.sm,
  int maxRows = 2,
  int maxClosed = 8,
}) {
  final n = widths.length;
  bool fits(List<double> ws) {
    var rows = 0;
    var x = 0.0;
    for (final raw in ws) {
      final w = math.min(raw, maxWidth);
      if (rows == 0 || x + spacing + w > maxWidth) {
        rows++;
        x = w;
      } else {
        x += spacing + w;
      }
    }
    return rows <= maxRows;
  }

  if (n <= maxClosed && fits(widths)) return PopChipFold(<int>[for (var i = 0; i < n; i++) i], 0);
  for (var c = math.min(maxClosed, n - 1); c >= 0; c--) {
    final shown = <int>[for (var i = 0; i < c; i++) i];
    final s = selectedIndex;
    if (s != null && s >= c && c > 0) shown[c - 1] = s;
    if (fits(<double>[for (final i in shown) widths[i], moreWidth(n - c)])) return PopChipFold(shown, n - c);
  }
  return PopChipFold(const <int>[], n);
}

/// The width [PopChip] takes for [label], so a [PopChipGroup] can fold
/// before building: the 2.5 outline and 14 padding each side, the optional
/// 16 icon and 6 gap, and the label in its bold selected style (a chip
/// always makes room for that).
@visibleForTesting
double popChipWidth(String label, {required bool hasIcon, TextScaler textScaler = TextScaler.noScaling}) {
  final painter = TextPainter(
    text: TextSpan(text: label, style: popTextOf(PopTextSpecs.chipSelected)),
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return (2 * 14 + 2 * PopBorder.regular + (hasIcon ? PopSize.iconChip + 6 : 0) + width).ceilToDouble();
}

/// A group of choice chips that starts folded: as many chips as fit in two
/// rows (eight at most) and a "More (N)" chip saying how many are hidden.
/// "More" opens every chip, in the same order, then "Fewer" (and an optional
/// [trailing] action chip before it, like "New"). The picked chip is always
/// visible: closed, it takes the last place if it isn't among the first.
/// The order is the app's (for example, most used first); picking a chip
/// never reorders anything, so nothing jumps under the finger.
class PopChipGroup<T> extends StatefulWidget {
  const PopChipGroup({
    super.key,
    required this.values,
    required this.selected,
    required this.onSelected,
    required this.labelOf,
    this.iconOf,
    this.colorOf,
    this.trailing,
    this.maxRows = 2,
    this.maxClosed = 8,
    this.moreLabel = _defaultMore,
    this.fewerLabel = 'Fewer',
  });

  final List<T> values;
  final T? selected;
  final ValueChanged<T> onSelected;
  final String Function(T value) labelOf;

  /// An optional 16 icon for each chip.
  final IconData? Function(T value)? iconOf;

  /// The fill of a chip when it's picked. Defaults to yellow.
  final Color Function(T value)? colorOf;

  /// An action chip shown when open, before "Fewer" (like "New").
  final Widget? trailing;

  final int maxRows;
  final int maxClosed;

  /// "More (N)"; apps may translate it.
  final String Function(int hidden) moreLabel;
  final String fewerLabel;

  static String _defaultMore(int hidden) => 'More ($hidden)';

  @override
  State<PopChipGroup<T>> createState() => _PopChipGroupState<T>();
}

class _PopChipGroupState<T> extends State<PopChipGroup<T>> {
  bool _open = false;

  Widget _chip(T value) => PopChip(
        label: widget.labelOf(value),
        selected: value == widget.selected,
        icon: widget.iconOf?.call(value),
        color: widget.colorOf?.call(value) ?? PopColors.yellow,
        onTap: () => widget.onSelected(value),
      );

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final values = widget.values;
        final widths = <double>[
          for (final v in values) popChipWidth(widget.labelOf(v), hasIcon: widget.iconOf?.call(v) != null, textScaler: scaler),
        ];
        final index = widget.selected == null ? -1 : values.indexOf(widget.selected as T);
        final fold = popFoldChips(
          widths: widths,
          moreWidth: (n) => popChipWidth(widget.moreLabel(n), hasIcon: true, textScaler: scaler),
          maxWidth: constraints.maxWidth,
          selectedIndex: index < 0 ? null : index,
          maxRows: widget.maxRows,
          maxClosed: widget.maxClosed,
        );
        final folding = fold.hidden > 0;
        final children = <Widget>[
          if (!folding || _open) ...<Widget>[for (final v in values) _chip(v)] else ...<Widget>[for (final i in fold.shown) _chip(values[i])],
          if (folding && !_open)
            PopChip(
              key: const ValueKey<String>('pop-chip-group-more'),
              label: widget.moreLabel(fold.hidden),
              selected: false,
              icon: PopIcons.expandMore,
              onTap: () => setState(() => _open = true),
            ),
          if (_open && folding) ...<Widget>[
            if (widget.trailing != null) widget.trailing!,
            PopChip(
              key: const ValueKey<String>('pop-chip-group-fewer'),
              label: widget.fewerLabel,
              selected: false,
              icon: PopIcons.expandLess,
              onTap: () => setState(() => _open = false),
            ),
          ] else if (!folding && widget.trailing != null)
            widget.trailing!,
        ];
        return Wrap(spacing: PopSpace.sm, runSpacing: PopSpace.sm, children: children);
      },
    );
  }
}
