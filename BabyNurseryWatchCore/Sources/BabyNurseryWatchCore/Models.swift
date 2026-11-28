import Foundation

public enum ItemCategory: String, Codable, CaseIterable, Sendable {
    case formula
    case babyFood
    case bottle
    case gear
    case other

    public var displayName: String {
        switch self {
        case .formula: "Formula"
        case .babyFood: "Baby food"
        case .bottle: "Bottle"
        case .gear: "Nursery gear"
        case .other: "Other"
        }
    }
}

public enum MatchConfidence: String, Codable, CaseIterable, Sendable, Comparable {
    case possible
    case strong

    public static func < (lhs: MatchConfidence, rhs: MatchConfidence) -> Bool {
        lhs.sortOrder < rhs.sortOrder
    }

    private var sortOrder: Int {
        switch self {
        case .possible: 0
        case .strong: 1
        }
    }
}

public enum RecallSource: String, Codable, CaseIterable, Sendable {
    case fdaFood
    case fdaDevice
    case cpsc

    public var displayName: String {
        switch self {
        case .fdaFood: "FDA · Food"
        case .fdaDevice: "FDA · Device"
        case .cpsc: "CPSC"
        }
    }
}

public struct NurseryItem: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var category: ItemCategory
    public var brand: String
    public var productName: String
    public var modelOrUPC: String?
    public var barcode: String?
    public var notes: String?
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        category: ItemCategory,
        brand: String,
        productName: String,
        modelOrUPC: String? = nil,
        barcode: String? = nil,
        notes: String? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.category = category
        self.brand = brand
        self.productName = productName
        self.modelOrUPC = modelOrUPC
        self.barcode = barcode
        self.notes = notes
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct RecallRecord: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let source: RecallSource
    public let title: String
    public let summary: String
    public let brandHints: [String]
    public let productHints: [String]
    public let officialURL: URL?
    public let publishedAt: Date?

    public init(
        id: String,
        source: RecallSource,
        title: String,
        summary: String,
        brandHints: [String],
        productHints: [String],
        officialURL: URL? = nil,
        publishedAt: Date? = nil
    ) {
        self.id = id
        self.source = source
        self.title = title
        self.summary = summary
        self.brandHints = brandHints
        self.productHints = productHints
        self.officialURL = officialURL
        self.publishedAt = publishedAt
    }
}

public struct RecallMatch: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let itemID: UUID
    public let recallID: String
    public let source: RecallSource
    public let confidence: MatchConfidence
    public let headline: String
    public let rationale: String
    public let officialURL: URL?
    public let matchedAt: Date
    public var isRead: Bool
    public var isDismissed: Bool

    public init(
        id: UUID = UUID(),
        itemID: UUID,
        recallID: String,
        source: RecallSource,
        confidence: MatchConfidence,
        headline: String,
        rationale: String,
        officialURL: URL? = nil,
        matchedAt: Date = Date(),
        isRead: Bool = false,
        isDismissed: Bool = false
    ) {
        self.id = id
        self.itemID = itemID
        self.recallID = recallID
        self.source = source
        self.confidence = confidence
        self.headline = headline
        self.rationale = rationale
        self.officialURL = officialURL
        self.matchedAt = matchedAt
        self.isRead = isRead
        self.isDismissed = isDismissed
    }

    private enum CodingKeys: String, CodingKey {
        case id, itemID, recallID, source, confidence, headline, rationale
        case officialURL, matchedAt, isRead, isDismissed
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        itemID = try container.decode(UUID.self, forKey: .itemID)
        recallID = try container.decode(String.self, forKey: .recallID)
        source = try container.decode(RecallSource.self, forKey: .source)
        confidence = try container.decode(MatchConfidence.self, forKey: .confidence)
        headline = try container.decode(String.self, forKey: .headline)
        rationale = try container.decode(String.self, forKey: .rationale)
        officialURL = try container.decodeIfPresent(URL.self, forKey: .officialURL)
        matchedAt = try container.decode(Date.self, forKey: .matchedAt)
        isRead = try container.decodeIfPresent(Bool.self, forKey: .isRead) ?? false
        isDismissed = try container.decodeIfPresent(Bool.self, forKey: .isDismissed) ?? false
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(itemID, forKey: .itemID)
        try container.encode(recallID, forKey: .recallID)
        try container.encode(source, forKey: .source)
        try container.encode(confidence, forKey: .confidence)
        try container.encode(headline, forKey: .headline)
        try container.encode(rationale, forKey: .rationale)
        try container.encodeIfPresent(officialURL, forKey: .officialURL)
        try container.encode(matchedAt, forKey: .matchedAt)
        try container.encode(isRead, forKey: .isRead)
        try container.encode(isDismissed, forKey: .isDismissed)
    }
}

public enum NurseryItemStatus: String, Sendable {
    case clear
    case review
}

public struct NurseryItemWithStatus: Identifiable, Sendable {
    public let item: NurseryItem
    public let status: NurseryItemStatus
    public let highestConfidence: MatchConfidence?

    public var id: UUID { item.id }

    public init(item: NurseryItem, matches: [RecallMatch]) {
        self.item = item
        let itemMatches = matches.filter { $0.itemID == item.id && !$0.isDismissed }
        if itemMatches.isEmpty {
            status = .clear
            highestConfidence = nil
        } else {
            status = .review
            highestConfidence = itemMatches.map(\.confidence).max()
        }
    }
}