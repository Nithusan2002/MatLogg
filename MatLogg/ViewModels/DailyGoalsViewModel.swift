import Foundation
import Combine

/// A disposable editing session. Only an explicit save writes through the repository.
@MainActor
final class DailyGoalsViewModel: ObservableObject {
    enum Field: Hashable { case calories, protein, carbs, fat }

    @Published var calories = ""
    @Published var protein = ""
    @Published var carbs = ""
    @Published var fat = ""
    @Published private(set) var errors: [Field: String] = [:]
    @Published private(set) var errorMessage: String?
    @Published private(set) var isSaving = false
    @Published private(set) var didSave = false
    @Published private(set) var hasGoal = false

    private let repository: any GoalRepository
    private let onSaved: (Goal) -> Void
    private var original: Goal?
    private var userId: UUID?
    private var suggestion: GoalSuggestion?

    init(repository: any GoalRepository, onSaved: @escaping (Goal) -> Void = { _ in }) {
        self.repository = repository
        self.onSaved = onSaved
    }

    func begin(goal: Goal?, userId: UUID?) {
        guard !isSaving else { return }
        original = goal?.userId == userId ? goal : nil
        self.userId = userId
        hasGoal = original != nil
        calories = original.map { String($0.dailyCalories) } ?? ""
        protein = original.map { Self.display($0.proteinTargetG) } ?? ""
        carbs = original.map { Self.display($0.carbsTargetG) } ?? ""
        fat = original.map { Self.display($0.fatTargetG) } ?? ""
        suggestion = nil
        errors = [:]
        errorMessage = nil
        didSave = false
    }

    func discard() {
        begin(goal: nil, userId: nil)
    }

    func apply(_ suggestion: GoalSuggestion) {
        guard !isSaving else { return }
        self.suggestion = suggestion
        calories = String(suggestion.calories)
        protein = String(Int(suggestion.macros.proteinG))
        carbs = String(Int(suggestion.macros.carbsG))
        fat = String(Int(suggestion.macros.fatG))
        errors = [:]
        errorMessage = nil
    }

    @discardableResult
    func save() async -> Bool {
        guard !isSaving, !didSave else { return false }
        errors = [:]
        errorMessage = nil
        guard let userId else {
            errorMessage = "Åpne skjermen på nytt når du er logget inn."
            return false
        }
        let kcal = Int(calories.trimmingCharacters(in: .whitespacesAndNewlines))
        if let kcal {
            if !GoalCalculator.calorieRange.contains(kcal) {
                errors[.calories] = "Skriv et heltall mellom 1200 og 4500 kcal."
            }
        } else {
            errors[.calories] = "Skriv et heltall mellom 1200 og 4500 kcal."
        }
        let p = macro(protein, field: .protein)
        let c = macro(carbs, field: .carbs)
        let f = macro(fat, field: .fat)
        guard errors.isEmpty, errorMessage == nil, let kcal, let p, let c, let f else { return false }
        let acceptedSuggestion = suggestion
        let intent = acceptedSuggestion?.intent ?? original?.intent
        let goalType = acceptedSuggestion.map { Self.goalType($0.intent) } ?? original?.goalType ?? "maintain"
        let pace = acceptedSuggestion?.pace ?? original?.pace
        let activity = acceptedSuggestion?.activity ?? original?.activityLevel
        if let original,
           original.dailyCalories == kcal, original.proteinTargetG == p,
           original.carbsTargetG == c, original.fatTargetG == f,
           original.goalType == goalType, original.intent == intent,
           original.pace == pace, original.activityLevel == activity {
            didSave = true
            return true
        }
        let goal = Goal(userId: userId, goalType: goalType, dailyCalories: kcal,
                        proteinTargetG: p, carbsTargetG: c, fatTargetG: f,
                        intent: intent, pace: pace, activityLevel: activity)
        isSaving = true
        defer { isSaving = false }
        do {
            try await repository.saveGoal(goal)
            original = goal
            hasGoal = true
            onSaved(goal)
            didSave = true
            return true
        } catch {
            errorMessage = "Kunne ikke lagre målene. Endringene dine er beholdt. Prøv igjen."
            return false
        }
    }

