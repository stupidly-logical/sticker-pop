import SwiftUI

/// Which chips a folded `PopChipGroup` shows: indexes into the values, in
/// order, and how many are hidden behind "More (N)".
public struct PopChipFold: Equatable, Sendable {
    public let shown: [Int]
    public let hidden: Int
}

/// The folding rule every platform shares. Given each chip's width (in
/// order), the width of a "More (N)" chip for a given N, and the space
/// available, it shows as many chips as fit in `maxRows` rows together with
/// "More (N)", at most `maxClosed`. When every chip fits (and there are no
/// more than `maxClosed`), nothing is hidden and there is no "More". The
/// picked chip is always shown: if it isn't among the first ones, it takes
/// the last shown place. Rows wrap with `spacing` between chips.
public func popFoldChips(widths: [CGFloat], moreWidth: (Int) -> CGFloat, maxWidth: CGFloat,
                         selectedIndex: Int? = nil, spacing: CGFloat = PopSpace.sm,
                         maxRows: Int = 2, maxClosed: Int = 8) -> PopChipFold {
    let n = widths.count
    func fits(_ ws: [CGFloat]) -> Bool {
        var rows = 0
        var x: CGFloat = 0
        for raw in ws {
            let w = min(raw, maxWidth)
            if rows == 0 || x + spacing + w > maxWidth { rows += 1; x = w } else { x += spacing + w }
        }
        return rows <= maxRows
    }
    if n <= maxClosed && fits(widths) { return PopChipFold(shown: Array(0..<n), hidden: 0) }
    var c = min(maxClosed, n - 1)
    while c >= 0 {
        var shown = Array(0..<c)
        if let s = selectedIndex, s >= c, c > 0 { shown[c - 1] = s }
        if fits(shown.map { widths[$0] } + [moreWidth(n - c)]) { return PopChipFold(shown: shown, hidden: n - c) }
        c -= 1
    }
    return PopChipFold(shown: [], hidden: n)
}

/// A group of choice chips that starts folded: as many chips as fit in two
/// rows (eight at most) and a "More (N)" chip saying how many are hidden.
/// "More" opens every chip, in the same order, then "Fewer" (and an optional
/// trailing action chip before it, like "New"). The picked chip is always
/// visible: closed, it takes the last place if it isn't among the first. The
/// order is the app's; picking a chip never reorders anything. Chips are
/// measured as laid out, so long labels and large text fold correctly.
public struct PopChipGroup<Value: Hashable>: View {
    let values: [Value]
    @Binding var selection: Value?
    let label: (Value) -> String
    var icon: ((Value) -> PopIcon?)?
    var color: ((Value) -> Color)?
    var trailing: AnyView?
    var maxRows: Int
    var maxClosed: Int
    var moreLabel: (Int) -> String
    var fewerLabel: String

    @State private var open = false
    @State private var available: CGFloat = 0
    @State private var widths: [Int: CGFloat] = [:]
    @State private var moreWidths: [Int: CGFloat] = [:]

    public init(_ values: [Value], selection: Binding<Value?>, label: @escaping (Value) -> String,
                icon: ((Value) -> PopIcon?)? = nil, color: ((Value) -> Color)? = nil,
                maxRows: Int = 2, maxClosed: Int = 8,
                moreLabel: @escaping (Int) -> String = { "More (\($0))" }, fewerLabel: String = "Fewer") {
        self.values = values
        self._selection = selection
        self.label = label
        self.icon = icon
        self.color = color
        self.maxRows = maxRows
        self.maxClosed = maxClosed
        self.moreLabel = moreLabel
        self.fewerLabel = fewerLabel
    }

    /// Adds an action chip shown when open, before "Fewer" (like "New").
    public func trailing<T: View>(@ViewBuilder _ content: () -> T) -> PopChipGroup {
        var copy = self
        copy.trailing = AnyView(content())
        return copy
    }

    private func chip(_ v: Value) -> PopChip {
        PopChip(label(v), selected: v == selection, fill: color?(v) ?? PopColors.yellow, icon: icon?(v)) { selection = v }
    }

    private var fold: PopChipFold? {
        guard available > 0, widths.count == values.count else { return nil }
        let index = selection.flatMap { values.firstIndex(of: $0) }
        return popFoldChips(widths: values.indices.map { widths[$0] ?? 0 },
                            moreWidth: { moreWidths[$0] ?? 0 }, maxWidth: available,
                            selectedIndex: index, maxRows: maxRows, maxClosed: maxClosed)
    }

    public var body: some View {
        let fold = self.fold
        let folding = (fold?.hidden ?? 0) > 0
        PopWrap(spacing: PopSpace.sm, runSpacing: PopSpace.sm) {
            if let fold, folding, !open {
                ForEach(fold.shown, id: \.self) { chip(values[$0]) }
                PopChip(moreLabel(fold.hidden), selected: false, icon: .expandMore) { open = true }
            } else {
                ForEach(values.indices, id: \.self) { chip(values[$0]) }
                if let trailing, open || !folding { trailing }
                if folding && open {
                    PopChip(fewerLabel, selected: false, icon: .expandLess) { open = false }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(GeometryReader { g in Color.clear.preference(key: PopAvailableWidthKey.self, value: g.size.width) })
        .background(measuring)
        .onPreferenceChange(PopAvailableWidthKey.self) { available = $0 }
        .onPreferenceChange(PopChipWidthsKey.self) { widths = $0 }
        .onPreferenceChange(PopMoreWidthsKey.self) { moreWidths = $0 }
        .accessibilityElement(children: .contain)
    }

    /// Hidden copies of every chip and of "More (N)" for each N, laid out at
    /// their natural width to measure them.
    private var measuring: some View {
        ZStack {
            ForEach(values.indices, id: \.self) { i in
                chip(values[i]).fixedSize()
                    .background(GeometryReader { g in Color.clear.preference(key: PopChipWidthsKey.self, value: [i: g.size.width]) })
            }
            ForEach(Array(1...max(values.count, 1)), id: \.self) { n in
                PopChip(moreLabel(n), selected: false, icon: .expandMore) {}.fixedSize()
                    .background(GeometryReader { g in Color.clear.preference(key: PopMoreWidthsKey.self, value: [n: g.size.width]) })
            }
        }
        .hidden()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct PopAvailableWidthKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

struct PopChipWidthsKey: PreferenceKey {
    static let defaultValue: [Int: CGFloat] = [:]
    static func reduce(value: inout [Int: CGFloat], nextValue: () -> [Int: CGFloat]) { value.merge(nextValue()) { $1 } }
}

struct PopMoreWidthsKey: PreferenceKey {
    static let defaultValue: [Int: CGFloat] = [:]
    static func reduce(value: inout [Int: CGFloat], nextValue: () -> [Int: CGFloat]) { value.merge(nextValue()) { $1 } }
}
