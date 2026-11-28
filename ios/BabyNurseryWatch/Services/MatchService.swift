import BabyNurseryWatchCore
import Foundation

struct MatchService {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchGovernmentRecalls() async throws -> [RecallRecord] {
        async let food = fetchFDA(source: .fdaFood, path: "food")
        async let device = fetchFDA(source: .fdaDevice, path: "device")
        async let cpsc = fetchCPSC()
        let combined = try await food + device + cpsc
        return combined
    }

    private func fetchFDA(source: RecallSource, path: String) async throws -> [RecallRecord] {
        guard let url = URL(string: "https://api.fda.gov/\(path)/enforcement.json?limit=100") else {
            return []
        }
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse, (200 ... 299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try FDAEnforcementParser.parse(data: data, source: source)
    }

    private func fetchCPSC() async throws -> [RecallRecord] {
        guard let url = URL(string: "https://www.saferproducts.gov/RestWebServices/Recall?format=json&RecallDescription=child") else {
            return []
        }
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse, (200 ... 299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try CPSCRecallParser.parseJSONArray(data: data)
    }
}