import CoreGraphics
import Foundation

/// Macht aus Screens SVG (für Figma), HTML und ZIP.
public enum Export {
    public typealias ImageData = (String) -> Data?

    static func escape(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;").replacingOccurrences(of: "\"", with: "&quot;")
    }

    static func n(_ v: Double) -> String {
        let r = (v * 100).rounded() / 100
        return r == r.rounded() ? String(Int(r)) : String(r)
    }

    static func mime(_ d: Data) -> String { d.starts(with: [0xFF, 0xD8]) ? "image/jpeg" : "image/png" }
    static func fileExtension(_ d: Data) -> String { d.starts(with: [0xFF, 0xD8]) ? "jpg" : "png" }

    // MARK: SVG für Figma

    /// Alle Screens nebeneinander. Jeder Screen ist eine eigene, benannte Gruppe.
    public static func svg(_ screens: [Screen], images: ImageData) -> String {
        let gap = 80.0
        var x = 0.0, height = 0.0, body = "", defs = ""
        for (i, s) in screens.enumerated() {
            let w = s.size.width, h = s.size.height
            // Zuschneiden nur, wenn etwas übersteht. Sonst legt Figma unnötige Masken an.
            let overflows = s.elements.contains { !CGRect(origin: .zero, size: s.size).insetBy(dx: -0.5, dy: -0.5).contains($0.rect) }
            if overflows { defs += "<clipPath id=\"clip\(i)\"><rect width=\"\(n(w))\" height=\"\(n(h))\"/></clipPath>" }
            body += "<g id=\"\(escape(s.name))\" transform=\"translate(\(n(x)) 0)\"\(overflows ? " clip-path=\"url(#clip\(i))\"" : "")>\n"
            body += "<rect id=\"Hintergrund\" width=\"\(n(w))\" height=\"\(n(h))\" fill=\"\(s.background)\"/>\n"
            for e in s.elements { body += svg(e, images: images, defs: &defs) + "\n" }
            body += "</g>\n"
            x += w + gap
            height = max(height, h)
        }
        let width = max(0, x - gap)
        return "<svg xmlns=\"http://www.w3.org/2000/svg\" xmlns:xlink=\"http://www.w3.org/1999/xlink\" width=\"\(n(width))\" height=\"\(n(height))\" viewBox=\"0 0 \(n(width)) \(n(height))\" fill=\"none\">\n"
            + (defs.isEmpty ? "" : "<defs>\(defs)</defs>\n") + body + "</svg>"
    }

    static func svg(_ e: Element, images: ImageData, defs: inout String) -> String {
        let id = "id=\"\(escape(e.name))\""
        let box = "x=\"\(n(e.x))\" y=\"\(n(e.y))\" width=\"\(n(e.w))\" height=\"\(n(e.h))\""
        let r = n(min(e.radius, e.w / 2, e.h / 2))
        switch e.kind {
        case .rect:
            return "<rect \(id) \(box) rx=\"\(r)\" fill=\"\(e.color)\"/>"
        case .ellipse:
            return "<ellipse \(id) cx=\"\(n(e.x + e.w / 2))\" cy=\"\(n(e.y + e.h / 2))\" rx=\"\(n(e.w / 2))\" ry=\"\(n(e.h / 2))\" fill=\"\(e.color)\"/>"
        case .icon:
            return "<path \(id) transform=\"translate(\(n(e.x)) \(n(e.y))) scale(\(n(e.w / 24)) \(n(e.h / 24)))\" d=\"\(Icons.path(e.icon ?? ""))\" stroke=\"\(e.color)\" stroke-width=\"1.8\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/>"
        case .image:
            guard let key = e.imageID, let data = images(key) else {
                return "<rect \(id) \(box) rx=\"\(r)\" fill=\"\(e.color)\"/>"
            }
            let clip = "img-\(e.id.uuidString.prefix(8))"
            defs += "<clipPath id=\"\(clip)\"><rect \(box) rx=\"\(r)\"/></clipPath>"
            return "<image \(id) \(box) preserveAspectRatio=\"xMidYMid slice\" clip-path=\"url(#\(clip))\" xlink:href=\"data:\(mime(data));base64,\(data.base64EncodedString())\"/>"
        case .text:
            let font = TextLayout.font(size: e.fontSize, weight: e.weight)
            let spans = TextLayout.lines(of: e).enumerated().map { i, line in
                let x = e.x + TextLayout.offset(line, in: e, font: font)
                let y = e.y + Double(i) * e.fontSize * TextLayout.lineHeight + TextLayout.baseline(e.fontSize)
                return "<tspan x=\"\(n(x))\" y=\"\(n(y))\">\(escape(line))</tspan>"
            }.joined()
            return "<text \(id) fill=\"\(e.color)\" font-family=\"Inter\" font-size=\"\(n(e.fontSize))\" font-weight=\"\(e.weight)\" xml:space=\"preserve\">\(spans)</text>"
        }
    }

    // MARK: HTML

    static let baseCSS = """
    * { box-sizing: border-box; margin: 0; padding: 0; }
    body { min-height: 100vh; display: flex; flex-wrap: wrap; justify-content: center; gap: 40px; background: #DDE3E2; font-family: Inter, -apple-system, system-ui, sans-serif; line-height: \(TextLayout.lineHeight); }
    .screen { position: relative; overflow: hidden; flex: none; }
    .screen > * { position: absolute; }
    .text { white-space: pre; }
    img { object-fit: cover; }
    svg { fill: none; stroke-width: 1.8; stroke-linecap: round; stroke-linejoin: round; }
    @media (max-width: 500px) { body { gap: 0; } }
    """

    /// Passt den Screen auf dem Handy an die Breite an.
    static let script = """
    function fit() {
      document.querySelectorAll('.screen').forEach(function (s) {
        s.style.zoom = innerWidth <= 500 ? innerWidth / s.dataset.width : 1;
      });
    }
    addEventListener('resize', fit);
    fit();
    """

    static func css(_ s: Screen, prefix: String) -> String {
        var out = ".\(prefix) { width: \(n(s.size.width))px; height: \(n(s.size.height))px; background: \(s.background); }\n"
        for (i, e) in s.elements.enumerated() {
            var rule = "left: \(n(e.x))px; top: \(n(e.y))px; width: \(n(e.w))px; height: \(n(e.h))px;"
            switch e.kind {
            case .rect: rule += " background: \(e.color); border-radius: \(n(e.radius))px;"
            case .ellipse: rule += " background: \(e.color); border-radius: 50%;"
            case .image: rule += " background: \(e.color); border-radius: \(n(e.radius))px;"
            case .icon: rule += " stroke: \(e.color);"
            case .text: rule += " color: \(e.color); font-size: \(n(e.fontSize))px; font-weight: \(e.weight); text-align: \(e.align.rawValue);"
            }
            out += ".\(prefix) .e\(i + 1) { \(rule) }\n"
        }
        return out
    }

    static func markup(_ s: Screen, prefix: String, source: (String) -> String?) -> String {
        var out = "<main class=\"screen \(prefix)\" data-width=\"\(n(s.size.width))\">\n"
        var hasTitle = false
        for (i, e) in s.elements.enumerated() {
            let cls = "e\(i + 1)"
            switch e.kind {
            case .rect, .ellipse: out += "  <div class=\"\(cls)\"></div>\n"
            case .icon: out += "  <svg class=\"\(cls)\" viewBox=\"0 0 24 24\"><path d=\"\(Icons.path(e.icon ?? ""))\"/></svg>\n"
            case .image:
                if let key = e.imageID, let src = source(key) { out += "  <img class=\"\(cls)\" src=\"\(src)\" alt=\"\(escape(e.name))\">\n" }
                else { out += "  <div class=\"\(cls)\"></div>\n" }
            case .text:
                let isTitle = !hasTitle && e.fontSize >= 28
                hasTitle = hasTitle || isTitle
                let tag = isTitle ? "h1" : "p"
                out += "  <\(tag) class=\"\(cls) text\">\(TextLayout.lines(of: e).map(escape).joined(separator: "\n"))</\(tag)>\n"
            }
        }
        return out + "</main>"
    }

    static func document(title: String, head: String, body: String, tail: String) -> String {
        """
        <!DOCTYPE html>
        <html lang="de">
        <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <title>\(escape(title))</title>
        \(head)
        </head>
        <body>
        \(body)
        \(tail)
        </body>
        </html>
        """
    }

    /// Alles in einer einzigen Datei.
    public static func html(_ screens: [Screen], title: String, images: ImageData) -> String {
        let css = screens.enumerated().map { Export.css($1, prefix: "s\($0 + 1)") }.joined()
        let body = screens.enumerated().map { i, s in
            markup(s, prefix: "s\(i + 1)") { key in images(key).map { "data:\(mime($0));base64,\($0.base64EncodedString())" } }
        }.joined(separator: "\n")
        return document(title: title, head: "<style>\n\(baseCSS)\n\(css)</style>", body: body, tail: "<script>\n\(script)\n</script>")
    }

    /// Projektordner: eine HTML-Datei pro Screen, dazu CSS, JS und Bilder getrennt.
    public static func project(_ screens: [Screen], title: String, images: ImageData) -> [(path: String, data: Data)] {
        var files: [(path: String, data: Data)] = []
        var written = Set<String>()
        var css = baseCSS + "\n"
        for (i, s) in screens.enumerated() {
            css += Export.css(s, prefix: "s\(i + 1)")
            let body = markup(s, prefix: "s\(i + 1)") { key in
                guard let d = images(key) else { return nil }
                let path = "bilder/\(key).\(fileExtension(d))"
                if written.insert(path).inserted { files.append((path, d)) }
                return path
            }
            let page = document(title: "\(title) \(s.name)", head: "<link rel=\"stylesheet\" href=\"css/style.css\">",
                                body: body, tail: "<script src=\"js/app.js\"></script>")
            files.append((i == 0 ? "index.html" : "screen-\(i + 1).html", Data(page.utf8)))
        }
        files.append(("css/style.css", Data(css.utf8)))
        files.append(("js/app.js", Data(script.utf8)))
        return files
    }
}
