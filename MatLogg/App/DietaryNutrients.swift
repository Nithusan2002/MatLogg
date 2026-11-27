import Foundation

/// Local nutrition snapshot. Mass is stored in grams; water is stored in millilitres.
/// String keys preserve forward-compatible decoding and keep HealthKit out of domain models.
nonisolated enum DietaryNutrient: String, CaseIterable, Sendable {
    case sugar
    case fiber
    case sodium
    case saturatedFat
    case monounsaturatedFat
    case polyunsaturatedFat
    case cholesterol
    case vitaminA
    case thiamin
    case riboflavin
    case niacin
    case pantothenicAcid
    case vitaminB6
    case biotin
    case folate
    case vitaminB12
    case vitaminC
    case vitaminD
    case vitaminE
    case vitaminK
    case calcium
    case chloride
    case iron
    case magnesium
    case phosphorus
    case potassium
    case zinc
    case chromium
    case copper
    case iodine
    case manganese
    case molybdenum
    case selenium
    case caffeine
    case water

    var openFoodFactsKey: String? {
        switch self {
        case .sugar: "sugars"
        case .fiber: "fiber"
        case .sodium: "sodium"
        case .saturatedFat: "saturated-fat"
        case .monounsaturatedFat: "monounsaturated-fat"
        case .polyunsaturatedFat: "polyunsaturated-fat"
        case .cholesterol: "cholesterol"
        case .vitaminA: "vitamin-a"
        case .thiamin: "vitamin-b1"
        case .riboflavin: "vitamin-b2"
        case .niacin: "vitamin-pp"
        case .pantothenicAcid: "pantothenic-acid"
        case .vitaminB6: "vitamin-b6"
        case .biotin: "biotin"
        case .folate: "folates"
        case .vitaminB12: "vitamin-b12"
        case .vitaminC: "vitamin-c"
        case .vitaminD: "vitamin-d"
        case .vitaminE: "vitamin-e"
        case .vitaminK: "vitamin-k"
        case .calcium: "calcium"
        case .chloride: "chloride"
        case .iron: "iron"
        case .magnesium: "magnesium"
        case .phosphorus: "phosphorus"
        case .potassium: "potassium"
        case .zinc: "zinc"
        case .chromium: "chromium"
        case .copper: "copper"
        case .iodine: "iodine"
        case .manganese: "manganese"
        case .molybdenum: "molybdenum"
        case .selenium: "selenium"
        case .caffeine: "caffeine"
        case .water: nil
        }
    }

    var matvaretabellenID: String? {
        switch self {
        case .sugar: "Mono+Di"
        case .fiber: "Fiber"
        case .sodium: "Na"
        case .saturatedFat: "Mettet"
        case .monounsaturatedFat: "Enumet"
        case .polyunsaturatedFat: "Flerum"
        case .cholesterol: "Kolest"
        case .vitaminA: "Vit A"
        case .thiamin: "Vit B1"
        case .riboflavin: "Vit B2"
        case .niacin: "Niacin"
        case .pantothenicAcid: "PANTAC"
        case .vitaminB6: "Vit B6"
        case .biotin: "BIOT"
        case .folate: "Folat"
        case .vitaminB12: "Vit B12"
        case .vitaminC: "Vit C"
        case .vitaminD: "Vit D"
        case .vitaminE: "Vit E"
        case .vitaminK: "VITK"
        case .calcium: "Ca"
        case .chloride: "Cl"
        case .iron: "Fe"
        case .magnesium: "Mg"
        case .phosphorus: "P"
        case .potassium: "K"
        case .zinc: "Zn"
        case .chromium: "Cr"
        case .copper: "Cu"
        case .iodine: "I"
        case .manganese: "Mn"
        case .molybdenum: "Mo"
        case .selenium: "Se"
        case .caffeine: "CAFF"
        case .water: nil
        }
    }
}

nonisolated enum DietaryNutrients {
    static func validated(_ values: [String: Double]) -> [String: Double] {
        values.filter { DietaryNutrient(rawValue: $0.key) != nil && $0.value.isFinite && $0.value >= 0 }
    }

    static func scaled(_ values: [String: Double]?, by factor: Double) -> [String: Double]? {
        guard let values, factor.isFinite, factor >= 0 else { return nil }
        return validated(values.mapValues { $0 * factor })
    }

    /// Open Food Facts normalizes nutrient mass to grams, including vitamins/minerals.
    /// Salt is only a fallback when sodium is absent. Prepared and as-sold data never mix.
    static func openFoodFacts(_ values: [String: Double], prepared: Bool) -> [String: Double] {
        let suffix = prepared ? "_prepared_100g" : "_100g"
        var result: [String: Double] = [:]
        for nutrient in DietaryNutrient.allCases {
            if let key = nutrient.openFoodFactsKey, let value = values[key + suffix] {
                result[nutrient.rawValue] = value
            }
        }
        if result["sodium"] == nil, let salt = values["salt" + suffix] { result["sodium"] = salt / 2.5 }
        return validated(result)
    }

    static func matvaretabellen(_ constituents: [[String: Any]]) -> [String: Double] {
        var result: [String: Double] = [:]
        for nutrient in DietaryNutrient.allCases {
            guard let id = nutrient.matvaretabellenID,
                  let item = constituents.first(where: { $0["nutrientId"] as? String == id }),
                  let value = item["quantity"] as? NSNumber, let unit = item["unit"] as? String else { continue }
            let factor: Double
            switch unit {
            case "g": factor = 1
            case "mg": factor = 0.001
            case "µg", "μg", "ug": factor = 0.000001
            default: continue
            }
            result[nutrient.rawValue] = value.doubleValue * factor
        }
        return validated(result)
    }
}

extension Product {
    /// Optional fields remain absent for older products. Legacy sugar/fiber/sodium retain their units.
    nonisolated var availableAdditionalNutrients: [String: Double] {
        var values = additionalNutrientsPer100 ?? [:]
        if values["sugar"] == nil, let sugarGPer100g { values["sugar"] = Double(sugarGPer100g) }
        if values["fiber"] == nil, let fiberGPer100g { values["fiber"] = Double(fiberGPer100g) }
        if values["sodium"] == nil, let sodiumMgPer100g { values["sodium"] = Double(sodiumMgPer100g) / 1000 }
        return DietaryNutrients.validated(values)
    }

    nonisolated func additionalNutrients(amount: Float) -> [String: Double] {
        DietaryNutrients.scaled(availableAdditionalNutrients, by: Double(amount) / 100) ?? [:]
    }
}
