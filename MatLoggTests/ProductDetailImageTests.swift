import CoreGraphics
import Foundation
import Testing
@testable import MatLogg

@MainActor
struct ProductDetailImageTests {
    private static let barcode = "12345670"
    private static let kassalapp = URL(string: "https://bilder.ngdata.no/12345670/meny/large.jpg")!
    private static let off = URL(string: "https://images.openfoodfacts.org/example.jpg")!

    @Test
    func usableKassalappImageWinsWithoutChangingProduct() async throws {
        let original = product()
        let model = ProductDetailViewModel(product: original, repository: DetailImageBarcodeStub())
        let lookup = DetailImageLookupStub(preferred: Self.kassalapp, fallback: Self.off)
        await model.loadCatalogImage(using: lookup, images: try DetailImagePixelsStub())
        #expect(model.catalogImage?.source == .kassalapp)
        #expect(model.catalogImage?.url == Self.kassalapp)
        #expect(model.catalogImage?.pixels != nil)
        #expect(model.product.imageUrl == original.imageUrl)
        #expect(model.product.caloriesPer100g == original.caloriesPer100g)
    }

    @Test(arguments: [false, true])
    func missingOrBrokenKassalappImageFallsBackToOFF(broken: Bool) async throws {
        let model = ProductDetailViewModel(product: product(), repository: DetailImageBarcodeStub())
        let lookup = DetailImageLookupStub(preferred: broken ? Self.kassalapp : nil, fallback: nil)
        await model.loadCatalogImage(using: lookup, images: try DetailImagePixelsStub(failsAt: broken ? Self.kassalapp : nil))
        #expect(model.catalogImage?.source == .openFoodFacts)
        #expect(model.catalogImage?.url == Self.off)
    }

    @Test(arguments: [false, true])
    func missingOrBrokenStoredOFFImageCanBeRecovered(hasStoredImage: Bool) async throws {
        let refreshed = try #require(URL(string: "https://images.openfoodfacts.org/newer.jpg"))
        let model = ProductDetailViewModel(
            product: product(hasImage: hasStoredImage), repository: DetailImageBarcodeStub()
        )
        let lookup = DetailImageLookupStub(preferred: nil, fallback: refreshed)
        await model.loadCatalogImage(using: lookup, images: try DetailImagePixelsStub(failsAt: Self.off))
        #expect(model.catalogImage?.source == .openFoodFacts)
        #expect(model.catalogImage?.url == refreshed)
        #expect(lookup.fallbackCalls == 1)
    }

