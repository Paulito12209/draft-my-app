import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Zeichnet einen Screen. Zeichenfläche, Vorschau und Bild-Export nutzen genau diesen Code.
public enum Renderer {
    /// Erwartet einen Kontext, in dem y nach unten wächst.
    public static func draw(_ screen: Screen, in c: CGContext, images: (String) -> CGImage?, hiding hidden: UUID? = nil) {
        c.setFillColor(Hex.cgColor(screen.background))
        c.fill(CGRect(origin: .zero, size: screen.size))
        for e in screen.elements where e.id != hidden { draw(e, in: c, images: images) }
    }

    static func roundedPath(_ e: Element) -> CGPath {
        let r = min(e.radius, e.w / 2, e.h / 2)
        return CGPath(roundedRect: e.rect, cornerWidth: max(0, r), cornerHeight: max(0, r), transform: nil)
    }

    static func draw(_ e: Element, in c: CGContext, images: (String) -> CGImage?) {
        c.saveGState()
        defer { c.restoreGState() }
        let color = Hex.cgColor(e.color)
        switch e.kind {
        case .rect:
            c.setFillColor(color); c.addPath(roundedPath(e)); c.fillPath()
        case .ellipse:
            c.setFillColor(color); c.fillEllipse(in: e.rect)
        case .icon:
            c.translateBy(x: e.x, y: e.y)
            c.scaleBy(x: e.w / 24, y: e.h / 24)
            c.setStrokeColor(color); c.setLineWidth(1.8); c.setLineCap(.round); c.setLineJoin(.round)
            c.addPath(Icons.cgPath(e.icon ?? "")); c.strokePath()
        case .image:
            c.addPath(roundedPath(e)); c.clip()
            guard let id = e.imageID, let image = images(id) else {
                c.setFillColor(color); c.fill(e.rect); return
            }
            let scale = max(e.w / Double(image.width), e.h / Double(image.height))
            let w = Double(image.width) * scale, h = Double(image.height) * scale
            c.translateBy(x: e.x + (e.w - w) / 2, y: e.y + (e.h + h) / 2)
            c.scaleBy(x: 1, y: -1)
            c.interpolationQuality = .high
            c.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        case .text:
            let font = TextLayout.font(size: e.fontSize, weight: e.weight)
            for (i, string) in TextLayout.lines(of: e).enumerated() {
                c.saveGState()
                c.translateBy(x: e.x + TextLayout.offset(string, in: e, font: font),
                              y: e.y + Double(i) * e.fontSize * TextLayout.lineHeight + TextLayout.baseline(e.fontSize))
                c.scaleBy(x: 1, y: -1)
                c.textMatrix = .identity
                c.textPosition = .zero
                CTLineDraw(TextLayout.line(string, font: font, color: color), c)
                c.restoreGState()
            }
        }
    }

    public static func image(_ screen: Screen, scale: Double = 3, images: (String) -> CGImage?) -> CGImage? {
        let w = Int(screen.size.width * scale), h = Int(screen.size.height * scale)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        c.translateBy(x: 0, y: Double(h))
        c.scaleBy(x: scale, y: -scale)
        draw(screen, in: c, images: images)
        return c.makeImage()
    }

    /// Kann dieses System das Format schreiben? (WebP kann macOS nicht überall.)
    public static func canWrite(_ type: UTType) -> Bool {
        (CGImageDestinationCopyTypeIdentifiers() as? [String] ?? []).contains(type.identifier)
    }

    public static func encode(_ image: CGImage, as type: UTType, quality: Double = 0.9) -> Data? {
        let data = NSMutableData()
        guard let target = CGImageDestinationCreateWithData(data, type.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(target, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        return CGImageDestinationFinalize(target) ? data as Data : nil
    }
}
