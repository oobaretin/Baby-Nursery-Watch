import Foundation
import SwiftData

enum LegacyNurseryStoreMigrator {
    private static let migrationKey = "bnw.swiftdata.migrated"

    @MainActor
    static func migrateIfNeeded(context: ModelContext) {
        guard !UserDefaults.standard.bool(forKey: migrationKey) else { return }

        let legacy = NurseryStore()
        let nurseryRepo = NurseryRepository(context: context)
        let recallRepo = RecallRepository(context: context)

        do {
            let items = legacy.loadItems()
            let matches = legacy.loadMatches()
            if !items.isEmpty {
                try nurseryRepo.replaceAll(items)
            }
            if !matches.isEmpty {
                try recallRepo.replaceAll(matches)
            }
            if let last = legacy.loadLastChecked() {
                try recallRepo.saveLastChecked(last)
            }
            try context.save()
            UserDefaults.standard.set(true, forKey: migrationKey)
        } catch {
            // Keep JSON files; migration retried next launch.
        }
    }
}