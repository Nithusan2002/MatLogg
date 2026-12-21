import Foundation
import ImageIO
import Testing
@testable import MatLogg

struct DemoModeTests {
    @MainActor @Test func demoBarcodeRefreshKeepsBundledImageAndNeverNeedsRemoteData() async throws {
        let catalog = try await DemoProductCatalog.load()
        let expected = try #require(catalog.first { $0.barcodeEan == "7044416013141" })
        var loads = 0
        let repo = DemoBarcodeLookupRepository(loadCatalog: { loads += 1; return catalog })
        let cached = try #require(await repo.cached(barcode: "7044416013141", owner: UUID()))
        let refreshed = try #require(try await repo.refresh(cached, manually: false))
        let manual = try #require(try await repo.refresh(cached, manually: true))
        #expect(cached.localImageData == expected.localImageData && cached.localImageData != nil)
        #expect(refreshed.localImageData == expected.localImageData && manual.localImageData == expected.localImageData)
        #expect(refreshed.name == expected.name && refreshed.caloriesPer100g == expected.caloriesPer100g)
        let peanutButter = try #require(try await repo.cached(barcode: "7036110008844", owner: nil))
        let updatedPeanutButter = try #require(try await repo.refresh(peanutButter, manually: true))
        for product in [peanutButter, updatedPeanutButter] {
            #expect(product.saturatedFatGPer100g == 8)
            #expect(product.sugarGPer100g == 9)
            #expect(product.fiberGPer100g == 8)
            #expect(product.saltGPer100g == 0.59)
        }
        #expect(loads == 1)
        #expect(try await repo.cached(barcode: "1000000000000", owner: nil) == nil)
        await #expect(throws: BarcodeLookupFailure.notFound) { _ = try await repo.fetch(barcode: "1000000000000") }
    }

    @Test func kassalappPreviewOnlyChangesMatchedImageLinks() async throws {
        let baseline = try await DemoProductCatalog.load()
        let preview = try await DemoProductCatalog.load(previewKassalappImages: true)
        #expect(preview.filter { $0.imageSource == .kassalapp }.count == 7)
        for product in preview {
            let original = try #require(baseline.first { $0.id == product.id })
            #expect(product.localImageData == original.localImageData)
            #expect(product.nutritionSource == original.nutritionSource)
            #expect(product.caloriesPer100g == original.caloriesPer100g)
            if product.imageSource == .kassalapp {
                let barcode = try #require(product.barcodeEan)
                let url = try #require(product.imageUrl.flatMap(URL.init(string:)))
                #expect(url.host == "bilder.ngdata.no")
                #expect(url.pathComponents.dropFirst().first == barcode)
            }
        }
        #expect(preview.first { $0.barcodeEan == "7038010053368" }?.name == "Jarlsberg Original")
    }

