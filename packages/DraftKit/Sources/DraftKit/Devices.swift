import Foundation
import CoreGraphics

/// Handy-Modelle mit ihren echten Maßen in Punkten.
/// Neues Modell? Einfach eine Zeile in `all` ergänzen.
public struct Device: Identifiable, Equatable {
    public enum Platform: String { case iPhone, android = "Android" }
    public let id: String
    public let name: String
    public let platform: Platform
    public let size: CGSize
    /// Rundung der Display-Ecken
    public let corner: Double
    /// Platz für Uhrzeit und Akku
    public let safeTop: Double
    /// Platz für den Strich am unteren Rand
    public let safeBottom: Double
    /// Kamera-Aussparung (Breite, Höhe, Abstand von oben)
    public let cutout: CGRect

    init(_ id: String, _ name: String, _ platform: Platform, _ w: Double, _ h: Double, corner: Double,
         top: Double, bottom: Double, cutout: CGSize, cutoutTop: Double) {
        self.id = id; self.name = name; self.platform = platform
        size = CGSize(width: w, height: h)
        self.corner = corner; safeTop = top; safeBottom = bottom
        self.cutout = CGRect(x: (w - cutout.width) / 2, y: cutoutTop, width: cutout.width, height: cutout.height)
    }

    private static let island = CGSize(width: 122, height: 36)
    private static let hole = CGSize(width: 24, height: 24)

    public static let all: [Device] = [
        Device("iphone-18-pro", "iPhone 18 Pro", .iPhone, 402, 874, corner: 58, top: 62, bottom: 34, cutout: island, cutoutTop: 14),
        Device("iphone-18-pro-max", "iPhone 18 Pro Max", .iPhone, 440, 956, corner: 58, top: 62, bottom: 34, cutout: island, cutoutTop: 14),
        Device("iphone-17", "iPhone 17", .iPhone, 402, 874, corner: 58, top: 62, bottom: 34, cutout: island, cutoutTop: 14),
        Device("iphone-17e", "iPhone 17e", .iPhone, 390, 844, corner: 47, top: 47, bottom: 34, cutout: CGSize(width: 160, height: 32), cutoutTop: 0),
        Device("pixel-10", "Pixel 10", .android, 412, 923, corner: 44, top: 48, bottom: 24, cutout: hole, cutoutTop: 14),
        Device("galaxy-s25", "Galaxy S25", .android, 360, 780, corner: 34, top: 40, bottom: 24, cutout: hole, cutoutTop: 10),
    ]

    public static func find(_ id: String) -> Device { all.first { $0.id == id } ?? all[0] }
}
