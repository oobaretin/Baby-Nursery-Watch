import Foundation

enum TextNormalization {
    static func normalize(_ text: String) -> String {
        text
            .lowercased()
            .folding(options: .diacriticInsensitive, locale: .current)
            .replacingOccurrences(of: "&", with: " and ")
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    static func tokens(_ text: String) -> Set<String> {
        let normalized = normalize(text)
        return Set(
            normalized
                .split(separator: " ")
                .map(String.init)
                .filter { $0.count >= 2 }
        )
    }

    static func containsPhrase(_ haystack: String, phrase: String) -> Bool {
        let h = normalize(haystack)
        let p = normalize(phrase)
        guard !p.isEmpty else { return false }
        return h.contains(p)
    }
}