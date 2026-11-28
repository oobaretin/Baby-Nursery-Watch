import BabyNurseryWatchCore
import Foundation

final class NurseryStore {
    private let fileManager = FileManager.default
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private var baseURL: URL {
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("BabyNurseryWatch", isDirectory: true)
        try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    func loadItems() -> [NurseryItem] {
        load([NurseryItem].self, file: "items.json") ?? []
    }

    func saveItems(_ items: [NurseryItem]) {
        save(items, file: "items.json")
    }

    func loadMatches() -> [RecallMatch] {
        load([RecallMatch].self, file: "matches.json") ?? []
    }

    func saveMatches(_ matches: [RecallMatch]) {
        save(matches, file: "matches.json")
    }

    func loadLastChecked() -> Date? {
        load(Date.self, file: "lastChecked.json")
    }

    func saveLastChecked(_ date: Date?) {
        save(date, file: "lastChecked.json")
    }

    private func load<T: Decodable>(_ type: T.Type, file: String) -> T? {
        let url = baseURL.appendingPathComponent(file)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? decoder.decode(type, from: data)
    }

    private func save<T: Encodable>(_ value: T, file: String) {
        let url = baseURL.appendingPathComponent(file)
        guard let data = try? encoder.encode(value) else { return }
        try? data.write(to: url, options: .atomic)
    }
}