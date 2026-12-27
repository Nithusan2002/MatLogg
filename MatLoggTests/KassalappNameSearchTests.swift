import Foundation
import Testing
@testable import MatLogg

@MainActor
struct KassalappNameSearchTests {
    @Test(arguments: [false, true])
    func loggableOpenFoodFactsMatchSkipsKassalapp(afterRetry: Bool) async throws {
        let replies: [SearchHTTPStub.Reply] = afterRetry
            ? [.init(503), .init(200, Self.loggableSearch)]
            : [.init(200, Self.loggableSearch)]
        let client = SearchHTTPStub(replies)
        let result = try await provider(client).searchProductsByNameOpenFoodFacts("grandiosa", scope: .norway)
        #expect(result.map(\.barcodeEan) == ["12345670"])
        #expect(client.hosts == Array(repeating: "no.openfoodfacts.org", count: replies.count))
    }

    @Test(arguments: [
        #"{"products":[]}"#,
        #"{"products":[{"product_name":"Grandiosa","nutriments":{"energy-kcal_100g":220}}]}"#,
        #"{"products":[{"product_name":"Different pizza","nutriments":{"energy-kcal_100g":220,"proteins_100g":11,"carbohydrates_100g":26,"fat_100g":8}}]}"#
    ])
    func noLoggableMatchingOpenFoodFactsResultsUsesKassalapp(body: String) async throws {
        let client = SearchHTTPStub([.init(200, body), .init(200, #"["12345670"]"#), .init(200, Self.loggableBarcode)])
        let result = try await provider(client).searchProductsByNameOpenFoodFacts("grandiosa", scope: .norway)
        #expect(result.map(\.barcodeEan) == ["12345670"])
        #expect(client.hosts == ["no.openfoodfacts.org", "search.example.invalid", "world.openfoodfacts.org"])
        let gateway = try #require(client.requests.dropFirst().first)
        #expect(gateway.httpMethod == "POST")
        #expect(gateway.url?.query == nil)
        #expect(gateway.value(forHTTPHeaderField: "apikey") == "synthetic")
        let body = try #require(gateway.httpBody)
        let payload = try #require(JSONSerialization.jsonObject(with: body) as? [String: Any])
        #expect(payload["query"] as? String == "grandiosa")
    }

    @Test
    func fallsBackAfterExactlyOneOpenFoodFactsRetry() async throws {
        let client = SearchHTTPStub([.init(503), .init(502), .init(200, #"["12345670"]"#), .init(200, Self.loggableBarcode)])
        let result = try await provider(client).searchProductsByNameOpenFoodFacts("grandiosa", scope: .norway)
        #expect(result.map(\.barcodeEan) == ["12345670"])
        #expect(client.hosts == ["no.openfoodfacts.org", "no.openfoodfacts.org",
                                 "search.example.invalid", "world.openfoodfacts.org"])
    }

    @Test
    func fallbackCanUseImageForMatchingBarcode() async throws {
        let candidates = """
            [{"barcode":"12345670","imageURL":"https://bilder.ngdata.no/12345670/kmh/large.jpg"}]
            """
        let client = SearchHTTPStub([.init(200, #"{"products":[]}"#), .init(200, candidates),
                                     .init(200, Self.loggableBarcode)])
        var search = try provider(client)
        search.includesProductImages = true
        let result = try await search.searchProductsByNameOpenFoodFacts("grandiosa", scope: .norway)
        let product = try #require(result.first)
        #expect(product.barcodeEan == "12345670")
        #expect(product.imageSource == .kassalapp)
        #expect(product.nutritionSource == .openFoodFacts)
    }

    @Test
    func invalidOpenFoodFactsResponseUsesTheRetryBeforeFallback() async throws {
        let client = SearchHTTPStub([.init(200, "{"), .init(200, "{"),
                                     .init(200, #"["12345670"]"#), .init(200, Self.loggableBarcode)])
        let result = try await provider(client).searchProductsByNameOpenFoodFacts("grandiosa", scope: .norway)
        #expect(result.map(\.barcodeEan) == ["12345670"])
        #expect(client.hosts == ["no.openfoodfacts.org", "no.openfoodfacts.org",
                                 "search.example.invalid", "world.openfoodfacts.org"])
    }

    @Test
    func emptyFallbackPreservesPrimaryFailure() async throws {
        let client = SearchHTTPStub([.init(503), .init(502), .init(200, "[]")])
        do {
            _ = try await provider(client).searchProductsByNameOpenFoodFacts("grandiosa", scope: .norway)
            Issue.record("Expected OFF failure")
        } catch APIService.APIError.serverError(let status) {
            #expect(status == 502)
        }
        #expect(client.hosts == ["no.openfoodfacts.org", "no.openfoodfacts.org", "search.example.invalid"])
    }

    @Test
    func gatewayFailureAfterEmptyPrimaryIsNotAnEmptyResult() async throws {
        let client = SearchHTTPStub([.init(200, #"{"products":[]}"#), .init(503)])
        do {
            _ = try await provider(client).searchProductsByNameOpenFoodFacts("grandiosa", scope: .norway)
            Issue.record("Expected gateway failure")
        } catch APIService.APIError.serverError(let status) {
            #expect(status == 503)
        }
        #expect(client.hosts == ["no.openfoodfacts.org", "search.example.invalid"])
    }

    @Test
    func cancellationDoesNotStartFallback() async throws {
        let client = SearchHTTPStub([.init(-1)])
        await #expect(throws: CancellationError.self) {
            _ = try await provider(client).searchProductsByNameOpenFoodFacts("grandiosa", scope: .norway)
        }
        #expect(client.hosts == ["no.openfoodfacts.org"])
    }

    @Test
    func globalOpenFoodFactsKeepsExistingRetryPolicy() async throws {
        let client = SearchHTTPStub([.init(503), .init(502), .init(200, Self.loggableSearch)])
        let result = try await provider(client).searchProductsByNameOpenFoodFacts("grandiosa", scope: .global)
        #expect(result.map(\.barcodeEan) == ["12345670"])
        #expect(client.hosts == Array(repeating: "world.openfoodfacts.org", count: 3))
    }

    private func provider(_ client: SearchHTTPStub) throws -> KassalappNameSearch {
        KassalappNameSearch(
            openFoodFacts: APIService(httpClient: client, sleep: { _ in }),
            endpoint: try #require(URL(string: "https://search.example.invalid/functions/v1/product-name-search")),
            publishableKey: "synthetic",
            httpClient: client
        )
    }

    private static let loggableProduct = """
        {"code":"12345670","product_name":"Grandiosa","nutriments":{
        "energy-kcal_100g":220,"proteins_100g":11,"carbohydrates_100g":26,"fat_100g":8}}
        """
    private static let loggableSearch = "{\"products\":[\(loggableProduct)]}"
    private static let loggableBarcode = "{\"status\":\"success\",\"product\":\(loggableProduct)}"
}

private final class SearchHTTPStub: HTTPClientProtocol {
    struct Reply {
        let status: Int
        let body: String

        init(_ status: Int, _ body: String = "{}") {
            self.status = status
            self.body = body
        }
    }

    private var replies: [Reply]
    private(set) var requests: [URLRequest] = []
    var hosts: [String] { requests.compactMap { $0.url?.host } }

    init(_ replies: [Reply]) {
        self.replies = replies
    }

    func send(_ request: URLRequest, timeout: TimeInterval) async throws -> HTTPClientResponse {
        requests.append(request)
        let reply = try #require(replies.first)
        replies.removeFirst()
        if reply.status == -1 { throw CancellationError() }
        let url = try #require(request.url)
        let response = try #require(HTTPURLResponse(
            url: url, statusCode: reply.status, httpVersion: nil, headerFields: nil
        ))
        return HTTPClientResponse(data: Data(reply.body.utf8), response: response)
    }
}
