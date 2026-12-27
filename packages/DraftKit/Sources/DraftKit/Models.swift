import Foundation
import CoreGraphics

/// Ein Baustein in einem Handy-Screen: Fläche, Kreis, Text, Bild oder Symbol.
public struct Element: Codable, Identifiable, Equatable {
    public enum Kind: String, Codable { case rect, ellipse, text, image, icon }
    public enum Align: String, Codable, CaseIterable { case left, center, right }

    public var id = UUID()
    public var kind: Kind
    public var name: String
    public var x: Double
    public var y: Double
    public var w: Double
    public var h: Double
    /// Füllfarbe, bei Text und Symbolen die Schrift- bzw. Linienfarbe
    public var color = "#E8E8EC"
    public var radius = 0.0
    public var text = ""
    public var fontSize = 17.0
    public var weight = 400
    public var align = Align.left
    public var imageID: String?
    public var icon: String?

    public init(_ kind: Kind, name: String, x: Double, y: Double, w: Double, h: Double) {
        self.kind = kind; self.name = name
        self.x = x; self.y = y; self.w = w; self.h = h
    }

    public var rect: CGRect {
        get { CGRect(x: x, y: y, width: w, height: h) }
        set { x = newValue.minX; y = newValue.minY; w = newValue.width; h = newValue.height }
    }

    /// Passt die Höhe eines Textes an seinen Inhalt an.
    public mutating func fitText() {
        guard kind == .text else { return }
        h = TextLayout.height(of: self)
    }
}

/// Ein Handy-Rahmen auf der Zeichenfläche.
public struct Screen: Codable, Identifiable, Equatable {
    public var id = UUID()
    public var name: String
    public var deviceID: String
    public var x: Double
    public var y: Double
    public var background = "#FFFFFF"
    public var elements: [Element] = []

    public init(device: Device, x: Double, y: Double) {
        name = device.name; deviceID = device.id; self.x = x; self.y = y
    }

    public var device: Device { Device.find(deviceID) }
    public var size: CGSize { device.size }
    public var frame: CGRect { CGRect(origin: CGPoint(x: x, y: y), size: size) }
}

public struct Page: Codable, Identifiable, Equatable {
    public var id = UUID()
    public var title = ""
    public var folderID: UUID?
    public var sectionID: UUID?
    public var pinned = false
    public var screens: [Screen] = []

    public init(title: String = "") { self.title = title }
    public var displayTitle: String { title.isEmpty ? "Ohne Titel" : title }
}

public struct Folder: Codable, Identifiable, Equatable {
    public var id = UUID()
    public var name: String
    public var sectionID: UUID?
    public var isOpen = true
    public init(name: String, sectionID: UUID? = nil) { self.name = name; self.sectionID = sectionID }
}

public struct PageSection: Codable, Identifiable, Equatable {
    public var id = UUID()
    public var name: String
    public init(name: String) { self.name = name }
}

/// Alles, was in der Seitenleiste steht.
public struct Library: Codable, Equatable {
    public var version = 1
    public var sections: [PageSection] = []
    public var folders: [Folder] = []
    public var pages: [Page] = []
    public init() {}
}

/// Sicherungsdatei: Seiten plus Bilder in einer Datei.
public struct ProjectFile: Codable {
    public var library: Library
    public var images: [String: Data]
    public init(library: Library, images: [String: Data]) { self.library = library; self.images = images }
}