    private func macro(_ text: String, field: Field) -> Float? {
        guard let value = Float(text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")),
              value.isFinite, value >= 0,
              // Keep downstream Int display conversions representable, including legacy screens.
              Double(value) < Double(Int.max) else {
            errors[field] = "Skriv et gyldig antall gram, 0 eller mer."
            return nil
        }
        return value
    }

    private static func display(_ value: Float) -> String {
        String(value).replacingOccurrences(of: ".", with: ",")
    }

    private static func goalType(_ intent: GoalIntent) -> String {
        switch intent {
        case .lose: return "weight_loss"
        case .maintain: return "maintain"
        case .gain: return "gain"
        }
    }
}

struct GoalSuggestion {
    let calories: Int
    let macros: MacroTargets
    let intent: GoalIntent
    let pace: GoalPace
    let activity: ActivityLevel
}

/// Calculation-only wizard; opening, changing or cancelling it never writes data.
@MainActor
final class GoalSuggestionViewModel: ObservableObject {
    @Published var intent: GoalIntent
    @Published var pace: GoalPace
    @Published var activity: ActivityLevel
    @Published var preset: MacroPreset = .balanced
    @Published var showingResult = false
    @Published var weightText = ""
    @Published var heightText = ""
    @Published var ageText = ""
    @Published var formulaVariant: GenderOption?
    private let details: PersonalDetails
    private let storedAge: Int?

    init(goal: Goal?, details: PersonalDetails, now: Date = Date(), calendar: Calendar = .current) {
        intent = goal?.intent ?? (goal?.goalType == "weight_loss" ? .lose : goal?.goalType == "gain" ? .gain : .maintain)
        pace = goal?.pace ?? .calm
        activity = goal?.activityLevel ?? details.activityLevel ?? .moderat
        self.details = details
        storedAge = details.birthDate.map { calendar.dateComponents([.year], from: $0, to: now).year ?? 0 }
        formulaVariant = details.gender
    }

    var needsWeight: Bool { details.weightKg.map(GoalCalculator.supportedWeightRange.contains) != true }
    var needsHeight: Bool { details.heightCm.map(GoalCalculator.supportedHeightRange.contains) != true }
    var needsAge: Bool { storedAge == nil }
    var needsFormulaVariant: Bool { details.gender == nil }

    var showsMissingDetails: Bool {
        storedProfileIssue == nil && (needsWeight || needsHeight || needsAge || needsFormulaVariant)
    }

    private var storedProfileIssue: String? {
        if let storedAge, !GoalCalculator.supportedAgeRange.contains(storedAge) {
            return "Automatiske forslag er bare tilgjengelige for voksne. Du kan fortsatt angi egne mål."
        }
        if details.gender == .annet || details.gender == .ikkeOppgi {
            return "Vi kan ikke beregne et forslag med dette valget for kjønn. Du kan sette egne mål."
        }
        return nil
    }

    var unavailableReason: String {
        if let storedProfileIssue { return storedProfileIssue }
        if needsAge, let age = draftAge, !GoalCalculator.supportedAgeRange.contains(age) {
            return "Automatiske forslag er bare tilgjengelige for voksne. Du kan fortsatt angi egne mål."
        }
        return "Fyll ut feltene for å se et forslag, eller sett egne mål under Daglige mål."
    }

    private var draftAge: Int? { Int(ageText.trimmingCharacters(in: .whitespacesAndNewlines)) }

    var suggestion: GoalSuggestion? {
        guard storedProfileIssue == nil else { return nil }
        let input = GoalCalculationInput(
            weightKg: needsWeight ? Self.decimal(weightText) : details.weightKg,
            heightCm: needsHeight ? Self.decimal(heightText) : details.heightCm,
            ageYears: storedAge ?? draftAge,
            gender: details.gender ?? formulaVariant, activity: activity, intent: intent, pace: pace
        )
        guard let result = GoalCalculator.calculateSuggestion(input: input) else { return nil }
        let kcal = GoalCalculator.roundedDisplay(result.suggestedCalories)
        let macros = GoalCalculator.calculateMacros(kcal: kcal, preset: preset)
        let roundedMacros = MacroTargets(proteinG: macros.proteinG.rounded(),
                                        carbsG: macros.carbsG.rounded(),
                                        fatG: macros.fatG.rounded())
        return GoalSuggestion(calories: kcal, macros: roundedMacros,
                              intent: intent, pace: pace, activity: activity)
    }

    private static func decimal(_ text: String) -> Double? {
        Double(text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: "."))
    }
}
