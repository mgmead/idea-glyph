import Foundation
import Security

public struct Glyph: Equatable, Hashable {
    public let idData: Data // 10 bytes (80-bit)
    public let code: String // Base32 16 chars grouped 4-4-4-4
    public let checksum: String // 0-2 chars (Base32 of CRC8)

    public var formatted: String {
        if checksum.isEmpty {
            return "[[IG:\(code)]]"
        } else {
            return "[[IG:\(code)-\(checksum)]]"
        }
    }

    public static func new(useChecksum: Bool = true) -> Glyph {
        var bytes = [UInt8](repeating: 0, count: 10)
        let res = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        if res != errSecSuccess {
            for i in 0..<bytes.count { bytes[i] = UInt8.random(in: 0...255) }
        }
        let data = Data(bytes)
        let b32 = Base32.encode(data: data)
        let grouped = Glyph.group4(b32)
        let crc = CRC8.of(data: data)
        let chk = useChecksum ? Base32.encode(data: Data([crc])).prefix(2).uppercased() : ""
        return Glyph(idData: data, code: grouped, checksum: chk)
    }

    public static func parse(_ text: String) -> Glyph? {
        let detector = GlyphDetector()
        guard let code = detector.firstGlyph(in: text) else { return nil }
        return Glyph.from(code: code)
    }

    public static func from(code: String) -> Glyph? {
        // code may include trailing -CC checksum
        let normalized = code.replacingOccurrences(of: "[[IG:", with: "")
            .replacingOccurrences(of: "]]", with: "")
        let parts = normalized.split(separator: "]").first.map(String.init) ?? normalized
        let body = parts
        let mainAndChk = body.split(separator: "]").first.map(String.init) ?? body
        let comps = mainAndChk.split(separator: "-")
        var coreChars: [String] = []
        var maybeChk = ""
        for (idx, c) in comps.enumerated() {
            if idx < 4 { coreChars.append(String(c)) } else { maybeChk = String(c) }
        }
        guard coreChars.count == 4 else { return nil }
        let core = coreChars.joined()
        guard let data = Base32.decode(string: core) else { return nil }
        if !maybeChk.isEmpty {
            let crc = CRC8.of(data: data)
            let chk = Base32.encode(data: Data([crc])).prefix(2).uppercased()
            guard chk == maybeChk.uppercased() else { return nil }
            return Glyph(idData: data, code: Glyph.group4(core.uppercased()), checksum: String(chk))
        } else {
            return Glyph(idData: data, code: Glyph.group4(core.uppercased()), checksum: "")
        }
    }

    private static func group4(_ s: String) -> String {
        let up = s.replacingOccurrences(of: " ", with: "").uppercased()
        var out: [String] = []
        var i = up.startIndex
        while i < up.endIndex {
            let j = up.index(i, offsetBy: 4, limitedBy: up.endIndex) ?? up.endIndex
            out.append(String(up[i..<j]))
            i = j
        }
        return out.joined(separator: "-")
    }
}

