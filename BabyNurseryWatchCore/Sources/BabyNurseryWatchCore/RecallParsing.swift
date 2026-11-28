import Foundation

/// Lightweight parsers for government recall JSON shapes used by the app and Worker.
public enum FDAEnforcementParser {
    public struct Row: Decodable {
        public let recall_number: String?
        public let product_description: String?
        public let recalling_firm: String?
        public let reason_for_recall: String?
        public let code_info: String?
        public let report_date: String?

        enum CodingKeys: String, CodingKey {
            case recall_number
            case product_description
            case recalling_firm
            case reason_for_recall
            case code_info
            case report_date
        }
    }

    public struct Response: Decodable {
        public let results: [Row]?
    }

    public static func parse(data: Data, source: RecallSource) throws -> [RecallRecord] {
        let decoded = try JSONDecoder().decode(Response.self, from: data)
        return (decoded.results ?? []).compactMap { row in
            let id = row.recall_number ?? UUID().uuidString
            let title = row.product_description ?? "FDA enforcement action"
            let summary = [row.reason_for_recall, row.code_info].compactMap { $0 }.joined(separator: " ")
            let brand = row.recalling_firm ?? ""
            return RecallRecord(
                id: "fda-\(source.rawValue)-\(id)",
                source: source,
                title: title,
                summary: summary.isEmpty ? title : summary,
                brandHints: brand.isEmpty ? [] : [brand],
                productHints: [title],
                officialURL: URL(string: "https://api.fda.gov/food/enforcement.json?search=recall_number:\(id)"),
                publishedAt: FDAEnforcementParser.parseDate(row.report_date)
            )
        }
    }

    static func parseDate(_ raw: String?) -> Date? {
        guard let raw else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd"
        return formatter.date(from: raw)
    }
}

public enum CPSCRecallParser {
    public struct Recall: Decodable {
        public let RecallID: Int?
        public let Title: String?
        public let Description: String?
        public let URL: String?
        public let Products: [Product]?
        public let Manufacturers: [Manufacturer]?
        public let RecallDate: String?
    }

    public struct Product: Decodable {
        public let Name: String?
        public let Model: String?
    }

    public struct Manufacturer: Decodable {
        public let Name: String?
    }

    public static func parseJSONArray(data: Data) throws -> [RecallRecord] {
        let rows = try JSONDecoder().decode([Recall].self, from: data)
        return rows.map(mapRecall)
    }

    private static func mapRecall(_ row: Recall) -> RecallRecord {
        let id = String(row.RecallID ?? 0)
        let title = row.Title ?? "CPSC recall"
        let products = row.Products?.compactMap(\.Name) ?? []
        let models = row.Products?.compactMap(\.Model) ?? []
        let brands = row.Manufacturers?.compactMap(\.Name) ?? []
        return RecallRecord(
            id: "cpsc-\(id)",
            source: .cpsc,
            title: title,
            summary: row.Description ?? title,
            brandHints: brands,
            productHints: products + models,
            officialURL: row.URL.flatMap(URL.init(string:)),
            publishedAt: parseCPSCDate(row.RecallDate)
        )
    }

    private static func parseCPSCDate(_ raw: String?) -> Date? {
        guard let raw else { return nil }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = formatter.date(from: raw) { return d }
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: raw)
    }
}