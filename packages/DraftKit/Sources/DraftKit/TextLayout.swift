import CoreGraphics
import CoreText
import Foundation

/// Rechnet Texte in Zeilen um. App, Bild, Figma und HTML nutzen dieselben Umbrüche.
public enum TextLayout {
    public static let lineHeight = 1.25

    private static let baseDescriptor: CTFontDescriptor? = {
        guard let url = Bundle.module.url(forResource: "Inter", withExtension: "ttf") else { return nil }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        return (CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor])?.first
    }()

    /// Kennungen der einstellbaren Achsen in der Schriftdatei: „wght“ (Dicke) und „opsz“ (optische Größe)
    private static let weightAxis = 0x7767_6874
    private static let opticalAxis = 0x6F70_737A

    public static func font(size: Double, weight: Int) -> CTFont {
        guard let base = baseDescriptor else {
            return CTFontCreateWithName("Helvetica" as CFString, size, nil)
        }
        let axes: [NSNumber: NSNumber] = [
            NSNumber(value: weightAxis): NSNumber(value: weight),
            NSNumber(value: opticalAxis): NSNumber(value: 14),
        ]
        let descriptor = CTFontDescriptorCreateCopyWithAttributes(
            base, [kCTFontVariationAttribute: axes] as CFDictionary)
        return CTFontCreateWithFontDescriptor(descriptor, size, nil)
    }

    static func line(_ string: String, font: CTFont, color: CGColor? = nil) -> CTLine {
        var attributes: [NSAttributedString.Key: Any] = [NSAttributedString.Key(kCTFontAttributeName as String): font]
        if let color { attributes[NSAttributedString.Key(kCTForegroundColorAttributeName as String)] = color }
        return CTLineCreateWithAttributedString(NSAttributedString(string: string, attributes: attributes))
    }

    public static func width(_ string: String, font: CTFont) -> Double {
        CTLineGetTypographicBounds(line(string, font: font), nil, nil, nil)
    }

    public static func lines(of e: Element) -> [String] {
        let font = font(size: e.fontSize, weight: e.weight)
        var result: [String] = []
        for paragraph in e.text.components(separatedBy: "\n") {
            let ns = paragraph as NSString
            if ns.length == 0 { result.append(""); continue }
            let attributed = NSAttributedString(
                string: paragraph, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font])
            let setter = CTTypesetterCreateWithAttributedString(attributed)
            var start = 0
            while start < ns.length {
                let count = max(1, CTTypesetterSuggestLineBreak(setter, start, max(1, e.w + 0.5)))
                result.append(ns.substring(with: NSRange(location: start, length: count))
                    .trimmingCharacters(in: .whitespaces))
                start += count
            }
        }
        return result
    }

    public static func height(of e: Element) -> Double {
        Double(max(1, lines(of: e).count)) * e.fontSize * lineHeight
    }

    /// Abstand von der Oberkante einer Zeile bis zur Grundlinie (Werte der Schrift Inter)
    public static func baseline(_ size: Double) -> Double { size * (lineHeight / 2 + 0.3637) }

    /// Linker Rand einer Zeile innerhalb des Textfelds
    static func offset(_ string: String, in e: Element, font: CTFont) -> Double {
        switch e.align {
        case .left: return 0
        case .center: return (e.w - width(string, font: font)) / 2
        case .right: return e.w - width(string, font: font)
        }
    }
}
