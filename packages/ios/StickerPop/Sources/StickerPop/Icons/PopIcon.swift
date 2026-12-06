import SwiftUI

/// One Sticker Pop icon: Material Symbols Rounded, filled, weight 500, as a
/// vector path in a 960 × 960 box. The icons themselves live in the generated
/// `PopIcons.swift` (`PopIcon.close`, `PopIcon.paw`, `PopIcon.byName("paw")`).
public struct PopIcon: Hashable, Sendable {
    /// The icon's stable name, like `paw` or `chevron_right`.
    public let name: String
    let path: String

    init(name: String, path: String) {
        self.name = name
        self.path = path
    }

    public static func == (a: PopIcon, b: PopIcon) -> Bool { a.name == b.name }
    public func hash(into hasher: inout Hasher) { hasher.combine(name) }
}

/// What a component draws as its icon: a Sticker Pop icon, or an SF Symbol an
/// app passes in for its own needs.
public enum PopGlyph: Hashable, Sendable {
    case icon(PopIcon)
    case system(String)
}

/// Draws a Sticker Pop icon at `size` (the icon's square), in ink by default.
/// Decorative: label the control it sits in instead.
public struct PopIconView: View {
    let glyph: PopGlyph
    var size: CGFloat
    var color: Color

    public init(_ icon: PopIcon, size: CGFloat = 22, color: Color = PopColors.ink) {
        self.glyph = .icon(icon)
        self.size = size
        self.color = color
    }

    public init(_ glyph: PopGlyph, size: CGFloat = 22, color: Color = PopColors.ink) {
        self.glyph = glyph
        self.size = size
        self.color = color
    }

    public var body: some View {
        switch glyph {
        case .icon(let icon):
            PopIconShape(icon: icon)
                .fill(color)
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        case .system(let name):
            Image(systemName: name)
                .font(.system(size: size * 0.82, weight: .bold))
                .foregroundStyle(color)
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        }
    }
}

/// A Sticker Pop icon as a `Shape`, scaled to fill its frame.
public struct PopIconShape: Shape {
    let icon: PopIcon

    public init(icon: PopIcon) { self.icon = icon }

    public func path(in rect: CGRect) -> Path {
        let unit = PopIconPathCache.shared.path(for: icon)
        let scale = min(rect.width, rect.height) / 960
        let dx = rect.minX + (rect.width - 960 * scale) / 2
        let dy = rect.minY + (rect.height - 960 * scale) / 2
        return unit.applying(CGAffineTransform(a: scale, b: 0, c: 0, d: scale, tx: dx, ty: dy))
    }
}

/// Parses each icon's path once. The generator only writes absolute
/// M, L, H, V, Q, C and Z commands.
final class PopIconPathCache: @unchecked Sendable {
    static let shared = PopIconPathCache()
    private var cache: [String: Path] = [:]
    private let lock = NSLock()

    func path(for icon: PopIcon) -> Path {
        lock.lock(); defer { lock.unlock() }
        if let hit = cache[icon.name] { return hit }
        let parsed = Self.parse(icon.path)
        cache[icon.name] = parsed
        return parsed
    }

    static func parse(_ d: String) -> Path {
        var path = Path()
        var current = CGPoint.zero
        var command: Character = "M"
        var numbers: [CGFloat] = []
        var token = ""

        func flushNumber() {
            if !token.isEmpty, let v = Double(token) { numbers.append(CGFloat(v)) }
            token = ""
        }
        func run() {
            switch command {
            case "M":
                var i = 0
                while i + 1 < numbers.count {
                    current = CGPoint(x: numbers[i], y: numbers[i + 1])
                    if i == 0 { path.move(to: current) } else { path.addLine(to: current) }
                    i += 2
                }
            case "L":
                var i = 0
                while i + 1 < numbers.count {
                    current = CGPoint(x: numbers[i], y: numbers[i + 1]); path.addLine(to: current); i += 2
                }
            case "H":
                for x in numbers { current = CGPoint(x: x, y: current.y); path.addLine(to: current) }
            case "V":
                for y in numbers { current = CGPoint(x: current.x, y: y); path.addLine(to: current) }
            case "Q":
                var i = 0
                while i + 3 < numbers.count {
                    let c = CGPoint(x: numbers[i], y: numbers[i + 1])
                    current = CGPoint(x: numbers[i + 2], y: numbers[i + 3])
                    path.addQuadCurve(to: current, control: c); i += 4
                }
            case "C":
                var i = 0
                while i + 5 < numbers.count {
                    let c1 = CGPoint(x: numbers[i], y: numbers[i + 1])
                    let c2 = CGPoint(x: numbers[i + 2], y: numbers[i + 3])
                    current = CGPoint(x: numbers[i + 4], y: numbers[i + 5])
                    path.addCurve(to: current, control1: c1, control2: c2); i += 6
                }
            case "Z":
                path.closeSubpath()
            default:
                break
            }
            numbers.removeAll(keepingCapacity: true)
        }

        for ch in d {
            if ch.isLetter && ch != "e" {
                flushNumber(); run(); command = ch
                if ch == "Z" { run(); command = " " }
            } else if ch == " " || ch == "," {
                flushNumber()
            } else if ch == "-" && !token.isEmpty && !token.hasSuffix("e") {
                flushNumber(); token = "-"
            } else {
                token.append(ch)
            }
        }
        flushNumber(); run()
        return path
    }
}
