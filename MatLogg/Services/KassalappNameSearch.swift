import Foundation
import OSLog

@MainActor
struct KassalappNameSearch: ProductNameSearchService {
    let openFoodFacts: APIService
    let endpoint: URL
    private let logger = Logger(subsystem: "app.spor.mat", category: "NameSearch")
    let publishableKey: String
    var includesProductImages = false
    var httpClient: any HTTPClientProtocol = URLSessionHTTPClient()

    private struct SearchBody: Encodable {
        let query: String
        let includeImages: Bool
    }

    private struct Candidate: Decodable {
        let barcode: String
        let imageURL: URL?
    }

    func searchProductsByNameOpenFoodFacts(_ query: String, scope: FoodSearchScope) async throws -> [Product] {
        guard scope == .norway else {
            return try await openFoodFacts.searchProductsByNameOpenFoodFacts(query, scope: scope)
        }
        guard !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }

        var primaryError: Error?
        do {
            let products = try await openFoodFacts.searchProductsByNameOpenFoodFacts(
                query, scope: scope, retryLimit: 1, retryInvalidResponse: true
            )
            try Task.checkCancellation()
            let matches = products.filter {
                FoodSearchMatcher.matches(query: query, name: $0.name, brand: $0.brand)
            }
            if !matches.isEmpty { return matches }
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            try Task.checkCancellation()
            primaryError = error
        }

        try Task.checkCancellation()
        logger.notice("No loggable Open Food Facts name results; trying Kassalapp")
        do {
            let candidates = try await resolveCandidates(query)
            if candidates.isEmpty, let primaryError { throw primaryError }
            return candidates
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            try Task.checkCancellation()
            throw primaryError ?? error
        }
    }

    private func resolveCandidates(_ query: String) async throws -> [Product] {
        var request = URLRequest(url: endpoint, timeoutInterval: 4)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.httpBody = try JSONEncoder().encode(SearchBody(query: query, includeImages: includesProductImages))

        let response = try await httpClient.send(request, timeout: 4)
        try Task.checkCancellation()
        let status = response.response.statusCode
        if status == 429 { throw APIService.APIError.rateLimited(retryAfterSeconds: nil) }
        guard status == 200 else { throw APIService.APIError.serverError(status) }
        guard response.data.count <= 8192 else { throw HTTPClientError.invalidResponse }
        let decoder = JSONDecoder()
        guard let candidates = (try? decoder.decode([Candidate].self, from: response.data))
            ?? (try? decoder.decode([String].self, from: response.data))?.map({
                Candidate(barcode: $0, imageURL: nil)
            })
        else { throw HTTPClientError.invalidResponse }

        let deadline = Date().addingTimeInterval(5)
        var products: [Product] = []
        var seen: Set<String> = []
        var lookupFailure: Error?
        for candidate in candidates.prefix(5) {
            let barcode = candidate.barcode
            try Task.checkCancellation()
            let remaining = deadline.timeIntervalSinceNow
            guard remaining > 0 else { break }
            guard [8, 12, 13, 14].contains(barcode.utf8.count),
                  barcode.utf8.allSatisfy({ (48...57).contains($0) }),
                  seen.insert(barcode).inserted else { continue }
            do {
                var product = try await openFoodFacts.searchProductByBarcodeOpenFoodFacts(
                    barcode, timeout: min(2, remaining), retryLimit: 0
                )
                if product.barcodeEan == barcode,
                   FoodSearchMatcher.matches(query: query, name: product.name, brand: product.brand) {
                    if includesProductImages, let url = candidate.imageURL,
                       url.scheme == "https", url.host == "bilder.ngdata.no",
                       url.user == nil, url.password == nil, url.port == nil {
                        product.applyKassalappImage(url)
                    }
                    products.append(product)
                }
            } catch is CancellationError {
                throw CancellationError()
            } catch let error as APIService.APIError {
                switch error {
                case .rateLimited:
                    if products.isEmpty { throw error }
                    return products
                case .serverError(404), .incompleteProductData, .unclearPreparationData:
                    break
                default:
                    lookupFailure = error
                }
            } catch let error as HTTPClientError {
                try Task.checkCancellation()
                if products.isEmpty { throw error }
                return products
            } catch {
                try Task.checkCancellation()
                lookupFailure = error
            }
        }
        if products.isEmpty, let lookupFailure { throw lookupFailure }
        return products
    }
}
