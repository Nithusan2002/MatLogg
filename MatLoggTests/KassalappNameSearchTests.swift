import Foundation
import Testing
@testable import MatLogg

@MainActor
struct KassalappNameSearchTests {
    @Test(arguments: [200, 429, 503])
    func invalidOrUnavailableHostedSearchFallsBack(status: Int) async throws {
        let endpoint = try #require(URL(string: "https://search.example.invalid/functions/v1/product-name-search"))
        let client = SearchHTTPStub(hostedStatus: status)
        let provider = KassalappNameSearch(
            openFoodFacts: APIService(httpClient: client),
            endpoint: endpoint,
            publishableKey: "synthetic",
            httpClient: client
        )
        let result = try await provider.searchProductsByNameOpenFoodFacts("grandiosa", scope: .norway)
        #expect(result.isEmpty)
        #expect(client.requests.map { $0.url?.host } == ["search.example.invalid", "no.openfoodfacts.org"])
        let first = try #require(client.requests.first)
        #expect(first.httpMethod == "POST")
        #expect(first.url?.query == nil)
        #expect(first.value(forHTTPHeaderField: "apikey") == "synthetic")
        let body = try #require(first.httpBody)
        let payload = try JSONDecoder().decode([String: String].self, from: body)
        #expect(payload == ["query": "grandiosa"])
    }
}

private final class SearchHTTPStub: HTTPClientProtocol {
    let hostedStatus: Int
    private(set) var requests: [URLRequest] = []

    init(hostedStatus: Int) {
        self.hostedStatus = hostedStatus
    }

    func send(_ request: URLRequest, timeout: TimeInterval) async throws -> HTTPClientResponse {
        requests.append(request)
        let url = try #require(request.url)
        let hosted = url.host == "search.example.invalid"
        let response = try #require(HTTPURLResponse(
            url: url, statusCode: hosted ? hostedStatus : 200, httpVersion: nil, headerFields: nil
        ))
        let body = hosted ? "invalid" : #"{"products":[]}"#
        return HTTPClientResponse(data: Data(body.utf8), response: response)
    }
}
