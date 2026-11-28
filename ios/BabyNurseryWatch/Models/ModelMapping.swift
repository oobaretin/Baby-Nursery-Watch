import BabyNurseryWatchCore
import Foundation

enum ModelMapping {
    static func nurseryItem(from entity: NurseryItemEntity) -> NurseryItem {
        NurseryItem(
            id: entity.id,
            category: ItemCategory(rawValue: entity.categoryRaw) ?? .other,
            brand: entity.brand,
            productName: entity.productName,
            modelOrUPC: entity.modelOrUPC,
            barcode: entity.barcode,
            notes: entity.notes,
            createdAt: entity.createdAt,
            updatedAt: entity.updatedAt
        )
    }

    static func entity(from item: NurseryItem, sortIndex: Int) -> NurseryItemEntity {
        NurseryItemEntity(
            id: item.id,
            categoryRaw: item.category.rawValue,
            brand: item.brand,
            productName: item.productName,
            modelOrUPC: item.modelOrUPC,
            barcode: item.barcode,
            notes: item.notes,
            createdAt: item.createdAt,
            updatedAt: item.updatedAt,
            sortIndex: sortIndex
        )
    }

    static func recallMatch(from entity: RecallMatchEntity) -> RecallMatch {
        RecallMatch(
            id: entity.id,
            itemID: entity.itemID,
            recallID: entity.recallID,
            source: RecallSource(rawValue: entity.sourceRaw) ?? .fdaFood,
            confidence: MatchConfidence(rawValue: entity.confidenceRaw) ?? .possible,
            headline: entity.headline,
            rationale: entity.rationale,
            officialURL: entity.officialURLString.flatMap(URL.init(string:)),
            matchedAt: entity.matchedAt,
            isRead: entity.isRead,
            isDismissed: entity.isDismissed
        )
    }

    static func entity(from match: RecallMatch) -> RecallMatchEntity {
        RecallMatchEntity(
            id: match.id,
            itemID: match.itemID,
            recallID: match.recallID,
            sourceRaw: match.source.rawValue,
            confidenceRaw: match.confidence.rawValue,
            headline: match.headline,
            rationale: match.rationale,
            officialURLString: match.officialURL?.absoluteString,
            matchedAt: match.matchedAt,
            isRead: match.isRead,
            isDismissed: match.isDismissed
        )
    }
}