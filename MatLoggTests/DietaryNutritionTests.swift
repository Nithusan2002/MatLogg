import Foundation
import HealthKit
import Testing
@testable import MatLogg

@MainActor
struct DietaryNutritionTests {
    @Test func everyDietaryTypeUsesItsExpectedUnitAndDistinctIdentifier() throws {
        #expect(HealthDataKind.allCases.count == 40) // 39 dietary types plus body mass.
        var identifiers = Set<String>()
        for kind in HealthDataKind.allCases {
            let record = HealthExportRecord(id: kind.rawValue, kind: kind, revision: 1, eventID: UUID(),
                pending: true, type: .upsert, value: 1, timestamp: Date())
            let sample = try AppleHealthKitClient.makeSample(record)
            #expect(identifiers.insert(sample.quantityType.identifier).inserted)
            let unit: HKUnit = kind == .energy ? .kilocalorie() : kind == .weight ? .gramUnit(with: .kilo)
                : kind == .water ? .literUnit(with: .milli) : .gram()
            #expect(sample.quantity.doubleValue(for: unit) == 1)
        }
    }

    @Test func optionalValuesPreserveZeroUnitsAndPreparationWithoutGuessing() {
        let raw: [String: Double] = ["fiber_100g": 0, "salt_100g": 1, "vitamin-c_100g": 0.012,
            "iron_prepared_100g": 0.001, "fiber_prepared_100g": 2, "water_100g": 80,
            "calcium_100g": -1, "zinc_100g": .infinity]
        let sold = DietaryNutrients.openFoodFacts(raw, prepared: false)
        #expect(sold == ["fiber": 0, "sodium": 0.4, "vitaminC": 0.012])
        #expect(DietaryNutrients.openFoodFacts(raw, prepared: true) == ["iron": 0.001, "fiber": 2])
        #expect(DietaryNutrients.openFoodFacts(["sodium_100g": 0, "salt_100g": 1], prepared: false)["sodium"] == 0)
        let values = DietaryNutrients.matvaretabellen([
            ["nutrientId": "Vit C", "quantity": 12, "unit": "mg"],
            ["nutrientId": "Vit B12", "quantity": 4, "unit": "µg"],
            ["nutrientId": "Fiber", "quantity": 0, "unit": "g"],
            ["nutrientId": "Fe", "quantity": 2, "unit": "IU"],
            ["nutrientId": "Ca", "unit": "mg"],
            ["nutrientId": "Vann", "quantity": 80, "unit": "g"]])
        #expect(values == ["vitaminC": 0.012, "vitaminB12": 0.000004, "fiber": 0])
        #expect(DietaryNutrients.scaled(values, by: 0.5)?["vitaminC"] == 0.006)
    }

