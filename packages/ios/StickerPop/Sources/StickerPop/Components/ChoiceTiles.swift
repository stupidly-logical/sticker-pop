import SwiftUI

/// The shape of a choice tile: rounded squares for icons, circles for colours.
public enum PopTileShape: Sendable { case square, round }

/// A grid of small tiles for picking one value, like an icon or a colour.
///
/// Each tile is 48 × 48 (the minimum tap target), white, with a 2 outline at
/// rest; the picked tile gets a 2.5 outline and the chip's hard shadow. Tiles
/// wrap 6 apart both ways and are never tilted. Every tile is one button
/// with a spoken label and a selected state; what it draws is hidden from
/// VoiceOver.
///
/// For the usual cases use `PopIconPicker` and `PopColorPicker`.
public struct PopChoiceTiles<Value: Hashable, Content: View>: View {
    let values: [Value]
    @Binding var selection: Value?
    let label: (Value) -> String
    var shape: PopTileShape
    var fill: (Value, Bool) -> Color
    let content: (Value, Bool) -> Content

    public init(_ values: [Value], selection: Binding<Value?>, shape: PopTileShape = .square,
                label: @escaping (Value) -> String,
                fill: @escaping (Value, Bool) -> Color = { _, _ in PopColors.white },
                @ViewBuilder content: @escaping (Value, Bool) -> Content) {
        self.values = values
        self._selection = selection
        self.label = label
        self.shape = shape
        self.fill = fill
        self.content = content
    }

    public var body: some View {
        PopWrap(spacing: PopSpace.choiceGap, runSpacing: PopSpace.choiceGap) {
            ForEach(values, id: \.self) { value in
                let picked = value == selection
                Button { selection = value } label: {
                    if shape == .round {
                        tile(Circle(), value: value, picked: picked)
                    } else {
                        tile(RoundedRectangle(cornerRadius: PopRadius.choiceTile, style: .continuous), value: value, picked: picked)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(label(value))
                .accessibilityAddTraits(picked ? [.isButton, .isSelected] : .isButton)
            }
        }
    }

    private func tile<S: InsettableShape>(_ tileShape: S, value: Value, picked: Bool) -> some View {
        // Color.clear keeps the tile when the content is empty (an unpicked
        // colour); without it SwiftUI drops the tile and its fill entirely.
        ZStack { Color.clear; content(value, picked) }
            .frame(width: PopSize.choiceTile, height: PopSize.choiceTile)
            .background(tileShape.fill(fill(value, picked)))
            .overlay(tileShape.strokeBorder(PopColors.ink, lineWidth: picked ? PopBorder.regular : PopBorder.thin))
            .background(tileShape.fill(PopColors.ink).offset(x: PopShadow.chip, y: PopShadow.chip).opacity(picked ? 1 : 0))
            .contentShape(tileShape)
            .animation(.easeOut(duration: PopMotion.toggle), value: picked)
    }
}

/// An icon picker: `PopChoiceTiles` showing icons from the picker set
/// (`PopIcon.pickerSet`) or any list of icon names. The picked tile fills with
/// `color` (pass the colour chosen alongside, so the preview matches); the
/// others stay white. Values are icon names, like `paw`.
public struct PopIconPicker: View {
    @Binding var selection: String?
    var icons: [String]
    var color: Color
    var label: String

    public init(selection: Binding<String?>, icons: [String] = PopIcon.pickerSet, color: Color = PopColors.yellow, label: String = "Icon") {
        self._selection = selection
        self.icons = icons
        self.color = color
        self.label = label
    }

    public var body: some View {
        PopChoiceTiles(icons, selection: $selection,
                       label: { PopIcon.labelOf($0) ?? $0.replacingOccurrences(of: "_", with: " ") },
                       fill: { _, picked in picked ? color : PopColors.white }) { name, _ in
            if let icon = PopIcon.byName(name) { PopIconView(icon, size: PopSize.iconChoice) }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
    }
}

/// One colour a `PopColorPicker` offers: a stable `name` to store, the words
/// VoiceOver says, and the colour.
public struct PopColorChoice: Hashable, Sendable {
    public let name: String
    public let label: String
    public let color: Color

    public init(_ name: String, _ label: String, _ color: Color) {
        self.name = name
        self.label = label
        self.color = color
    }

    /// The six brights, in the spec's order.
    public static let brights: [PopColorChoice] = [
        PopColorChoice("yellow", "Yellow", PopColors.yellow),
        PopColorChoice("pink", "Pink", PopColors.pink),
        PopColorChoice("blue", "Blue", PopColors.blue),
        PopColorChoice("mint", "Mint", PopColors.mint),
        PopColorChoice("lilac", "Lilac", PopColors.lilac),
        PopColorChoice("orange", "Orange", PopColors.orange),
    ]
}

/// A colour picker: round `PopChoiceTiles` filled with each colour. The
/// picked one shows an ink tick, so the choice never rests on colour alone.
/// Values are the colours' names (`mint`).
public struct PopColorPicker: View {
    @Binding var selection: String?
    var colors: [PopColorChoice]
    var label: String

    public init(selection: Binding<String?>, colors: [PopColorChoice] = PopColorChoice.brights, label: String = "Colour") {
        self._selection = selection
        self.colors = colors
        self.label = label
    }

    public var body: some View {
        let byName = Dictionary(uniqueKeysWithValues: colors.map { ($0.name, $0) })
        PopChoiceTiles(colors.map(\.name), selection: $selection, shape: .round,
                       label: { byName[$0]?.label ?? $0 },
                       fill: { name, _ in byName[name]?.color ?? PopColors.white }) { _, picked in
            if picked { PopIconView(.check, size: PopSize.iconChoice) }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
    }
}
