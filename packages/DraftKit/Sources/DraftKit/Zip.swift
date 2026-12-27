import Foundation

/// Schreibt eine einfache ZIP-Datei ohne Komprimierung.
public enum Zip {
    private static let table: [UInt32] = (0..<256).map { i in
        (0..<8).reduce(UInt32(i)) { c, _ in c & 1 == 1 ? 0xEDB8_8320 ^ (c >> 1) : c >> 1 }
    }

    static func crc(_ data: Data) -> UInt32 {
        ~data.reduce(~UInt32(0)) { table[Int(($0 ^ UInt32($1)) & 0xFF)] ^ ($0 >> 8) }
    }

    public static func archive(_ files: [(path: String, data: Data)]) -> Data {
        var out = Data(), directory = Data()
        func le16(_ v: Int) -> Data { withUnsafeBytes(of: UInt16(truncatingIfNeeded: v).littleEndian) { Data($0) } }
        func le32(_ v: UInt32) -> Data { withUnsafeBytes(of: v.littleEndian) { Data($0) } }
        for f in files {
            let name = Data(f.path.utf8), offset = UInt32(out.count), size = UInt32(f.data.count)
            // Version, UTF-8-Namen, keine Komprimierung, festes Datum (1.1.2026)
            let header = le16(20) + le16(0x0800) + le16(0) + le16(0) + le16((46 << 9) | (1 << 5) | 1)
                + le32(crc(f.data)) + le32(size) + le32(size) + le16(name.count) + le16(0)
            out += le32(0x0403_4B50) + header + name + f.data
            directory += le32(0x0201_4B50) + le16(20) + header + le16(0) + le16(0) + le16(0) + le32(0) + le32(offset) + name
        }
        let start = UInt32(out.count)
        out += directory
        out += le32(0x0605_4B50) + le16(0) + le16(0) + le16(files.count) + le16(files.count)
        out += le32(UInt32(directory.count)) + le32(start) + le16(0)
        return out
    }
}
