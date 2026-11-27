import Foundation
import Combine

nonisolated struct MealReuseItem: Identifiable, Sendable {
    let original: FoodLog
    let product: Product
    var amountText: String
    var id: UUID { original.id }
    var name: String { product.name }
    var source: String { product.nutritionSource.rawValue }

    var amountG: Float? {
        let normalized = amountText.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        guard let value = Float(normalized), value.isFinite, value > 0, value <= 10_000 else { return nil }
        return value
    }
}

nonisolated struct MealReuseSuggestion: Identifiable, Sendable {
    let mealType: String
    var items: [MealReuseItem]
    fileprivate let contextID: UUID
    var id: String { mealType }
    var title: String {
        switch mealType {
        case "frokost": return "Frokosten fra i går?"
        case "lunsj": return "Lunsjen fra i går?"
        case "middag": return "Middagen fra i går?"
        default: return "Kveldsmaten fra i går?"
        }
    }
}

struct MealReuseReceipt: Identifiable {
    let id = UUID()
    let mealType: String
    let logIDs: [UUID]
    let userId: UUID
    let date: Date
    var title: String {
        switch mealType {
        case "frokost": return "Frokost"
        case "lunsj": return "Lunsj"
        case "middag": return "Middag"
        default: return "Kveldsmat"
        }
    }
}

@MainActor
final class MealReuseViewModel: ObservableObject {
    @Published private(set) var suggestions: [MealReuseSuggestion] = []
    @Published private(set) var draft: MealReuseSuggestion?
    @Published private(set) var isSaving = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var receipt: MealReuseReceipt?

    private let repository: any FoodLogRepository
    private let calendar: Calendar
    private let now: () -> Date
    private var userId: UUID?
    private var day: Date?
    private var contextID = UUID()
    private var loadID = UUID()
    private var dismissed: Set<String> = []

    init(repository: any FoodLogRepository, calendar: Calendar = .current, now: @escaping () -> Date = Date.init) {
        self.repository = repository
        self.calendar = calendar
        self.now = now
    }

    var isDraftValid: Bool {
        guard let draft else { return false }
        return !draft.items.isEmpty && draft.items.allSatisfy { $0.amountG != nil }
    }

    /// Invalidate in-flight reads and remove account data synchronously at logout.
    func reset() {
        contextID = UUID()
        loadID = UUID()
        userId = nil
        day = nil
        suggestions = []
        draft = nil
        receipt = nil
        errorMessage = nil
        dismissed = []
        // A write already in progress retains its lock until its completion.
    }

