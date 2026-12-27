import Combine
import Foundation
import Testing
@testable import MatLogg

@MainActor
struct RenderPresentationTests {
    @Test func selectionUsesLogIDsAndSupportsGroupsRefreshAndDateReset() async throws {
        let repository = RenderLogRepository()
        let logs = LogViewModel(repository: repository)
        let screen = LogScreenViewModel(logs: logs, includesEmptyMeals: true)
        let owner = UUID(), date = Date(), food = product("Brød")
        let first = log(owner: owner, product: food, date: date, time: 10, calories: 100)
        let second = log(owner: owner, product: food, date: date, time: 20, calories: 200)
        let lunch = log(owner: owner, product: food, date: date, time: 30, calories: 300, meal: "lunsj")
        repository.logs = [first, second, lunch]
        await logs.loadSelectedSummary(userId: owner, date: date)
        screen.beginSelection()
        screen.toggleSelection(first.id)
        #expect(screen.selectedLogs.map(\.id) == [first.id])
        screen.toggleGroup("frokost")
        #expect(screen.selectedLogIDs == [first.id, second.id])
        screen.toggleGroup()
        #expect(screen.selectedLogIDs == [first.id, second.id, lunch.id])
        #expect(screen.canSaveSelection)
        repository.logs = [second, lunch]
        await logs.loadSelectedSummary(userId: owner, date: date)
        #expect(screen.selectedLogIDs == [second.id, lunch.id])
        screen.toggleGroup()
        #expect(screen.selectedLogs.isEmpty)
        #expect(!screen.canSaveSelection)
        screen.toggleSelection(second.id)
        let tomorrow = try #require(Calendar.current.date(byAdding: .day, value: 1, to: date))
        await logs.loadSelectedSummary(userId: owner, date: tomorrow)
        #expect(!screen.isSelecting)
        #expect(screen.selectedLogIDs.isEmpty)
    }

    @Test func mealSelectionLimitDoesNotLimitBatchDeletion() async {
        let repository = RenderLogRepository()
        let logs = LogViewModel(repository: repository)
        let screen = LogScreenViewModel(logs: logs)
        let owner = UUID(), date = Date(), food = product("Brød")
        repository.logs = (0..<51).map { log(owner: owner, product: food, date: date, time: Double($0), calories: 100) }
        await logs.loadSelectedSummary(userId: owner, date: date)
        screen.beginSelection()
        screen.toggleGroup()
        #expect(screen.selectedLogs.count == 51)
        #expect(!screen.canSaveSelection)
        screen.toggleSelection(repository.logs[0].id)
        #expect(screen.canSaveSelection)
        screen.endSelection()
        #expect(!screen.isSelecting)
        #expect(screen.selectedLogIDs.isEmpty)
    }

    @Test func searchKeepsMealTotalsAndIDsAndUpdatesAfterDataChanges() async throws {
        let repository = RenderLogRepository()
        let owner = UUID(), date = Date()
        let bread = product("Brød"), milk = product("Melk")
        let first = log(owner: owner, product: bread, date: date, time: 20, calories: 120)
        let second = log(owner: owner, product: milk, date: date, time: 10, calories: 80)
        let lunch = log(owner: owner, product: milk, date: date, time: 30, calories: 40, meal: "lunsj")
        repository.logs = [first, lunch, second]
        repository.products = [bread.id: bread, milk.id: milk]
        let logs = LogViewModel(repository: repository)
        let screen = LogScreenViewModel(logs: logs, mealFilter: "frokost")
        await logs.loadSelectedSummary(userId: owner, date: date)
        #expect(screen.presentation.groups.first?.logs.map(\.id) == [second.id, first.id])
        screen.searchText = "BRØD"
        #expect(screen.presentation.groups.first?.logs.map(\.id) == [first.id])
        #expect(screen.presentation.mealLogs.count == 2)
        #expect(screen.presentation.totals.calories == 200)
        screen.mealFilter = "lunsj"
        #expect(screen.presentation.groups.isEmpty)
        #expect(screen.presentation.totals.calories == 40)
        screen.searchText = ""
        #expect(screen.presentation.groups.first?.logs.map(\.id) == [lunch.id])
        repository.logs = [second]
        await logs.loadSelectedSummary(userId: owner, date: date)
        #expect(screen.presentation.mealLogs.isEmpty)
        screen.mealFilter = nil
        #expect(screen.presentation.groups.first?.logs.map(\.id) == [second.id])
        await logs.loadSelectedSummary(userId: nil, date: date)
        #expect(screen.presentation.groups.isEmpty)
        #expect(screen.names.isEmpty)
        #expect(screen.presentation.totals.calories == 0)
    }

