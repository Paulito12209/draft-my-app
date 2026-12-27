import AppKit
import DraftKit

/// Liest und schreibt alles in einen Ordner auf dem Mac:
/// „Draft My App.json“ für die Seiten und „Bilder“ für eingefügte Bilder.
final class Store {
    private static let key = "speicherordner"
    private(set) var folder: URL
    private var cache: [String: CGImage] = [:]

    init(folder: URL? = nil) {
        if let folder { self.folder = folder }
        else if let path = UserDefaults.standard.string(forKey: Store.key) { self.folder = URL(fileURLWithPath: path) }
        else {
            self.folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("Draft My App", isDirectory: true)
        }
    }

    private var file: URL { folder.appendingPathComponent("Draft My App.json") }
    private var imageFolder: URL { folder.appendingPathComponent("Bilder", isDirectory: true) }
    var hasLibrary: Bool { FileManager.default.fileExists(atPath: file.path) }

    /// Liefert nil, wenn es noch keine Datei gibt. Wirft, wenn sie nicht lesbar ist.
    func load() throws -> Library? {
        guard hasLibrary else { return nil }
        return try JSONDecoder().decode(Library.self, from: Data(contentsOf: file))
    }

    func save(_ library: Library) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(library).write(to: file, options: .atomic)
    }

    /// Legt eine unlesbare Datei beiseite, statt sie zu überschreiben.
    func setAsideBrokenFile() {
        let name = "Draft My App (unlesbar \(Int(Date().timeIntervalSince1970))).json"
        try? FileManager.default.moveItem(at: file, to: folder.appendingPathComponent(name))
    }

    func move(to newFolder: URL, images: Set<String>) throws {
        let data = images.compactMap { id in imageData(id).map { (id, $0) } }
        folder = newFolder
        for (id, d) in data { try writeImage(d, id: id) }
        UserDefaults.standard.set(newFolder.path, forKey: Store.key)
    }

    // MARK: Bilder

    func imageData(_ id: String) -> Data? { try? Data(contentsOf: imageFolder.appendingPathComponent(id)) }

    func image(_ id: String) -> CGImage? {
        if let hit = cache[id] { return hit }
        guard let data = imageData(id), let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        cache[id] = image
        return image
    }

    func writeImage(_ data: Data, id: String) throws {
        try FileManager.default.createDirectory(at: imageFolder, withIntermediateDirectories: true)
        try data.write(to: imageFolder.appendingPathComponent(id), options: .atomic)
    }

    /// Verkleinert große Bilder auf höchstens 1600 Pixel und speichert sie.
    func addImage(from url: URL) throws -> (id: String, size: CGSize)? {
        let options = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
                       kCGImageSourceThumbnailMaxPixelSize: 1600] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options) else { return nil }
        let opaque = [.none, .noneSkipFirst, .noneSkipLast].contains(image.alphaInfo)
        guard let data = Renderer.encode(image, as: opaque ? .jpeg : .png, quality: 0.85) else { return nil }
        let id = UUID().uuidString
        try writeImage(data, id: id)
        return (id, CGSize(width: image.width, height: image.height))
    }
}
