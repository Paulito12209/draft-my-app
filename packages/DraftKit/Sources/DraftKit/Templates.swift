import Foundation

/// Fertige Inhalte. Farben und Texte der Vorlage „Gefüllt“ kannst du hier ändern.
public enum Templates {
    /// Hauptfarbe der Vorlage (Logo und aktiver Knopf unten)
    static let brand = "#1F6F78"
    /// Überschriften
    static let ink = "#14201F"
    /// Unwichtiger Text
    static let quiet = "#6C7B7A"
    /// Hintergrund der Card
    static let card = "#EEF2F1"
    /// Hintergrund der unteren Navigation
    static let bar = "#F8FAF9"

    public static func text(_ string: String, x: Double, y: Double, w: Double, size: Double, weight: Int = 400,
                            color: String = "#14201F", align: Element.Align = .left) -> Element {
        var e = Element(.text, name: string, x: x, y: y, w: w, h: 0)
        e.text = string; e.fontSize = size; e.weight = weight; e.color = color; e.align = align
        e.fitText()
        return e
    }

    public static func shape(_ kind: Element.Kind = .rect, name: String, x: Double, y: Double, w: Double, h: Double,
                             color: String, radius: Double = 0) -> Element {
        var e = Element(kind, name: name, x: x, y: y, w: w, h: h)
        e.color = color; e.radius = radius
        return e
    }

    public static func icon(_ icon: String, x: Double, y: Double, size: Double = 24, color: String = "#14201F") -> Element {
        var e = Element(.icon, name: Icons.title(icon), x: x, y: y, w: size, h: size)
        e.icon = icon; e.color = color
        return e
    }

    /// Header mit Logo und Burgermenü, H1-Titel, Card und untere Navigation mit 4 Knöpfen.
    public static func filled(for d: Device) -> [Element] {
        let w = Double(d.size.width), h = Double(d.size.height), m = 20.0
        var out: [Element] = []

        let top = d.safeTop + 6
        out.append(shape(name: "Logo", x: m, y: top, w: 36, h: 36, color: brand, radius: 10))
        out.append(text("Logo", x: m + 46, y: top + 7.4, w: 140, size: 17, weight: 600, color: ink))
        out.append(icon("menu", x: w - m - 26, y: top + 5, size: 26, color: ink))

        out.append(text("Titel", x: m, y: top + 68, w: w - 2 * m, size: 34, weight: 700, color: ink))

        let cardY = top + 130
        out.append(shape(name: "Card", x: m, y: cardY, w: w - 2 * m, h: 168, color: card, radius: 22))
        out.append(text("Card", x: m + 20, y: cardY + 20, w: w - 2 * m - 40, size: 20, weight: 600, color: ink))
        out.append(text("Hier steht dein Inhalt.", x: m + 20, y: cardY + 52, w: w - 2 * m - 40, size: 16, color: quiet))

        let barH = 60 + d.safeBottom, barY = h - barH
        out.append(shape(name: "Navigation", x: 0, y: barY, w: w, h: barH, color: bar))
        let items = [("home", "Start"), ("search", "Suche"), ("heart", "Favoriten"), ("user", "Profil")]
        let slot = w / 4
        for (i, item) in items.enumerated() {
            let color = i == 0 ? brand : quiet
            let left = slot * Double(i)
            out.append(icon(item.0, x: left + (slot - 24) / 2, y: barY + 10, color: color))
            out.append(text(item.1, x: left + 2, y: barY + 38, w: slot - 4, size: 11, weight: 500, color: color, align: .center))
        }
        return out
    }
}
