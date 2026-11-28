import BabyNurseryWatchCore
import Foundation

struct BackendClient {
    struct MatchRequest: Encodable {
        let items: [NurseryItem]
    }

    struct MatchResponse: Decodable {
        let matches: [RecallMatch]
        let recallsFetchedAt: String?
    }

    struct RegisterDeviceRequest: Encodable {
        let deviceToken: String
        let bundleId: String
        let isPro: Bool
        let optIn: Bool
    }

    func fetchCachedRecalls(baseURL: String) async throws -> [RecallRecord] {
        let root = normalizedBase(baseURL)
        guard let url = URL(string: "\(root)/v1/recalls") else { throw URLError(.badURL) }
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse, (200 ... 299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode([RecallRecord].self, from: data)
    }

    func postMatch(baseURL: String, items: [NurseryItem]) async throws -> [RecallMatch] {
        let root = normalizedBase(baseURL)
        guard let url = URL(string: "\(root)/v1/match") else { throw URLError(.badURL) }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(MatchRequest(items: items))
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200 ... 299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        let decoded = try JSONDecoder().decode(MatchResponse.self, from: data)
        return decoded.matches
    }

    func registerDevice(baseURL: String, token: String, isPro: Bool, optIn: Bool) async throws {
        let root = normalizedBase(baseURL)
        guard let url = URL(string: "\(root)/v1/devices/register") else { throw URLError(.badURL) }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body = RegisterDeviceRequest(
            deviceToken: token,
            bundleId: "com.babynurserywatch.app",
            isPro: isPro,
            optIn: optIn
        )
        request.httpBody = try JSONEncoder().encode(body)
        let (_, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200 ... 299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
    }

    private func normalizedBase(_ baseURL: String) -> String {
        var value = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        while value.hasSuffix("/") { value.removeLast() }
        return value
    }
}