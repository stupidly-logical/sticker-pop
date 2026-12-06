import SwiftUI

/// Draws an icon given as an SF Symbol name, the way the library's
/// `systemImage:` parameters take them. Names the library itself uses (and
/// documents) draw their Material Symbols equivalent from `PopIcon`, so
/// every platform shows the same picture; any other name is drawn as the SF
/// Symbol. Coloured by the foreground style, like `Image`.
///
/// `size` is the SF Symbol font size the call site used; the Material icon
/// box is a quarter larger, which matches its optical size.
public struct PopSymbol: View {
    let name: String
    let size: CGFloat

    public init(_ name: String, size: CGFloat) {
        self.name = name
        self.size = size
    }

    public var body: some View {
        if let icon = PopSymbol.icon(for: name) {
            PopIconShape(icon: icon)
                .fill(.foreground)
                .frame(width: (size * 1.25).rounded(), height: (size * 1.25).rounded())
                .accessibilityHidden(true)
        } else {
            Image(systemName: name)
                .font(.system(size: size, weight: .bold))
                .accessibilityHidden(true)
        }
    }

    /// The Material Symbols icon for an SF Symbol name the library uses, or nil.
    public static func icon(for systemName: String) -> PopIcon? { map[systemName] }

    private static let map: [String: PopIcon] = [
        "xmark": .close, "xmark.circle.fill": .cancel, "checkmark": .check, "plus": .add, "minus": .remove,
        "chevron.down": .expandMore, "chevron.up": .expandLess, "chevron.left": .chevronLeft, "chevron.right": .chevronRight,
        "arrow.left": .arrowBack, "magnifyingglass": .search, "calendar": .calendarMonth, "delete.left": .backspace,
        "info.circle": .info, "exclamationmark.circle": .error, "exclamationmark.triangle": .warning, "checkmark.circle": .checkCircle,
        "doc.text.fill": .description, "doc.on.doc": .contentCopy, "camera.fill": .addAPhoto, "doc.viewfinder": .documentScanner,
        "ellipsis": .moreHoriz, "pencil": .edit, "trash": .delete, "square.and.arrow.up": .iosShare, "slider.horizontal.3": .tune,
        "gearshape": .settings, "gearshape.fill": .settings, "bell": .notifications, "bell.fill": .notifications,
        "house": .homeOutline, "house.fill": .home, "list.bullet.rectangle": .receiptLongOutline, "list.bullet.rectangle.fill": .receiptLong,
        "chart.pie.fill": .insights, "banknote": .payments, "banknote.fill": .payments, "creditcard": .creditCard,
        "building.columns": .accountBalance, "bag.fill": .shoppingBag, "cart.fill": .shoppingCart, "car.fill": .directionsCar,
        "cup.and.saucer.fill": .localCafe, "bolt.fill": .bolt, "briefcase.fill": .work, "leaf.fill": .eco,
        "lightbulb.fill": .lightbulb, "mic.fill": .mic, "icloud.slash": .cloudOff, "character.bubble": .translate,
        "keyboard": .keyboard, "line.3.horizontal": .menu,
    ]
}
