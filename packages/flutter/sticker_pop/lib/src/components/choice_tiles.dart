import 'package:material_ui/material_ui.dart';

import '../foundation/sticker_surface.dart';
import '../icons/pop_icons.g.dart';
import '../tokens/pop_tokens.g.dart';

/// The shape of a choice tile: rounded squares for icons, circles for colours.
enum PopTileShape { square, round }

/// A grid of small tiles for picking one value, like an icon or a colour.
///
/// Each tile is 48 × 48 (the minimum tap target), white, with a 2 outline at
/// rest; the picked tile gets a 2.5 outline and the chip's hard shadow. Tiles
/// wrap 6 apart both ways and are never tilted. Every tile is one button
/// with a spoken label ([labelOf]) and a selected state; what it draws is
/// hidden from screen readers.
///
/// For the usual cases use [PopIconPicker] and [PopColorPicker].
class PopChoiceTiles<T> extends StatelessWidget {
  const PopChoiceTiles({
    super.key,
    required this.values,
    required this.selected,
    required this.onChanged,
    required this.labelOf,
    required this.contentOf,
    this.fillOf,
    this.shape = PopTileShape.square,
    this.semanticLabel,
  });

  final List<T> values;
  final T? selected;
  final ValueChanged<T> onChanged;

  /// The words a screen reader says for a tile, like "Paw" or "Mint".
  final String Function(T value) labelOf;

  /// What a tile shows: an icon, or a tick on a picked colour.
  final Widget Function(T value, bool selected) contentOf;

  /// The tile's fill. Defaults to white.
  final Color Function(T value, bool selected)? fillOf;

  final PopTileShape shape;

  /// A name for the whole group, like "Icon" or "Colour".
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: semanticLabel,
      explicitChildNodes: true,
      child: Wrap(
        spacing: PopSpace.choiceGap,
        runSpacing: PopSpace.choiceGap,
        children: <Widget>[
          for (final value in values)
            _ChoiceTile(
              key: ValueKey<Object?>(value),
              label: labelOf(value),
              selected: value == selected,
              shape: shape,
              fill: fillOf?.call(value, value == selected) ?? PopColors.white,
              onTap: () => onChanged(value),
              child: contentOf(value, value == selected),
            ),
        ],
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    super.key,
    required this.label,
    required this.selected,
    required this.shape,
    required this.fill,
    required this.onTap,
    required this.child,
  });

  final String label;
  final bool selected;
  final PopTileShape shape;
  final Color fill;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final round = shape == PopTileShape.round;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: PopMotion.toggle,
          width: PopSize.choiceTile,
          height: PopSize.choiceTile,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            shape: round ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: round ? null : BorderRadius.circular(PopRadius.choiceTile),
            border: popOutline(selected ? PopBorder.regular : PopBorder.thin),
            boxShadow: selected ? popHardShadow(PopShadow.chip) : const <BoxShadow>[],
          ),
          child: child,
        ),
      ),
    );
  }
}

/// An icon picker: [PopChoiceTiles] showing icons from the picker set
/// ([PopIcons.pickerSet]) or any list of [PopIcons] names. The picked tile
/// fills with [color] (pass the colour chosen alongside, so the preview
/// matches); the others stay white. Values are icon names, like `paw`.
class PopIconPicker extends StatelessWidget {
  const PopIconPicker({
    super.key,
    required this.selected,
    required this.onChanged,
    this.icons = PopIcons.pickerSet,
    this.color = PopColors.yellow,
    this.semanticLabel = 'Icon',
  });

  final String? selected;
  final ValueChanged<String> onChanged;
  final List<String> icons;
  final Color color;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return PopChoiceTiles<String>(
      values: icons,
      selected: selected,
      onChanged: onChanged,
      semanticLabel: semanticLabel,
      labelOf: (name) => PopIcons.labelOf(name) ?? name.replaceAll('_', ' '),
      fillOf: (_, picked) => picked ? color : PopColors.white,
      contentOf: (name, _) => Icon(PopIcons.byName(name), size: PopSize.iconChoice, color: PopColors.ink),
    );
  }
}

/// One colour a [PopColorPicker] offers: a stable [name] to store, the words a
/// screen reader says, and the colour.
@immutable
class PopColorChoice {
  const PopColorChoice(this.name, this.label, this.color);

  final String name;
  final String label;
  final Color color;

  /// The six brights, in the spec's order.
  static const List<PopColorChoice> brights = <PopColorChoice>[
    PopColorChoice('yellow', 'Yellow', PopColors.yellow),
    PopColorChoice('pink', 'Pink', PopColors.pink),
    PopColorChoice('blue', 'Blue', PopColors.blue),
    PopColorChoice('mint', 'Mint', PopColors.mint),
    PopColorChoice('lilac', 'Lilac', PopColors.lilac),
    PopColorChoice('orange', 'Orange', PopColors.orange),
  ];
}

/// A colour picker: round [PopChoiceTiles] filled with each colour. The
/// picked one shows an ink tick, so the choice never rests on colour alone.
/// Values are the colours' names (`mint`).
class PopColorPicker extends StatelessWidget {
  const PopColorPicker({
    super.key,
    required this.selected,
    required this.onChanged,
    this.colors = PopColorChoice.brights,
    this.semanticLabel = 'Colour',
  });

  final String? selected;
  final ValueChanged<String> onChanged;
  final List<PopColorChoice> colors;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final byName = <String, PopColorChoice>{for (final c in colors) c.name: c};
    return PopChoiceTiles<String>(
      values: <String>[for (final c in colors) c.name],
      selected: selected,
      onChanged: onChanged,
      semanticLabel: semanticLabel,
      shape: PopTileShape.round,
      labelOf: (name) => byName[name]!.label,
      fillOf: (name, _) => byName[name]!.color,
      contentOf: (_, picked) => picked ? const Icon(PopIcons.check, size: PopSize.iconChoice, color: PopColors.ink) : const SizedBox.shrink(),
    );
  }
}
