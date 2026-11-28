import Foundation

struct OpenFoodFactsProduct: Decodable {
    let product: Product?

    struct Product: Decodable {
        let product_name: String?
        let brands: String?
        let code: String?
    }
}

struct OpenFoodFactsClient {
    func lookup(barcode: String) async throws -> (brand: String, name: String) {
        let trimmed = barcode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: "https://world.openfoodfacts.org/api/v2/product/\(trimmed).json") else {
            throw URLError(.badURL)
        }
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse, (200 ... 299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        let decoded = try JSONDecoder().decode(OpenFoodFactsProduct.self, from: data)
        guard let product = decoded.product else {
            throw URLError(.cannotDecodeContentData)
        }
        let brand = product.brands?.components(separatedBy: ",").first?.trimmingCharacters(in: .whitespaces) ?? "Unknown brand"
        let name = product.product_name?.trimmingCharacters(in: .whitespaces) ?? "Scanned item"
        return (brand, name)
    }
}