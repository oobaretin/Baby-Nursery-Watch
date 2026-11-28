import Foundation
import SwiftData

@MainActor
enum PersistenceController {
    static let shared: ModelContainer = {
        let schema = Schema([
            NurseryItemEntity.self,
            RecallMatchEntity.self,
            AppSettingsEntity.self,
        ])
        let configuration = ModelConfiguration("BabyNurseryWatch", isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("SwiftData container failed: \(error)")
        }
    }()

    static var mainContext: ModelContext {
        shared.mainContext
    }
}