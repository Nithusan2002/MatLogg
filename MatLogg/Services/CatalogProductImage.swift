import CoreGraphics
import Foundation

nonisolated struct CatalogProductImageRequest: Equatable, Sendable {
    let barcode: String
    let storedOFFURL: URL?
    let storedKassalappURL: URL?

    init?(product: Product) {
        guard product.source == "openfoodfacts", product.localImageData == nil,
              let barcode = product.barcodeEan,
              (try? ProductBarcodeParser.lookupBarcode(fromManualInput: barcode)) == barcode else { return nil }
        self.barcode = barcode
        let storedURL = product.imageUrl.flatMap(URL.init(string:))
        storedOFFURL = product.imageSource == .kassalapp ? nil : storedURL
        if product.imageSource == .kassalapp, let storedURL,
           KassalappProductImageLookup.matches(storedURL, barcode: barcode) {
            storedKassalappURL = storedURL
        } else {
            storedKassalappURL = nil
        }
    }
}

struct CatalogProductImage {
    let url: URL
    let pixels: CGImage
    let source: ImageSource
}

@MainActor
enum CatalogProductImageResolver {
    static func load(_ request: CatalogProductImageRequest, using lookup: any ProductDetailImageLookup,
                     images: any ProductImageRepository, maximumPixelSize: Int) async -> CatalogProductImage? {
        guard !Task.isCancelled else { return nil }
        let currentKassalappURL = try? await lookup.kassalappURL(for: request.barcode)
        for url in [currentKassalappURL, request.storedKassalappURL].compactMap({ $0 }) {
            guard !Task.isCancelled else { return nil }
            if let pixels = try? await images.pixels(for: url, maximumPixelSize: maximumPixelSize),
               !Task.isCancelled {
                return CatalogProductImage(url: url, pixels: pixels, source: .kassalapp)
            }
            if currentKassalappURL == request.storedKassalappURL { break }
        }
        guard !Task.isCancelled else { return nil }
        if let url = request.storedOFFURL,
           let pixels = try? await images.pixels(for: url, maximumPixelSize: maximumPixelSize),
           !Task.isCancelled {
            return CatalogProductImage(url: url, pixels: pixels, source: .openFoodFacts)
        }
        guard !Task.isCancelled,
              let url = try? await lookup.openFoodFactsURL(for: request.barcode), url != request.storedOFFURL,
              !Task.isCancelled,
              let pixels = try? await images.pixels(for: url, maximumPixelSize: maximumPixelSize),
              !Task.isCancelled else { return nil }
        return CatalogProductImage(url: url, pixels: pixels, source: .openFoodFacts)
    }
}
