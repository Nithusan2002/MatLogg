import Foundation

@MainActor
protocol ProductDetailImageLookup: Sendable {
    func kassalappURL(for barcode: String) async throws -> URL?
    func openFoodFactsURL(for barcode: String) async throws -> URL?
}

/// Caches public image links for this app session. Image bytes use the existing product-image cache.
@MainActor
final class KassalappProductImageLookup: ProductDetailImageLookup {
    private struct Entry {
        let url: URL?
        let expires: Date
    }

    private struct Reply: Decodable {
        let barcode: String
        let imageURL: URL?
    }

    private let endpoint: URL
    private let publishableKey: String
    private let client: any HTTPClientProtocol
    private var entries: [String: Entry] = [:]
    private var pending: [String: Task<URL?, Error>] = [:]

    init(endpoint: URL, publishableKey: String, client: (any HTTPClientProtocol)? = nil) {
        self.endpoint = endpoint
        self.publishableKey = publishableKey
        self.client = client ?? URLSessionHTTPClient()
    }

    func kassalappURL(for barcode: String) async throws -> URL? {
        try await cachedURL(key: "kassalapp:\(barcode)") { try await self.fetchURL(for: barcode) }
    }

    func openFoodFactsURL(for barcode: String) async throws -> URL? {
        try await cachedURL(key: "openfoodfacts:\(barcode)") {
            try await APIService(httpClient: self.client).searchImageByBarcodeOpenFoodFacts(barcode)
        }
    }

    private func cachedURL(key: String, fetch: @escaping @MainActor () async throws -> URL?) async throws -> URL? {
        try Task.checkCancellation()
        if let entry = entries[key], entry.expires > Date() { return entry.url }
        if let task = pending[key] { return try await task.value }

        let task = Task { try await fetch() }
        pending[key] = task
        defer { pending[key] = nil }
        let url = try await task.value
        if entries.count >= 200, let oldest = entries.min(by: { $0.value.expires < $1.value.expires })?.key {
            entries.removeValue(forKey: oldest)
        }
        let lifetime: TimeInterval = url == nil ? 600 : 6 * 60 * 60
        entries[key] = Entry(url: url, expires: Date().addingTimeInterval(lifetime))
        return url
    }

    private func fetchURL(for barcode: String) async throws -> URL? {
        guard try ProductBarcodeParser.lookupBarcode(fromManualInput: barcode) == barcode else {
            throw ProductBarcodeParserError.invalidGTIN
        }
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(["barcode": barcode])
        let reply = try await client.send(request, timeout: 4)
        guard reply.response.statusCode == 200, reply.data.count <= 2048 else {
            throw HTTPClientError.invalidResponse
        }
        let decoded = try JSONDecoder().decode(Reply.self, from: reply.data)
        guard decoded.barcode == barcode,
              decoded.imageURL.map({ Self.matches($0, barcode: barcode) }) ?? true else {
            throw HTTPClientError.invalidResponse
        }
        return decoded.imageURL
    }

    nonisolated static func matches(_ url: URL, barcode: String) -> Bool {
        url.scheme == "https" && url.host == "bilder.ngdata.no" &&
            url.user == nil && url.password == nil && url.port == nil &&
            url.path.hasPrefix("/\(barcode)/")
    }
}