    @Test
    func OFFFallbackFetchesOnlyImageMetadataAndChecksExactBarcode() async throws {
        let endpoint = try #require(URL(string: "https://staging.example.invalid/image"))
        let client = DetailImageHTTPStub([
            #"{"product":{"code":"12345670","image_front_url":"https://images.openfoodfacts.org/example.jpg"}}"#,
            #"{"product":{"code":"00000000","image_front_url":"https://images.openfoodfacts.org/example.jpg"}}"#
        ])
        let lookup = KassalappProductImageLookup(endpoint: endpoint, publishableKey: "synthetic", client: client)
        #expect(try await lookup.openFoodFactsURL(for: Self.barcode) == Self.off)
        let queryItems = client.lastURL.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) }?.queryItems
        #expect(queryItems?.first(where: { $0.name == "fields" })?.value == "code,image_front_url")
        #expect(try await lookup.openFoodFactsURL(for: Self.barcode) == Self.off)
        #expect(client.requests == 1)
        await #expect(throws: HTTPClientError.invalidResponse) {
            _ = try await lookup.openFoodFactsURL(for: "1234567890128")
        }
    }

    @Test
    func olderKassalappOnlyRecordCanRecoverOFFImageWithoutWritingProduct() async throws {
        let original = product(source: .kassalapp)
        let model = ProductDetailViewModel(product: original, repository: DetailImageBarcodeStub())
        let lookup = DetailImageLookupStub(preferred: nil, fallback: Self.off)
        await model.loadCatalogImage(using: lookup, images: try DetailImagePixelsStub(failsAt: Self.kassalapp))
        #expect(model.catalogImage?.source == .openFoodFacts)
        #expect(model.catalogImage?.url == Self.off)
        #expect(model.product.imageUrl == original.imageUrl)
    }

    @Test
    func earlierBetaImageCanBeReusedWhenNoNewKassalappURLIsAvailable() async throws {
        let savedProduct = product(source: .kassalapp)
        let request = try #require(CatalogProductImageRequest(product: savedProduct))
        let lookup = DetailImageLookupStub(preferred: nil, fallback: Self.off)
        let result = await CatalogProductImageResolver.load(
            request, using: lookup, images: try DetailImagePixelsStub(), maximumPixelSize: 160
        )
        #expect(result?.url == Self.kassalapp)
        #expect(result?.source == .kassalapp)
        #expect(lookup.fallbackCalls == 0)
    }

    @Test(arguments: [false, true])
    func privateProductsAndLocalPhotosSkipExternalImageLookup(hasLocalPhoto: Bool) async throws {
        let original = hasLocalPhoto ? product(localImageData: Data([1, 2, 3])) : product(productSource: "user")
        let model = ProductDetailViewModel(product: original, repository: DetailImageBarcodeStub())
        let lookup = DetailImageLookupStub(preferred: Self.kassalapp, fallback: Self.off)
        await model.loadCatalogImage(using: lookup, images: try DetailImagePixelsStub())
        #expect(model.catalogImage == nil)
        #expect(lookup.calls == 0)
    }

    @Test(arguments: [false, true])
    func historyThumbnailUsesExactBarcodeAndFallbackWithoutChangingTheSavedLog(fails: Bool) async throws {
        let savedProduct = product()
        let history = FoodLog(
            userId: UUID(), productId: savedProduct.id, mealType: "frokost", amountG: 100,
            loggedDate: Date(timeIntervalSince1970: 1_700_000_000),
            loggedTime: Date(timeIntervalSince1970: 1_700_000_100),
            calories: 195, proteinG: 10, carbsG: 20, fatG: 7
        )
        let request = try #require(CatalogProductImageRequest(product: savedProduct))
        let lookup = DetailImageLookupStub(preferred: Self.kassalapp, fallback: nil)
        let image = await CatalogProductImageResolver.load(
            request, using: lookup, images: try DetailImagePixelsStub(failsAt: fails ? Self.kassalapp : nil),
            maximumPixelSize: 160
        )
        #expect(lookup.lastBarcode == Self.barcode)
        #expect(image?.source == (fails ? .openFoodFacts : .kassalapp))
        #expect(image?.url == (fails ? Self.off : Self.kassalapp))
        #expect(history.productId == savedProduct.id)
        #expect(history.calories == 195)
    }

    @Test
    func cachesMatchedImageAndRejectsWrongBarcode() async throws {
        let endpoint = try #require(URL(string: "https://staging.example.invalid/image"))
        let client = DetailImageHTTPStub([
            #"{"barcode":"12345670","imageURL":"https://bilder.ngdata.no/12345670/meny/large.jpg"}"#,
            #"{"barcode":"00000000","imageURL":"https://bilder.ngdata.no/00000000/meny/large.jpg"}"#
        ])
        let lookup = KassalappProductImageLookup(endpoint: endpoint, publishableKey: "synthetic", client: client)
        #expect(try await lookup.kassalappURL(for: Self.barcode) == Self.kassalapp)
        #expect(try await lookup.kassalappURL(for: Self.barcode) == Self.kassalapp)
        #expect(client.requests == 1)
        await #expect(throws: HTTPClientError.invalidResponse) {
            _ = try await lookup.kassalappURL(for: "1234567890128")
        }
    }

    private func product(source: ImageSource = .openFoodFacts, productSource: String = "openfoodfacts", hasImage: Bool = true, localImageData: Data? = nil) -> Product {
        Product(name: "Testprodukt", barcodeEan: Self.barcode, source: productSource,
                caloriesPer100g: 220, proteinGPer100g: 11, carbsGPer100g: 26, fatGPer100g: 8,
                localImageData: localImageData,
                imageUrl: hasImage ? (source == .kassalapp ? Self.kassalapp : Self.off).absoluteString : nil,
                nutritionSource: .openFoodFacts, imageSource: source)
    }
}

@MainActor
private final class DetailImageLookupStub: ProductDetailImageLookup {
    let preferred: URL?
    let fallback: URL?
    private(set) var calls = 0
    private(set) var lastBarcode: String?
    private(set) var fallbackCalls = 0

    init(preferred: URL?, fallback: URL?) {
        self.preferred = preferred
        self.fallback = fallback
    }

    func kassalappURL(for barcode: String) async throws -> URL? {
        calls += 1
        lastBarcode = barcode
        return preferred
    }

    func openFoodFactsURL(for barcode: String) async throws -> URL? {
        fallbackCalls += 1
        return fallback
    }
}

private struct DetailImagePixelsStub: ProductImageRepository {
    let image: CGImage
    let failsAt: URL?

    init(failsAt: URL? = nil) throws {
        self.failsAt = failsAt
        let context = try #require(CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8,
            bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        image = try #require(context.makeImage())
    }

    func data(for url: URL) async throws -> Data { throw URLError(.badServerResponse) }
    func pixels(for url: URL, maximumPixelSize: Int) async throws -> CGImage {
        if url == failsAt { throw URLError(.cannotDecodeContentData) }
        return image
    }
}

@MainActor
private final class DetailImageHTTPStub: HTTPClientProtocol {
    private var bodies: [String]
    private(set) var requests = 0
    private(set) var lastURL: URL?
    init(_ bodies: [String]) { self.bodies = bodies }

    func send(_ request: URLRequest, timeout: TimeInterval) async throws -> HTTPClientResponse {
        requests += 1
        let url = try #require(request.url)
        lastURL = url
        let response = try #require(HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil))
        let body = try #require(bodies.first)
        bodies.removeFirst()
        return HTTPClientResponse(data: Data(body.utf8), response: response)
    }
}

@MainActor
private struct DetailImageBarcodeStub: BarcodeLookupRepository {
    func cached(barcode: String, owner: UUID?) async -> Product? { nil }
    func fetch(barcode: String) async throws -> Product { throw BarcodeLookupFailure.unavailable }
    func refresh(_ product: Product, manually: Bool) async throws -> Product? { nil }
}