    @Test func offBarcodeAndSearchRetainAdditionalNutrientsForBothPreparations() async throws {
        for prepared in [false, true] {
            let suffix = prepared ? "_prepared_100g" : "_100g"
            let client = NutritionHTTPClientStub { request, _ in
                let url = try #require(request.url)
                let product = """
                {"code":"7039010081320","product_name":"Test","nutrition_data_prepared_per":"100ml","nutriments":{"energy-kcal\(suffix)":100,"proteins\(suffix)":1,"carbohydrates\(suffix)":2,"fat\(suffix)":3,"vitamin-c\(suffix)":0.012,"iron\(suffix)":0.001,"fiber\(suffix)":0,"salt\(suffix)":1}}
                """
                let body = url.path.contains("search.pl") ? "{\"products\":[\(product)]}" : "{\"status\":\"success\",\"product\":\(product)}"
                return (try #require(HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)), Data(body.utf8))
            }
            let api = APIService(httpClient: client)
            let barcode = try await api.searchProductByBarcodeOpenFoodFacts("7039010081320")
            let search = try #require(try await api.searchProductsByNameOpenFoodFacts("Test").first)
            for product in [barcode, search] {
                #expect(product.additionalNutrientsPer100 == ["vitaminC": 0.012, "iron": 0.001, "fiber": 0, "sodium": 0.4])
                #expect(product.additionalNutrients(amount: 50)["vitaminC"] == 0.006)
                #expect(product.nutritionPreparation == (prepared ? NutritionPreparation.prepared : NutritionPreparation.asSold))
            }
        }
    }

    @Test func legacyHistoryUsesBundledMicronutrientsAndCapturesApprovedSnapshot() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("nutrition-history-\(UUID()).sqlite")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = try LocalStore(databaseURL: url, healthWritesEnabled: true)
        let foods = try await MatvaretabellenService().fetchCommonFoods()
        let food = try #require(foods.first { $0.additionalNutrientsPer100?["vitaminC"] ?? 0 > 0 })
        var legacy = FoodSearchCatalog.product(food)
        legacy.additionalNutrientsPer100 = nil
        try store.cacheCatalogProduct(legacy)
        let owner = UUID(), day = Date().addingTimeInterval(-365 * 86400)
        try store.saveLog(FoodLog(userId: owner, productId: legacy.id, mealType: "lunsj", amountG: 100,
            nutritionSource: .matvaretabellen, loggedDate: day, loggedTime: day,
            calories: legacy.caloriesPer100g, proteinG: legacy.proteinGPer100g,
            carbsG: legacy.carbsGPer100g, fatG: legacy.fatGPer100g))
        var settings = HealthIntegrationSettings()
        settings.connectionID = UUID(); settings.shareNutrition = true
        try store.setHealthSettings(settings, owner: owner)
        let storage = LocalHealthExportStorage(store: store)
        let preview = try await storage.previewHealthHistory(owner: owner,
            request: HealthHistoryRequest(start: .distantPast, end: Date(), nutrition: true, weight: false))
        #expect(preview.reconstructedFoodCount == 1 && preview.sampleCount > 7)
        _ = try await storage.queueHealthHistory(owner: owner, preview: preview)
        let reopened = try LocalStore(databaseURL: url, healthWritesEnabled: true)
        let entry = try #require(try reopened.loadAllLogs(userId: owner).first)
        #expect(entry.additionalNutrients?["vitaminC"] == food.additionalNutrientsPer100?["vitaminC"])
        #expect(entry.additionalNutrientsReconstructed == true)
        #expect(entry.loggedTime == day && entry.calories == legacy.caloriesPer100g)
    }

    @Test func bundledCatalogProvidesMicronutrientsAndLegacyProductsStillDecode() async throws {
        let foods = try await MatvaretabellenService().fetchCommonFoods()
        let food = try #require(foods.first { $0.additionalNutrientsPer100?["vitaminC"] ?? 0 > 0 })
        let product = FoodSearchCatalog.product(food)
        #expect(product.availableAdditionalNutrients["vitaminC"] != nil)
        #expect(product.additionalNutrients(amount: 50)["vitaminC"] == product.availableAdditionalNutrients["vitaminC"].map { $0 / 2 })
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(product)) as? [String: Any])
        json.removeValue(forKey: "additionalNutrientsPer100")
        let legacy = try JSONDecoder().decode(Product.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(legacy.additionalNutrientsPer100 == nil)
        #expect(legacy.availableAdditionalNutrients["fiber"] == legacy.fiberGPer100g.map(Double.init))
    }
}

@MainActor
private final class NutritionHTTPClientStub: HTTPClientProtocol {
    private let handler: (URLRequest, TimeInterval) throws -> (HTTPURLResponse, Data)
    init(handler: @escaping (URLRequest, TimeInterval) throws -> (HTTPURLResponse, Data)) { self.handler = handler }
    func send(_ request: URLRequest, timeout: TimeInterval) async throws -> HTTPClientResponse {
        let (response, data) = try handler(request, timeout)
        return HTTPClientResponse(data: data, response: response)
    }
}
