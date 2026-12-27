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
        for f in files {
            let name = Data(f.path.utf8), offset = UInt32(out.count), size = UInt32(f.data.count)
            // Version, UTF-8-Namen, keine Komprimierung, festes Datum (1.1.2026)
            var header = Data()
            header.add16([20, 0x0800, 0, 0, (46 << 9) | (1 << 5) | 1])
            header.add32([crc(f.data), size, size])
            header.add16([name.count, 0])

            out.add32([0x0403_4B50])
            out.append(header)
            out.append(name)
            out.append(f.data)

            directory.add32([0x0201_4B50])
            directory.add16([20])
            directory.append(header)
            directory.add16([0, 0, 0])
            directory.add32([0, offset])
            directory.append(name)
        }
        let start = UInt32(out.count)
        out.append(directory)
        out.add32([0x0605_4B50])
        out.add16([0, 0, files.count, files.count])
        out.add32([UInt32(directory.count), start])
        out.add16([0])
        return out
    }
}

/// ZIP speichert Zahlen mit dem kleinsten Byte zuerst.
private extension Data {
    mutating func add16(_ values: [Int]) {
        for v in values { append(UInt8(v & 255)); append(UInt8((v >> 8) & 255)) }
    }
    mutating func add32(_ values: [UInt32]) {
        for v in values { for shift in [0, 8, 16, 24] as [UInt32] { append(UInt8((v >> shift) & 255)) } }
    }
}
