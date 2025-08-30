import Foundation

// RFC 4648 Base32 (A-Z, 2-7)
public enum Base32 {
    private static let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ234567")
    private static let lookup: [Character: UInt8] = {
        var dict: [Character: UInt8] = [:]
        for (i, c) in alphabet.enumerated() { dict[c] = UInt8(i) }
        return dict
    }()

    public static func encode(data: Data) -> String {
        var output: [Character] = []
        var buffer: UInt16 = 0
        var bitsLeft: Int = 0
        for byte in data {
            buffer = (buffer << 8) | UInt16(byte)
            bitsLeft += 8
            while bitsLeft >= 5 {
                let index = Int((buffer >> UInt16(bitsLeft - 5)) & 0x1F)
                output.append(alphabet[index])
                bitsLeft -= 5
            }
        }
        if bitsLeft > 0 {
            let index = Int((buffer << UInt16(5 - bitsLeft)) & 0x1F)
            output.append(alphabet[index])
        }
        return String(output)
    }

    public static func decode(string: String) -> Data? {
        let s = string.uppercased().filter { $0 != "-" && !$0.isWhitespace }
        var buffer: UInt32 = 0
        var bitsLeft = 0
        var out = Data()
        for ch in s {
            guard let val = lookup[ch] else { return nil }
            buffer = (buffer << 5) | UInt32(val)
            bitsLeft += 5
            if bitsLeft >= 8 {
                let byte = UInt8((buffer >> UInt32(bitsLeft - 8)) & 0xFF)
                out.append(byte)
                bitsLeft -= 8
            }
        }
        // we ignore leftover bits (no padding in our variant)
        return out
    }
}

