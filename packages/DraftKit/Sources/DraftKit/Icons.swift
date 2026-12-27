import CoreGraphics
import Foundation

/// Symbole für die Mockups, als Linien auf einem 24 × 24 großen Feld.
/// Erlaubte Befehle in den Pfaden: M, L, C, Z (nur absolute Werte).
public enum Icons {
    public static let all: [(id: String, title: String, path: String)] = [
        ("home", "Start", "M 4 11 L 12 4 L 20 11 L 20 20 L 14.5 20 L 14.5 14.5 L 9.5 14.5 L 9.5 20 L 4 20 Z"),
        ("search", "Suche", circle(10.5, 10.5, 6.5) + " M 15.5 15.5 L 20.5 20.5"),
        ("heart", "Herz", "M 12 20 C 5 15 3.5 12 3.5 9 C 3.5 6 5.5 4.5 7.8 4.5 C 9.6 4.5 11.2 5.5 12 7.2 C 12.8 5.5 14.4 4.5 16.2 4.5 C 18.5 4.5 20.5 6 20.5 9 C 20.5 12 19 15 12 20 Z"),
        ("user", "Profil", circle(12, 8, 4) + " M 4.5 20.5 C 5 16.5 8 14.8 12 14.8 C 16 14.8 19 16.5 19.5 20.5"),
        ("menu", "Menü", "M 4 7 L 20 7 M 4 12 L 20 12 M 4 17 L 20 17"),
        ("plus", "Plus", "M 12 5 L 12 19 M 5 12 L 19 12"),
        ("back", "Zurück", "M 15 5 L 8 12 L 15 19"),
        ("check", "Haken", "M 5 12.5 L 10 17.5 L 19.5 7"),
        ("bell", "Glocke", "M 6 16.5 C 7 15 7 13.5 7 10.5 C 7 7 9 4.5 12 4.5 C 15 4.5 17 7 17 10.5 C 17 13.5 17 15 18 16.5 Z M 10 19.5 C 10.8 20.6 13.2 20.6 14 19.5"),
        ("star", "Stern", "M 12 3.8 L 14.5 9 L 20.2 9.8 L 16.1 13.8 L 17.1 19.5 L 12 16.8 L 6.9 19.5 L 7.9 13.8 L 3.8 9.8 L 9.5 9 Z"),
    ]

    public static func title(_ id: String) -> String { all.first { $0.id == id }?.title ?? id }
    public static func path(_ id: String) -> String { all.first { $0.id == id }?.path ?? "" }

    static func circle(_ x: Double, _ y: Double, _ r: Double) -> String {
        let k = r * 0.5523
        return "M \(x - r) \(y) C \(x - r) \(y - k) \(x - k) \(y - r) \(x) \(y - r) C \(x + k) \(y - r) \(x + r) \(y - k) \(x + r) \(y) C \(x + r) \(y + k) \(x + k) \(y + r) \(x) \(y + r) C \(x - k) \(y + r) \(x - r) \(y + k) \(x - r) \(y) Z"
    }

    /// Wandelt einen Pfad in eine zeichenbare Form um.
    public static func cgPath(_ id: String) -> CGPath {
        let result = CGMutablePath()
        let tokens = path(id).split(separator: " ")
        var i = 0
        func number() -> Double { defer { i += 1 }; return i < tokens.count ? Double(tokens[i]) ?? 0 : 0 }
        func point() -> CGPoint { let x = number(); let y = number(); return CGPoint(x: x, y: y) }
        while i < tokens.count {
            let command = tokens[i]
            i += 1
            switch command {
            case "M": result.move(to: point())
            case "L": result.addLine(to: point())
            case "C":
                let a = point(), b = point(), end = point()
                result.addCurve(to: end, control1: a, control2: b)
            case "Z": result.closeSubpath()
            default: break
            }
        }
        return result
    }
}
