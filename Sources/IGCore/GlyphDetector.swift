import Foundation

public final class GlyphDetector {
    // Matches [[IG:XXXX-XXXX-XXXX-XXXX]] optionally with -CC at end
    // Allows alias prefix like [[IG:alias/XXXX-...]] by capturing last code block
    private let regex: NSRegularExpression

    public init() {
        let pattern = #"\[\[IG:(?:[a-z0-9-]+\/)?(([A-Z2-7]{4}-){3}[A-Z2-7]{4})(?:-([A-Z2-7]{1,2}))?\]\]"#
        self.regex = try! NSRegularExpression(pattern: pattern, options: [.caseInsensitive])
    }

    public func firstGlyph(in text: String) -> String? {
        return findGlyphs(in: text).first
    }

    public func findGlyphs(in text: String) -> [String] {
        let ns = text as NSString
        let range = NSRange(location: 0, length: ns.length)
        let matches = regex.matches(in: text, options: [], range: range)
        var out: [String] = []
        for m in matches {
            guard m.numberOfRanges >= 2 else { continue }
            let core = ns.substring(with: m.range(at: 1))
            let chk: String
            if m.numberOfRanges >= 3, m.range(at: 3).location != NSNotFound {
                chk = ns.substring(with: m.range(at: 3)).uppercased()
            } else {
                chk = ""
            }
            let code = chk.isEmpty ? core.uppercased() : core.uppercased() + "-" + chk
            out.append(code)
        }
        return out
    }
}

