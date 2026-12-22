import Foundation
import OSLog

@MainActor
struct KassalappNameSearch: ProductNameSearchService {
    let openFoodFacts: APIService
    let endpoint: URL
    private let logger = Logger(subsystem: "app.spor.mat", category: "NameSearch")
    let publishableKey: String
    var httpClient: any HTTPClientProtocol = URLSessionHTTPClient()

    private struct SearchBody: Encodable {
        let query: String
    }

    func searchProductsByNameOpenFoodFacts(_ query: String, scope: FoodSearchScope) async throws -> [Product] {
        if scope == .norway {
            let candidates = try await resolveCandidates(query)
            if !candidates.isEmpty {
                logger.notice("Kassalapp returned loggable candidates")
                return candidates
            }
            logger.notice("Kassalapp returned no loggable candidates; using Open Food Facts search")
        }
        try Task.checkCancellation()
        let fallback = try await openFoodFacts.searchProductsByNameOpenFoodFacts(query, scope: scope)
        logger.notice("Open Food Facts name search completed: \(fallback.count) candidates")
        return fallback
    }

    private func resolveCandidates(_ query: String) async throws -> [Product] {
        var request = URLRequest(url: endpoint, timeoutInterval: 4)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.httpBody = try JSONEncoder().encode(SearchBody(query: query))

        let response = try? await httpClient.send(request, timeout: 4)
        try Task.checkCancellation()
        if let response { logger.notice("Kassalapp gateway status: \(response.response.statusCode)") }
        guard let response,
              response.response.statusCode == 200,
              response.data.count <= 1024,
              let barcodes = try? JSONDecoder().decode([String].self, from: response.data)
        else { return [] }

        let deadline = Date().addingTimeInterval(5)
        var products: [Product] = []
        var seen: Set<String> = []
        for barcode in barcodes.prefix(5) {
            try Task.checkCancellation()
            let remaining = deadline.timeIntervalSinceNow
            guard remaining > 0 else { break }
            guard [8, 12, 13, 14].contains(barcode.utf8.count),
                  barcode.utf8.allSatisfy({ (48...57).contains($0) }),
                  seen.insert(barcode).inserted else { continue }
            do {
                let product = try await openFoodFacts.searchProductByBarcodeOpenFoodFacts(
                    barcode, timeout: min(2, remaining), retryLimit: 0
                )
                if product.barcodeEan == barcode,
                   FoodSearchMatcher.matches(query: query, name: product.name, brand: product.brand) {
                    products.append(product)
                }
            } catch APIService.APIError.rateLimited {
                break
            } catch is HTTPClientError {
                try Task.checkCancellation()
                break
            } catch {
                try Task.checkCancellation()
            }
        }
        return products
    }
}
