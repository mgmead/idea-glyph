import Foundation

// CRC-8-ATM (poly 0x07)
enum CRC8 {
    static func of(data: Data) -> UInt8 {
        var crc: UInt8 = 0x00
        for byte in data {
            var inByte = byte
            for _ in 0..<8 {
                let mix = (crc ^ inByte) & 0x80
                crc = (crc << 1)
                if mix != 0 { crc ^= 0x07 }
                inByte <<= 1
            }
        }
        return crc
    }
}