    func load(userId: UUID, date: Date? = nil) async {
        let targetDay = calendar.startOfDay(for: date ?? now())
        if self.userId != userId || day != targetDay {
            contextID = UUID()
            self.userId = userId
            day = targetDay
            dismissed = []
            suggestions = []
            draft = nil
            receipt = nil
            errorMessage = nil
        }
        let requestID = UUID()
        loadID = requestID
        let context = contextID
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: targetDay),
              let tomorrow = calendar.date(byAdding: .day, value: 1, to: targetDay) else { return }
        let logs: [FoodLog]
        do { logs = try await repository.loadLogs(userId: userId, from: yesterday, before: tomorrow) }
        catch {
            guard loadID == requestID, contextID == context, !Task.isCancelled else { return }
            errorMessage = "Kunne ikke hente registreringene. Prøv igjen."
            return
        }
        let products: [UUID: Product]
        do { products = try await repository.getProducts(Set(logs.map(\.productId))) }
        catch {
            guard loadID == requestID, contextID == context, !Task.isCancelled else { return }
            errorMessage = "Kunne ikke hente matvarene. Prøv igjen."
            return
        }
        guard loadID == requestID, contextID == context,
              calendar.isDate(targetDay, inSameDayAs: now()), !Task.isCancelled else { return }
        let calendar = calendar
        let dismissed = dismissed
        let loaded = try? await BackgroundWork.run { () -> [MealReuseSuggestion] in
            let ownLogs = logs.filter { $0.userId == userId }
            return ["frokost", "lunsj", "middag", "snacks"].compactMap { meal in
                guard !dismissed.contains(meal), !ownLogs.contains(where: {
                    $0.mealType == meal && calendar.isDate($0.loggedDate, inSameDayAs: targetDay)
                }) else { return nil }
                let previous = ownLogs.filter {
                    $0.mealType == meal && calendar.isDate($0.loggedDate, inSameDayAs: yesterday)
                }.sorted { $0.loggedTime < $1.loggedTime }
                guard !previous.isEmpty else { return nil }
                var items: [MealReuseItem] = []
                for log in previous {
                    guard log.amountG.isFinite, log.amountG > 0, log.amountG <= 10_000,
                          log.calories.isFinite, log.calories >= 0, log.calories <= Float(Int32.max),
                          [log.proteinG, log.carbsG, log.fatG].allSatisfy({ $0.isFinite && $0 >= 0 }),
                          let product = products[log.productId] else { return nil }
                    items.append(MealReuseItem(original: log, product: product,
                                               amountText: String(log.amountG).replacingOccurrences(of: ".", with: ",")))
                }
                return MealReuseSuggestion(mealType: meal, items: items, contextID: context)
            }
        }
        guard loadID == requestID, contextID == context,
              calendar.isDate(targetDay, inSameDayAs: now()), !Task.isCancelled else { return }
        errorMessage = nil
        suggestions = (loaded ?? []).filter { !self.dismissed.contains($0.mealType) }

    }

    func dismissSuggestion(mealType: String) {
        guard !isSaving else { return }
        dismissed.insert(mealType)
        suggestions.removeAll { $0.mealType == mealType }
        if draft?.mealType == mealType { draft = nil }
    }

    func edit(_ suggestion: MealReuseSuggestion) {
        guard !isSaving, suggestion.contextID == contextID,
              let day, calendar.isDate(day, inSameDayAs: now()),
              suggestions.contains(where: { $0.mealType == suggestion.mealType }) else { return }
        errorMessage = nil
        draft = suggestion
    }

    func setAmount(itemId: UUID, text: String) {
        guard !isSaving, let index = draft?.items.firstIndex(where: { $0.id == itemId }) else { return }
        draft?.items[index].amountText = text
    }

    func removeItem(id: UUID) {
        guard !isSaving else { return }
        draft?.items.removeAll { $0.id == id }
    }

    func cancelEditing() {
        guard !isSaving else { return }
        draft = nil
        errorMessage = nil
    }

    @discardableResult
    func logDraft() async -> Bool {
        guard let draft else { return false }
        return await log(draft)
    }

    @discardableResult
    func log(_ suggestion: MealReuseSuggestion) async -> Bool {
        guard !isSaving else { return false }
        errorMessage = nil
        guard let userId, let day, suggestion.contextID == contextID,
              calendar.isDate(day, inSameDayAs: now()),
              suggestions.contains(where: { $0.mealType == suggestion.mealType }),
              !suggestion.items.isEmpty,
              suggestion.items.allSatisfy({ $0.amountG != nil && $0.original.userId == userId }) else {
            errorMessage = "Forslaget må oppdateres, eller mengden må være mellom 0 og 10 000 i oppgitt enhet."
            return false
        }
        let context = contextID
        isSaving = true
        defer { isSaving = false }
        let existing: [FoodLog]
        do { existing = try await repository.loadAllLogs(userId: userId) }
        catch {
            guard context == contextID else { return false }
            errorMessage = "Kunne ikke kontrollere registreringene. Prøv igjen."
            return false
        }
        guard context == contextID, calendar.isDate(day, inSameDayAs: now()) else { return false }
        guard !existing.contains(where: {
            $0.userId == userId && $0.mealType == suggestion.mealType && calendar.isDate($0.loggedDate, inSameDayAs: day)
        }) else {
            errorMessage = "Dette måltidet har allerede registreringer i dag."
            return false
        }
        let timestamp = now()
        var copies: [FoodLog] = []
        for item in suggestion.items {
            guard let amount = item.amountG else { return false }
            let original = item.original
            guard let nutrition = NutritionCalculator.scaledSnapshot(
                calories: original.calories,
                protein: original.proteinG,
                carbs: original.carbsG,
                fat: original.fatG,
                from: original.amountG,
                to: amount
            ), nutrition.calories <= Float(Int32.max) else {
                errorMessage = "Mengden kunne ikke beregnes. Prøv en annen mengde."
                return false
            }
            copies.append(FoodLog(userId: userId, productId: original.productId, mealType: suggestion.mealType,
                                  amountG: amount, amountUnit: original.resolvedAmountUnit,
                                  portionSelection: original.portionSelection?.scaled(to: amount),
                                  nutritionPreparation: original.nutritionPreparation, nutritionSource: original.nutritionSource, loggedDate: day, loggedTime: timestamp,
                                  calories: nutrition.calories,
                                  proteinG: nutrition.protein, carbsG: nutrition.carbs, fatG: nutrition.fat,
                                  additionalNutrients: DietaryNutrients.scaled(original.additionalNutrients, by: Double(amount) / Double(original.amountG)), additionalNutrientsReconstructed: original.additionalNutrientsReconstructed, createdAt: timestamp))
        }
        do {
            try await repository.saveLogs(copies)
            guard context == contextID else { return true }
            receipt = MealReuseReceipt(mealType: suggestion.mealType, logIDs: copies.map(\.id), userId: userId, date: day)
            dismissed.insert(suggestion.mealType)
            suggestions.removeAll { $0.mealType == suggestion.mealType }
            draft = nil
            return true
        } catch {
            if context == contextID { errorMessage = "Kunne ikke lagre måltidet. Prøv igjen." }
            return false
        }
    }

    /// Dismiss presentation only; the logged meal remains stored.
    func dismissReceipt(id: UUID? = nil) {
        guard !isSaving, id == nil || receipt?.id == id else { return }
        receipt = nil
    }

    @discardableResult
    func undo() async -> Bool {
        guard !isSaving, let receipt, receipt.userId == userId, receipt.date == day,
              calendar.isDate(receipt.date, inSameDayAs: now()) else { return false }
        let context = contextID
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            try await repository.deleteLogs(receipt.logIDs)
            if context == contextID { self.receipt = nil }
            return true
        } catch {
            if context == contextID { errorMessage = "Kunne ikke angre måltidet. Prøv igjen." }
            return false
        }
    }
}
