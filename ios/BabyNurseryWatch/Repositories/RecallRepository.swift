import BabyNurseryWatchCore
import Foundation
import SwiftData

@MainActor
final class RecallRepository {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func fetchMatches() throws -> [RecallMatch] {
        let descriptor = FetchDescriptor<RecallMatchEntity>(
            sortBy: [SortDescriptor(\.matchedAt, order: .reverse)]
        )
        return try context.fetch(descriptor).map(ModelMapping.recallMatch(from:))
    }

    func replaceAll(_ matches: [RecallMatch]) throws {
        let existing = try context.fetch(FetchDescriptor<RecallMatchEntity>())
        for entity in existing {
            context.delete(entity)
        }
        for match in matches {
            context.insert(ModelMapping.entity(from: match))
        }
        try context.save()
    }

    func updateMatch(_ match: RecallMatch) throws {
        let id = match.id
        var descriptor = FetchDescriptor<RecallMatchEntity>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1
        guard let entity = try context.fetch(descriptor).first else { return }
        entity.isRead = match.isRead
        entity.isDismissed = match.isDismissed
        entity.confidenceRaw = match.confidence.rawValue
        try context.save()
    }

    func loadLastChecked() -> Date? {
        let key = "default"
        var descriptor = FetchDescriptor<AppSettingsEntity>(
            predicate: #Predicate { $0.singletonKey == key }
        )
        descriptor.fetchLimit = 1
        return (try? context.fetch(descriptor).first)?.lastCheckedAt
    }

    func saveLastChecked(_ date: Date?) throws {
        let key = "default"
        var descriptor = FetchDescriptor<AppSettingsEntity>(
            predicate: #Predicate { $0.singletonKey == key }
        )
        descriptor.fetchLimit = 1
        let settings: AppSettingsEntity
        if let existing = try context.fetch(descriptor).first {
            settings = existing
        } else {
            settings = AppSettingsEntity()
            context.insert(settings)
        }
        settings.lastCheckedAt = date
        try context.save()
    }
}