import Foundation
import SwiftData

@Model
final class NurseryItemEntity {
    @Attribute(.unique) var id: UUID
    var categoryRaw: String
    var brand: String
    var productName: String
    var modelOrUPC: String?
    var barcode: String?
    var notes: String?
    var createdAt: Date
    var updatedAt: Date
    var sortIndex: Int

    init(
        id: UUID = UUID(),
        categoryRaw: String,
        brand: String,
        productName: String,
        modelOrUPC: String? = nil,
        barcode: String? = nil,
        notes: String? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        sortIndex: Int = 0
    ) {
        self.id = id
        self.categoryRaw = categoryRaw
        self.brand = brand
        self.productName = productName
        self.modelOrUPC = modelOrUPC
        self.barcode = barcode
        self.notes = notes
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.sortIndex = sortIndex
    }
}

@Model
final class RecallMatchEntity {
    @Attribute(.unique) var id: UUID
    var itemID: UUID
    var recallID: String
    var sourceRaw: String
    var confidenceRaw: String
    var headline: String
    var rationale: String
    var officialURLString: String?
    var matchedAt: Date
    var isRead: Bool
    var isDismissed: Bool

    init(
        id: UUID = UUID(),
        itemID: UUID,
        recallID: String,
        sourceRaw: String,
        confidenceRaw: String,
        headline: String,
        rationale: String,
        officialURLString: String? = nil,
        matchedAt: Date = Date(),
        isRead: Bool = false,
        isDismissed: Bool = false
    ) {
        self.id = id
        self.itemID = itemID
        self.recallID = recallID
        self.sourceRaw = sourceRaw
        self.confidenceRaw = confidenceRaw
        self.headline = headline
        self.rationale = rationale
        self.officialURLString = officialURLString
        self.matchedAt = matchedAt
        self.isRead = isRead
        self.isDismissed = isDismissed
    }
}

@Model
final class AppSettingsEntity {
    @Attribute(.unique) var singletonKey: String
    var lastCheckedAt: Date?

    init(singletonKey: String = "default", lastCheckedAt: Date? = nil) {
        self.singletonKey = singletonKey
        self.lastCheckedAt = lastCheckedAt
    }
}