import SwiftUI

enum FoodLoggingCardMode: Equatable {
    case add
    case edit

    var scrollIdentifier: String {
        switch self {
        case .add: "product-detail-scroll"
        case .edit: "log-editor-scroll"
        }
    }
}

struct FoodLoggingCard<Header: View, Identity: View, Details: View, Footer: View>: View {
    let mode: FoodLoggingCardMode
    @ObservedObject var amount: AmountSelectionViewModel
    @Binding var meal: String
    let dateLabel: String?
    let isSaving: Bool
    let nutrition: (Double?) -> NutritionBreakdown?
    @ViewBuilder let header: Header
    @ViewBuilder let identity: Identity
    @ViewBuilder let details: Details
    @ViewBuilder let footer: Footer

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            ScrollView {
                VStack(spacing: 12) {
                    identity
                    CardContainer {
                        VStack(alignment: .leading, spacing: 12) {
                            PortionAmountInput(model: amount, showsOnlyConvertedTotal: true)
                                .disabled(isSaving)
                            mealPicker
                                .disabled(isSaving)
                            Divider()
                            nutritionSummary
                        }
                    }
                    details
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .scrollDismissesKeyboard(.interactively)
            .accessibilityIdentifier(mode.scrollIdentifier)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 8) { footer }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(AppColors.background)
            }
        }
        .background(AppColors.background.ignoresSafeArea())
    }

    private var mealPicker: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            VStack(alignment: .leading, spacing: 3) {
                Text("Måltid")
                    .font(AppTypography.bodyEmphasis)
                    .foregroundStyle(AppColors.ink)
                if let dateLabel {
                    Label(dateLabel, systemImage: "calendar")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                }
            }
            if !dynamicTypeSize.isAccessibilitySize { Spacer(minLength: 4) }
            Menu {
                Picker("Måltid", selection: $meal) {
                    ForEach(MealPresentation.all) { option in
                        Text(option.title).tag(option.key)
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    Text(MealPresentation.all.first(where: { $0.key == meal })?.title ?? meal)
                    Image(systemName: "chevron.down").accessibilityHidden(true)
                }
                .font(AppTypography.bodyEmphasis)
                .foregroundStyle(AppColors.ink)
                .padding(.horizontal, 12)
                .frame(minWidth: 120, minHeight: 44)
                .matLoggFieldSurface()
            }
            .accessibilityLabel("Velg måltid")
            .accessibilityValue(MealPresentation.all.first(where: { $0.key == meal })?.title ?? meal)
            .accessibilityIdentifier("food-card-meal-picker")
        }
    }

    @ViewBuilder private var nutritionSummary: some View {
        if let nutrition = nutrition(amount.amount) {
            let columns = Array(repeating: GridItem(.flexible(), spacing: 8),
                                count: dynamicTypeSize.isAccessibilitySize ? 1 : 2)
            LazyVGrid(columns: columns, spacing: 8) {
                SummaryPill(label: "Energi", value: "\(NutritionDisplay.wholeCalories(nutrition.calories)) kcal",
                            tintColor: AppColors.energyTint)
                macro("Proteiner", grams: nutrition.protein, tint: AppColors.macroProteinTint)
                macro("Karbohydrater", grams: nutrition.carbs, tint: AppColors.macroCarbTint)
                macro("Fett", grams: nutrition.fat, tint: AppColors.macroFatTint)
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Næring for valgt mengde")
        } else if amount.isValid {
            Text("Næring kan ikke beregnes. Kontroller loggingens næringsgrunnlag.")
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
        }
    }

    private func macro(_ title: String, grams: Float, tint: Color) -> some View {
        SummaryPill(label: title, value: "\(grams.formatted(.number.precision(.fractionLength(1)))) g", tintColor: tint)
    }
}

struct FoodLoggingIdentity<Photo: View>: View {
    let mode: FoodLoggingCardMode
    let name: String
    let brand: String?
    var loggedOn: String? = nil
    @ViewBuilder let photo: Photo

    var body: some View {
        switch mode {
        case .add:
            VStack(spacing: 12) {
                photo
                labels(alignment: .center)
            }
        case .edit:
            HStack(alignment: .center, spacing: 12) {
                photo
                labels(alignment: .leading)
                Spacer(minLength: 0)
            }
        }
    }

    private func labels(alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 4) {
            Text(name)
                .font(mode == .add ? AppTypography.title : AppTypography.sectionTitle)
                .foregroundStyle(AppColors.ink)
                .multilineTextAlignment(mode == .add ? .center : .leading)
                .fixedSize(horizontal: false, vertical: true)
            if let brand, !brand.isEmpty {
                Text(brand).font(AppTypography.caption).foregroundStyle(AppColors.textSecondary)
            }
            if let loggedOn {
                Text(loggedOn).font(AppTypography.caption).foregroundStyle(AppColors.textSecondary)
            }
        }
    }
}