    @Test func missingBundledCatalogFailsWithoutPublishingProducts() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(UUID()).bundle")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let info = try PropertyListSerialization.data(
            fromPropertyList: ["CFBundleIdentifier": "app.matlogg.empty-demo-fixture"],
            format: .xml, options: 0
        )
        try info.write(to: directory.appendingPathComponent("Info.plist"))
        let bundle = try #require(Bundle(url: directory))
        await #expect(throws: (any Error).self) {
            _ = try await DemoProductCatalog.load(bundle: bundle)
        }
    }

    @Test func bundledCatalogHasStableIdentityNutritionAndDecodableProductImages() async throws {
        let products = try await DemoProductCatalog.load()
        let reloaded = try await DemoProductCatalog.load()
        #expect(products.count == 23)
        #expect(products.filter { $0.source == "matvaretabellen" }.count == 16)
        #expect(!products.contains { $0.externalID == "7038010045073" })
        let yoghurt = try #require(products.first { $0.externalID == "01.011" })
        #expect(yoghurt.nutritionSource == .matvaretabellen)
        #expect(yoghurt.fatGPer100g == 3.4)
        #expect(Set(products.map(\.id)).count == products.count)
        #expect(products.map(\.id) == reloaded.map(\.id))
        for product in products {
            #expect(product.nutritionBasis == .per100g)
            if product.source == "matvaretabellen" {
                #expect(product.nutritionSource == .matvaretabellen)
                #expect(product.isVerified)
                continue
            }
            #expect(product.source == "openfoodfacts")
            #expect(product.nutritionSource == .openFoodFacts)
            #expect(product.imageSource == .openFoodFacts)
            #expect(product.nutritionBasis == .per100g)
            #expect(!product.isVerified)
            #expect(product.externalID == product.barcodeEan)
            #expect(product.caloriesPer100g > 0)
            let data = try #require(product.localImageData)
            let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
            #expect(CGImageSourceCreateImageAtIndex(source, 0, nil) != nil)
        }
    }

    @Test func seedingIsPersistentAndResetDoesNotTouchNormalStore() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let normal = try LocalStore(databaseURL: directory.appendingPathComponent("normal.sqlite"))
        let owner = UUID()
        try normal.saveWeightEntry(WeightEntry(userId: owner, date: Date(), weightKg: 81))
        let url = directory.appendingPathComponent("demo.sqlite")
        let demoOwner = UUID()
        let demo = try await DemoDataset.prepare(at: url, userId: demoOwner, products: try await DemoProductCatalog.load())
        let initialCount = try demo.loadAllLogs(userId: demoOwner).count
        #expect(initialCount > 400)
        #expect(try demo.loadAllLogs(userId: owner).isEmpty)
        #expect(try !demo.loadSummary(userId: demoOwner, date: Date()).logs.isEmpty)
        #expect(try demo.loadSavedMeals(userId: demoOwner).count == 8)
        #expect(try demo.getWaterGlasses(userId: demoOwner).count > 200)
        let meals = try demo.loadSavedMeals(userId: demoOwner)
        #expect(meals.allSatisfy { $0.items.count >= 3 })
        #expect(meals.contains { $0.name == "Fredagstaco" && $0.items.count == 6 })
        let catalog = try await DemoProductCatalog.load()
        for meal in meals {
            for item in meal.items {
                let source = try #require(catalog.first { $0.id == item.productId })
                #expect(abs(item.calories - source.caloriesPer100g * item.amountG / 100) < 0.001)
                #expect(item.nutritionSource == source.nutritionSource)
            }
        }
        let today = try demo.loadSummary(userId: demoOwner, date: Date()).logs
        #expect(Set(today.map(\.mealType)) == Set(["frokost", "lunsj", "middag"]))
        let todayWater = try demo.getWaterGlasses(userId: demoOwner).filter {
            Calendar.current.isDateInToday($0.date)
        }
        #expect(todayWater.count == 5)
        for log in try demo.loadAllLogs(userId: demoOwner) {
            let product = try #require(catalog.first { $0.id == log.productId })
            #expect(abs(log.calories - product.caloriesPer100g * log.amountG / 100) < 0.001)
            #expect(log.nutritionSource == product.nutritionSource)
            let fiber = log.additionalNutrition?.fiber ?? 0
            let expected = product.additionalNutrition(forAmount: log.amountG)?.fiber ?? 0
            #expect(abs(fiber - expected) < 0.0001)
        }
        let oats = try #require(catalog.first { $0.externalID == "7044416013141" })
        #expect(!today.contains { $0.productId == oats.id })
        let allLogs = try demo.loadAllLogs(userId: demoOwner)
        #expect(allLogs.contains { ($0.additionalNutrition?.fiber ?? 0) > 0 })
        #expect(allLogs.contains { ($0.additionalNutrition?.saturatedFat ?? 0) > 0 })
        #expect(allLogs.contains { $0.additionalNutrition?.saturatedFat == nil })
        let yesterday = try #require(Calendar.current.date(byAdding: .day, value: -1, to: Date()))
        #expect(try Set(demo.loadSummary(userId: demoOwner, date: yesterday).logs.map(\.mealType)) == Set(["frokost", "lunsj", "middag", "snacks"]))
        let pictured = meals.filter { $0.localImageData != nil }
        #expect(Set(pictured.map(\.name)) == Set(["Yoghurt med havre og bær", "Laks med poteter"]))
        for meal in pictured {
            let data = try #require(meal.localImageData)
            let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
            #expect(CGImageSourceCreateImageAtIndex(source, 0, nil) != nil)
        }
        let weight = WeightEntry(userId: demoOwner, date: Date(), weightKg: 99)
        let previousWeight = try demo.getWeightEntries(userId: demoOwner).first { Calendar.current.isDate($0.date, inSameDayAs: weight.date) }
        try demo.saveWeightEntry(weight)
        let savedWeightID = previousWeight?.id ?? weight.id
        let reopened = try await DemoDataset.prepare(at: url, userId: demoOwner, products: [])
        #expect(try reopened.loadAllLogs(userId: demoOwner).count == initialCount)
        #expect(try reopened.getWeightEntries(userId: demoOwner).contains { $0.id == savedWeightID && $0.weightKg == 99 })
        await #expect(throws: (any Error).self) {
            _ = try await DemoDataset.prepare(at: url, userId: demoOwner, products: [], reset: true)
        }
        #expect(try reopened.getWeightEntries(userId: demoOwner).contains { $0.id == savedWeightID && $0.weightKg == 99 })
        await #expect(throws: (any Error).self) {
            _ = try await DemoDataset.prepare(at: url, userId: demoOwner,
                products: catalog.filter { $0.externalID != "04.342" }, reset: true)
        }
        #expect(try reopened.getWeightEntries(userId: demoOwner).contains { $0.id == savedWeightID && $0.weightKg == 99 })
        let reset = try await DemoDataset.prepare(at: url, userId: demoOwner, products: try await DemoProductCatalog.load(), reset: true)
        #expect(try reset.loadAllLogs(userId: demoOwner).count == initialCount)
        #expect(try !reset.getWeightEntries(userId: demoOwner).contains { $0.id == savedWeightID && $0.weightKg == 99 })
        #expect(try normal.getWeightEntries(userId: owner).first?.weightKg == 81)
    }

    @Test func personalDetailsStayInTheirDefaultsSuite() throws {
        let name = "demo-test-\(UUID())"
        let otherName = "normal-test-\(UUID())"
        let demoDefaults = try #require(UserDefaults(suiteName: name))
        let normalDefaults = try #require(UserDefaults(suiteName: otherName))
        defer {
            demoDefaults.removePersistentDomain(forName: name)
            normalDefaults.removePersistentDomain(forName: otherName)
        }
        let owner = UUID()
        let demo = UserDefaultsPersonalDetailsStore(defaults: demoDefaults)
        let normal = UserDefaultsPersonalDetailsStore(defaults: normalDefaults)
        var details = PersonalDetails.empty
        details.weightKg = 74
        try demo.save(details, userId: owner)
        #expect(try demo.load(userId: owner).weightKg == 74)
        #expect(try normal.load(userId: owner).weightKg == nil)
    }
}

