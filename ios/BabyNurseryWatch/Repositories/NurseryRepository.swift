import BabyNurseryWatchCore
import Foundation
import SwiftData

@MainActor
final class NurseryRepository {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func fetchItems() throws -> [NurseryItem] {
        let descriptor = FetchDescriptor<NurseryItemEntity>(
            sortBy: [SortDescriptor(\.sortIndex), SortDescriptor(\.brand)]
        )
        return try context.fetch(descriptor).map(ModelMapping.nurseryItem(from:))
    }

    func replaceAll(_ items: [NurseryItem]) throws {
        let existing = try context.fetch(FetchDescriptor<NurseryItemEntity>())
        for entity in existing {
            context.delete(entity)
        }
        for (index, item) in items.enumerated() {
            context.insert(ModelMapping.entity(from: item, sortIndex: index))
        }
        try context.save()
    }

    func append(_ item: NurseryItem) throws {
        let count = try context.fetchCount(FetchDescriptor<NurseryItemEntity>())
        context.insert(ModelMapping.entity(from: item, sortIndex: count))
        try context.save()
    }
}