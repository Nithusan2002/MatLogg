import SwiftUI

/// Transparent, fixed-width export. Preview backgrounds belong to the surrounding UI only.
struct MealShareStickerView: View {
    let snapshot: MealShareSnapshot
    let tone: MealShareStickerTone
    let content: MealShareContent

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !snapshot.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(snapshot.name)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .lineLimit(4).fixedSize(horizontal: false, vertical: true)
            }
            if content.hasNutrition {
                HStack(alignment: .top, spacing: 12) {
                    if content.calories { metric(snapshot.nutrition.calories, unit: "kcal", label: "Energi", decimals: 0) }
                    if content.protein { metric(snapshot.nutrition.protein, unit: "g", label: "Protein") }
                    if content.carbs { metric(snapshot.nutrition.carbs, unit: "g", label: "Karbohydrater") }
                    if content.fat { metric(snapshot.nutrition.fat, unit: "g", label: "Fett") }
                }
                if let basis = snapshot.basisText { Text(basis).font(.system(size: 11, weight: .medium)) }
            }
            if content.logo { Text("Spor Mat").font(.system(size: 12, weight: .bold, design: .rounded)) }
        }
        .foregroundStyle(tone == .light ? Color.white : AppColors.deepInk)
        .shadow(color: tone == .light ? .black.opacity(0.65) : .white.opacity(0.75), radius: 1, y: 1)
        .padding(12)
        .frame(width: 360, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
        .environment(\.colorScheme, .light)
        .accessibilityElement(children: .combine)
    }

    private func metric(_ value: Float, unit: String, label: String, decimals: Int = 1) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value.formatted(.number.locale(Locale(identifier: "nb_NO")).precision(.fractionLength(decimals))) + " " + unit)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.5)
            Text(label).font(.system(size: 10, weight: .medium)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