@MainActor
struct DemoContextTests {
    @Test func switchingPreservesNormalIdentityAndBlocksDemoSync() async throws {
        let suite = "selection-\(UUID())"
        let demoSuite = "demo-\(UUID())"
        let selection = try #require(UserDefaults(suiteName: suite))
        let demo = try #require(UserDefaults(suiteName: demoSuite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer {
            selection.removePersistentDomain(forName: suite)
            demo.removePersistentDomain(forName: demoSuite)
            try? FileManager.default.removeItem(at: directory)
        }
        let normalUser = AuthService(defaults: selection).activateLocalProfile()
        let mode = DemoMode(selectionDefaults: selection, demoDefaults: demo, directory: directory)
        await mode.selectDemo(true)
        #expect(mode.isDemo)
        let demoUser = try #require(AuthService(defaults: demo).getActiveLocalProfile())
        #expect(demoUser.id != normalUser.id)
        let initialRevision = mode.revision
        let engine = SyncEngine(databaseService: mode.database, apiService: UnavailableSyncAPIClient(), syncEnabled: { !mode.isDemo })
        engine.updateActiveOwner(demoUser.id)
        let before = await mode.database.fetchPendingEvents(ownerUserId: demoUser.id, limit: 1000)
        let result = await engine.syncPendingEvents(ownerUserId: demoUser.id)
        #expect(!result.success)
        #expect(!engine.isUploadAvailable)
        #expect(result.errorMessage != nil)
        let after = await mode.database.fetchPendingEvents(ownerUserId: demoUser.id, limit: 1000)
        #expect(before.count == after.count)
        await mode.selectDemo(false)
        #expect(!mode.isDemo)
        #expect(mode.revision != initialRevision)
        #expect(AuthService(defaults: selection).getActiveLocalProfile()?.id == normalUser.id)
        await mode.selectDemo(true)
        #expect(AuthService(defaults: demo).getActiveLocalProfile()?.id == demoUser.id)
    }

    @Test func catalogFailureKeepsCurrentContext() async throws {
        let name = "failure-\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let mode = DemoMode(selectionDefaults: defaults, demoDefaults: defaults, directory: FileManager.default.temporaryDirectory, loadCatalog: { throw CocoaError(.fileReadNoSuchFile) })
        let revision = mode.revision
        await mode.selectDemo(true)
        #expect(!mode.isDemo)
        #expect(mode.revision == revision)
        #expect(mode.errorMessage != nil)
        #expect(!mode.isLoading)
    }
}
