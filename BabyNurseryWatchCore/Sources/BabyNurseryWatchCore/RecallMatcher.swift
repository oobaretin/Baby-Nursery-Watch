import Foundation

public struct MatchOptions: Sendable {
    public var strongBrandMinTokenOverlap: Int
    public var possibleBrandMinTokenOverlap: Int

    public init(
        strongBrandMinTokenOverlap: Int = 1,
        possibleBrandMinTokenOverlap: Int = 1
    ) {
        self.strongBrandMinTokenOverlap = strongBrandMinTokenOverlap
        self.possibleBrandMinTokenOverlap = possibleBrandMinTokenOverlap
    }

    public static let `default` = MatchOptions()
}

public struct RecallMatchOrchestrator: Sendable {
    public init() {}

    public func match(
        items: [NurseryItem],
        recalls: [RecallRecord],
        options: MatchOptions = .default
    ) -> [RecallMatch] {
        var results: [RecallMatch] = []
        for item in items {
            for recall in recalls {
                if let match = FDAMatcher.match(item: item, recall: recall, options: options)
                    ?? CSCPMatcher.match(item: item, recall: recall, options: options) {
                    results.append(match)
                }
            }
        }
        return RecallMatchDeduplicator.dedupe(results)
    }
}

enum FDAMatcher {
    static func match(
        item: NurseryItem,
        recall: RecallRecord,
        options: MatchOptions
    ) -> RecallMatch? {
        guard recall.source == .fdaFood || recall.source == .fdaDevice else { return nil }

        let corpus = ([recall.title, recall.summary] + recall.brandHints + recall.productHints)
            .joined(separator: " ")

        let brandScore = tokenOverlap(item.brand, corpus)
        let productScore = tokenOverlap(item.productName, corpus)
        let modelHit = modelOrBarcodeHit(item: item, corpus: corpus)

        let strong = brandScore >= options.strongBrandMinTokenOverlap
            && (productScore >= 1 || modelHit)
        let possible = !strong
            && (brandScore >= options.possibleBrandMinTokenOverlap
                || productScore >= 1
                || (brandScore >= 1 && recall.productHints.isEmpty))

        guard strong || possible else { return nil }

        let confidence: MatchConfidence = strong ? .strong : .possible
        let rationale = buildRationale(
            brandScore: brandScore,
            productScore: productScore,
            modelHit: modelHit,
            confidence: confidence,
            source: recall.source
        )

        return RecallMatch(
            itemID: item.id,
            recallID: recall.id,
            source: recall.source,
            confidence: confidence,
            headline: recall.title,
            rationale: rationale,
            officialURL: recall.officialURL
        )
    }
}

enum CSCPMatcher {
    static func match(
        item: NurseryItem,
        recall: RecallRecord,
        options: MatchOptions
    ) -> RecallMatch? {
        guard recall.source == .cpsc else { return nil }

        let corpus = ([recall.title, recall.summary] + recall.brandHints + recall.productHints)
            .joined(separator: " ")

        let brandScore = tokenOverlap(item.brand, corpus)
        let productScore = tokenOverlap(item.productName, corpus)
        let modelHit = modelOrBarcodeHit(item: item, corpus: corpus)

        let strong = brandScore >= 1 && (productScore >= 1 || modelHit)
        let possible = !strong && (brandScore >= 1 || productScore >= 1 || modelHit)

        guard strong || possible else { return nil }

        let confidence: MatchConfidence = strong ? .strong : .possible
        let rationale = buildRationale(
            brandScore: brandScore,
            productScore: productScore,
            modelHit: modelHit,
            confidence: confidence,
            source: .cpsc
        )

        return RecallMatch(
            itemID: item.id,
            recallID: recall.id,
            source: .cpsc,
            confidence: confidence,
            headline: recall.title,
            rationale: rationale,
            officialURL: recall.officialURL
        )
    }
}

enum RecallMatchDeduplicator {
    static func dedupe(_ matches: [RecallMatch]) -> [RecallMatch] {
        var bestByKey: [String: RecallMatch] = [:]
        for match in matches {
            let key = "\(match.itemID.uuidString)|\(match.recallID)|\(match.source.rawValue)"
            if let existing = bestByKey[key] {
                if match.confidence > existing.confidence {
                    bestByKey[key] = match
                }
            } else {
                bestByKey[key] = match
            }
        }
        return bestByKey.values.sorted { $0.matchedAt > $1.matchedAt }
    }
}

private func tokenOverlap(_ needle: String, _ haystack: String) -> Int {
    let needleTokens = TextNormalization.tokens(needle)
    let hayTokens = TextNormalization.tokens(haystack)
    return needleTokens.intersection(hayTokens).count
}

private func modelOrBarcodeHit(item: NurseryItem, corpus: String) -> Bool {
    if let model = item.modelOrUPC, !model.isEmpty {
        if TextNormalization.containsPhrase(corpus, phrase: model) { return true }
        let digits = model.filter(\.isNumber)
        if digits.count >= 4, TextNormalization.containsPhrase(corpus, phrase: digits) { return true }
        for token in TextNormalization.tokens(model) where token.count >= 4 {
            if TextNormalization.containsPhrase(corpus, phrase: token) { return true }
        }
    }
    if let barcode = item.barcode, !barcode.isEmpty {
        if TextNormalization.containsPhrase(corpus, phrase: barcode) { return true }
    }
    return false
}

private func buildRationale(
    brandScore: Int,
    productScore: Int,
    modelHit: Bool,
    confidence: MatchConfidence,
    source: RecallSource
) -> String {
    var parts: [String] = []
    if brandScore > 0 { parts.append("brand overlap") }
    if productScore > 0 { parts.append("product name overlap") }
    if modelHit { parts.append("model/UPC mention") }
    let agency = source == .cpsc ? "CPSC" : "FDA"
    let level = confidence == .strong ? "Strong" : "Possible"
    let detail = parts.isEmpty ? "keyword similarity" : parts.joined(separator: ", ")
    return "\(level) \(agency) match based on \(detail). Review the official notice before taking action."
}