    @Test func oldDiaryRowsExposeCatalogImagesOnlyForEligibleProducts() async throws {
        let repository = RenderLogRepository()
        let owner = UUID()
        let date = try #require(Calendar.current.date(byAdding: .day, value: -45, to: Date()))
        let catalog = Product(name: "Katalogvare", barcodeEan: "12345670", source: "openfoodfacts",
                              caloriesPer100g: 200, proteinGPer100g: 10, carbsGPer100g: 20, fatGPer100g: 5)
        let custom = Product(name: "Min matvare", barcodeEan: "12345670", source: "user",
                             caloriesPer100g: 100, proteinGPer100g: 10, carbsGPer100g: 20, fatGPer100g: 5)
        let archived = log(owner: owner, product: catalog, date: date, time: 20, calories: 175)
        repository.logs = [archived, log(owner: owner, product: custom, date: date, time: 30, calories: 100)]
        repository.products = [catalog.id: catalog, custom.id: custom]
        let logs = LogViewModel(repository: repository)
        let screen = LogScreenViewModel(logs: logs)

        await logs.loadSelectedSummary(userId: owner, date: date)
        #expect(screen.catalogImages[catalog.id]?.barcode == "12345670")
        #expect(screen.catalogImages[custom.id] == nil)
        #expect(screen.presentation.mealLogs.first?.calories == 175)

        await logs.loadSelectedSummary(userId: nil, date: date)
        #expect(screen.catalogImages.isEmpty)
    }

    @Test func dailyLogIncludesEmptyMealsAndSearchKeepsDayTotals() async {
        let repository = RenderLogRepository()
        let owner = UUID(), date = Date()
        let bread = product("Brød")
        let breakfast = log(owner: owner, product: bread, date: date, time: 10, calories: 120)
        let lunch = log(owner: owner, product: bread, date: date, time: 20, calories: 80, meal: "lunsj")
        repository.logs = [breakfast, lunch]
        repository.products = [bread.id: bread]
        let logs = LogViewModel(repository: repository)
        let screen = LogScreenViewModel(logs: logs, includesEmptyMeals: true)
        await logs.loadSelectedSummary(userId: owner, date: date)
        #expect(screen.presentation.groups.map(\.mealType) == LogSummaryService.mealOrder)
        #expect(screen.presentation.groups.map { $0.logs.count } == [1, 1, 0, 0])
        #expect(screen.presentation.totals.calories == 200)
        screen.searchText = "Ingen treff"
        #expect(screen.presentation.groups.isEmpty)
        #expect(screen.presentation.totals.calories == 200)
        screen.searchText = ""
        repository.logs = []
        await logs.loadSelectedSummary(userId: owner, date: date)
        #expect(screen.presentation.groups.count == 4)
        #expect(screen.presentation.groups.allSatisfy { $0.logs.isEmpty })
        #expect(screen.presentation.totals.calories == 0)
    }

    @Test func receiptAndTodayUpdatesDoNotInvalidateLogScreenOrRecalculateGroups() async {
        let repository = RenderLogRepository()
        let logs = LogViewModel(repository: repository)
        let screen = LogScreenViewModel(logs: logs)
        let receipt = LogDeletionReceiptViewModel(logs: logs)
        var screenChanges = 0, receiptChanges = 0, groupChanges = 0
        let screenToken = screen.objectWillChange.sink { screenChanges += 1 }
        let receiptToken = receipt.objectWillChange.sink { receiptChanges += 1 }
        let groupToken = screen.$presentation.dropFirst().sink { _ in groupChanges += 1 }
        logs.dismissDeletionReceipt()
        await logs.loadTodaysSummary(userId: UUID())
        #expect(screenChanges == 0)
        #expect(groupChanges == 0)
        #expect(receiptChanges == 0) // Empty receipt assignments are deduplicated.
        await logs.loadMealProductImages(for: [])
        #expect(groupChanges == 0)
        withExtendedLifetime((screenToken, receiptToken, groupToken)) {}
    }

