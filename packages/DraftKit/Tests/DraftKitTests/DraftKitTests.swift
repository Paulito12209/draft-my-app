import CoreGraphics
import CoreText
import Foundation
import UniformTypeIdentifiers
import XCTest
@testable import DraftKit

final class DraftKitTests: XCTestCase {
    func screen(_ device: Device = Device.all[0]) -> Screen {
        var s = Screen(device: device, x: 0, y: 0)
        s.elements = Templates.filled(for: device)
        return s
    }

    func testInterIsUsedWithWeights() {
        let regular = TextLayout.font(size: 20, weight: 400), bold = TextLayout.font(size: 20, weight: 700)
        XCTAssertTrue((CTFontCopyFamilyName(regular) as String).contains("Inter"))
        XCTAssertGreaterThan(TextLayout.width("Handgloves", font: bold), TextLayout.width("Handgloves", font: regular))
    }

    func testTextWrapsAndGrows() {
        var e = Templates.text("Ein längerer Satz, der auf mehrere Zeilen passt", x: 0, y: 0, w: 120, size: 16)
        XCTAssertGreaterThan(TextLayout.lines(of: e).count, 2)
        for line in TextLayout.lines(of: e) {
            XCTAssertLessThanOrEqual(TextLayout.width(line, font: TextLayout.font(size: 16, weight: 400)), 121)
        }
        let tall = e.h
        e.w = 1000; e.fitText()
        XCTAssertLessThan(e.h, tall)
    }

    func testTemplateFitsEveryDevice() {
        for d in Device.all {
            let bounds = CGRect(origin: .zero, size: d.size)
            for e in Templates.filled(for: d) { XCTAssertTrue(bounds.contains(e.rect), "\(e.name) auf \(d.name)") }
        }
    }

    func testSVGIsValidXMLAndEscaped() throws {
        var s = screen()
        s.elements.append(Templates.text("Fisch & <Chips> \"Ö\"", x: 20, y: 500, w: 300, size: 16))
        let svg = Export.svg([s, screen(Device.all[4])], images: { _ in nil })
        let parser = XMLParser(data: Data(svg.utf8))
        XCTAssertTrue(parser.parse(), "\(String(describing: parser.parserError))")
        XCTAssertFalse(svg.contains("clip-path"))
        XCTAssertTrue(svg.contains("Fisch &amp; &lt;Chips&gt;"))
    }

    func testLibraryRoundTrip() throws {
        var l = Library()
        var p = Page(title: "Test"); p.screens = [screen()]
        l.pages = [p]
        XCTAssertEqual(try JSONDecoder().decode(Library.self, from: JSONEncoder().encode(l)), l)
    }

    /// Schreibt Beispiel-Exporte, wenn DRAFT_EXPORT_DIR gesetzt ist. So lassen sie sich ansehen.
    func testExports() throws {
        let tinyImage = try XCTUnwrap(Renderer.image(screen(), scale: 0.5, images: { _ in nil }))
        let png = try XCTUnwrap(Renderer.encode(tinyImage, as: .png))
        var first = screen()
        var photo = Element(.image, name: "Foto", x: 20, y: 400, w: 362, h: 180)
        photo.imageID = "foto"; photo.radius = 22
        first.elements.append(photo)
        let all = [first, screen(Device.all[4])]
        let data: Export.ImageData = { $0 == "foto" ? png : nil }

        let html = Export.html(all, title: "Test", images: data)
        XCTAssertEqual(html.components(separatedBy: "<h1").count - 1, 2)
        let files = Export.project(all, title: "Test", images: data)
        XCTAssertEqual(Set(files.map(\.path)), ["index.html", "screen-2.html", "css/style.css", "js/app.js", "bilder/foto.png"])
        let zip = Zip.archive(files)
        let image = try XCTUnwrap(Renderer.image(first, images: { $0 == "foto" ? tinyImage : nil }))
        XCTAssertEqual(image.width, 1206)

        guard let path = ProcessInfo.processInfo.environment["DRAFT_EXPORT_DIR"] else { return }
        let dir = URL(fileURLWithPath: path)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try zip.write(to: dir.appendingPathComponent("projekt.zip"))
        try Data(html.utf8).write(to: dir.appendingPathComponent("alle.html"))
        try Data(Export.svg(all, images: data).utf8).write(to: dir.appendingPathComponent("figma.svg"))
        try XCTUnwrap(Renderer.encode(image, as: .png)).write(to: dir.appendingPathComponent("screen.png"))
    }
}
