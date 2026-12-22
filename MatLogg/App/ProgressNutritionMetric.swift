import Foundation

nonisolated enum ProgressNutritionMetric: String, CaseIterable, Identifiable {
    case energy, protein, carbohydrates, fat, fiber, sugars, saturatedFat, salt

    var id: Self { self }
    var unit: String { self == .energy ? "kcal" : "g" }

    var title: String {
        switch self {
        case .energy: "Energi"
        case .protein: "Protein"
        case .carbohydrates: "Karbohydrater"
        case .fat: "Fett"
        case .fiber: "Kostfiber"
        case .sugars: "Sukkerarter"
        case .saturatedFat: "Mettet fett"
        case .salt: "Salt"
        }
    }

    var isCore: Bool {
        switch self {
        case .energy, .protein, .carbohydrates, .fat: true
        default: false
        }
    }

    func value(in log: FoodLog) -> Double? {
        let value: Double? = switch self {
        case .energy: Double(log.calories)
        case .protein: Double(log.proteinG)
        case .carbohydrates: Double(log.carbsG)
        case .fat: Double(log.fatG)
        case .fiber: log.additionalNutrition?.fiber
        case .sugars: log.additionalNutrition?.sugar
        case .saturatedFat: log.additionalNutrition?.saturatedFat
        case .salt: log.additionalNutrition?.salt
        }
        guard let value, value.isFinite, value >= 0 else { return nil }
        return value
    }

    func total(in logs: [FoodLog]) -> Double? {
        let values = logs.compactMap { value(in: $0) }
        return values.isEmpty ? nil : values.reduce(0, +)
    }
}

nonisolated struct ProgressNutritionReport {
    struct Day: Identifiable {
        let date: Date
        let total: Double?
        let meals: [Meal]
        var id: Date { date }
    }

    struct Meal: Identifiable {
        let id: String
        let title: String
        let total: Double?
        let logs: [FoodLog]
    }

    let days: [Day]
    let recordedDays: Int
    let daysWithValues: Int
    let entryCount: Int
    let entriesWithValues: Int
    let total: Double?
    let availableMetrics: [ProgressNutritionMetric]

    init(summaries: [DailySummary], metric: ProgressNutritionMetric) {
        let logs = summaries.flatMap(\.logs)
        let values = logs.compactMap { metric.value(in: $0) }
        entryCount = logs.count
        entriesWithValues = values.count
        total = values.isEmpty ? nil : values.reduce(0, +)
        recordedDays = summaries.filter { !$0.logs.isEmpty }.count
        availableMetrics = ProgressNutritionMetric.allCases.filter { candidate in
            candidate.isCore || logs.contains { candidate.value(in: $0) != nil }
        }
        let order = ["frokost", "lunsj", "middag", "kveldsmat", "mellommåltid", "snacks"]
        days = summaries.map { summary in
            let groups = Dictionary(grouping: summary.logs, by: \.mealType)
            let keys = order + groups.keys.filter { !order.contains($0) }.sorted()
            let meals = keys.compactMap { key -> Meal? in
                guard let entries = groups[key] else { return nil }
                return Meal(id: key, title: key.isEmpty ? "Måltid" : key.capitalized,
                            total: metric.total(in: entries), logs: entries)
            }
            return Day(date: summary.date, total: metric.total(in: summary.logs), meals: meals)
        }
        daysWithValues = days.filter { $0.total != nil }.count
    }
}