    @Test func amountTypingDoesNotPublishProductDetailChanges() {
        let model = ProductDetailViewModel(product: product("Brød"), repository: RenderBarcodeRepository())
        var productChanges = 0, amountChanges = 0
        let productToken = model.objectWillChange.sink { productChanges += 1 }
        let amountToken = model.amountModel.objectWillChange.sink { amountChanges += 1 }
        model.amountModel.text = "75"
        #expect(amountChanges > 0)
        #expect(productChanges == 0)
        #expect(model.nutrition(for: model.amountModel.amount).calories == 75)
        withExtendedLifetime((productToken, amountToken)) {}
    }

    @Test func savedMealPresentationKeepsDomainIDsWhenReorderedRemovedAndUpdated() {
        let owner = UUID()
        let first = mealItem("Brød", index: 1), second = mealItem("Melk", index: 0)
        let meal = SavedMeal(userId: owner, name: "Frokost", items: [first, second])
        let model = SavedMealItemsViewModel(meal: meal)
        #expect(model.sortedItems.map(\.id) == [second.id, first.id])
        #expect(model.subtitle == "2 varer · Melk, Brød")
        model.removed.insert(second.id)
        #expect(model.visibleItems.map(\.id) == [first.id])
        var moved = first
        moved.sortIndex = -1
        var updated = meal
        updated.items = [second, moved]
        model.update(updated)
        #expect(model.sortedItems.map(\.id) == [first.id, second.id])
        #expect(model.visibleItems.map(\.id) == [first.id])
        #expect(model.subtitle == "2 varer · Brød, Melk")
        model.removed.remove(second.id)
        #expect(model.visibleItems.map(\.id) == [first.id, second.id])
    }

    @Test func weightLoadingDoesNotInvalidateGoalProjection() async {
        let health = HealthProfileViewModel(repository: RenderHealthRepository())
        let goal = ProgressGoalViewModel(health: health)
        var healthChanges = 0, goalChanges = 0
        let healthToken = health.objectWillChange.sink { healthChanges += 1 }
        let goalToken = goal.objectWillChange.sink { goalChanges += 1 }
        await health.loadWeightEntries(userId: UUID())
        #expect(healthChanges > 0)
        #expect(goalChanges == 0)
        withExtendedLifetime((healthToken, goalToken)) {}
    }

    private func product(_ name: String) -> Product {
        Product(name: name, source: "manual", caloriesPer100g: 100, proteinGPer100g: 10,
                carbsGPer100g: 20, fatGPer100g: 5)
    }
    private func log(owner: UUID, product: Product, date: Date, time: Double,
                     calories: Float, meal: String = "frokost") -> FoodLog {
        FoodLog(userId: owner, productId: product.id, mealType: meal, amountG: 100,
                loggedDate: date, loggedTime: Date(timeIntervalSince1970: time),
                calories: calories, proteinG: 10, carbsG: 20, fatG: 5)
    }
    private func mealItem(_ name: String, index: Int) -> SavedMealItem {
        SavedMealItem(productId: UUID(), productName: name, amountG: 100,
            calories: 100, proteinG: 10, carbsG: 20, fatG: 5, nutritionSource: .user, sortIndex: index)
    }
}

@MainActor
private final class RenderLogRepository: FoodLogRepository {
    var logs: [FoodLog] = []
    var products: [UUID: Product] = [:]
    func loadAllLogs(userId: UUID) async -> [FoodLog] { logs.filter { $0.userId == userId } }
    func loadSummary(userId: UUID, date: Date) async -> DailySummary {
        DailySummary.summaries(userId: userId, dates: [date], logs: logs)[0]
    }
    func getProduct(_ id: UUID) async -> Product? { products[id] }
    func saveLogs(_ logs: [FoodLog]) async throws {}
    func deleteLogs(_ ids: [UUID]) async throws {}
    func saveLog(_ log: FoodLog) async throws {}
    func deleteLog(_ id: UUID) async throws {}
}

@MainActor
private struct RenderBarcodeRepository: BarcodeLookupRepository {
    func cached(barcode: String, owner: UUID?) async -> Product? { nil }
    func fetch(barcode: String) async throws -> Product { throw BarcodeLookupFailure.unavailable }
    func refresh(_ product: Product, manually: Bool) async throws -> Product? { nil }
}

@MainActor
private struct RenderHealthRepository: HealthProfileRepository {
    func latestGoal(userId: UUID) async -> Goal? { nil }
    func saveGoal(_ goal: Goal) async throws {}
    func saveWeightEntry(_ entry: WeightEntry) async throws {}
    func deleteWeightEntry(_ id: UUID) async throws {}
    func getWeightEntries(userId: UUID) async -> [WeightEntry] { [] }
}
