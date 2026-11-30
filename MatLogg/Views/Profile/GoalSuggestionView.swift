import SwiftUI

struct GoalSuggestionView: View {
    @StateObject private var viewModel: GoalSuggestionViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var activeMeasurement: PersonalMeasurement?
    @FocusState private var editingMeasurement: Bool
    @ScaledMetric(relativeTo: .body) private var fieldWidth = 96
    @ScaledMetric(relativeTo: .subheadline) private var goalCardWidth = 104
    private let onApply: (GoalSuggestion) -> Void

    init(goal: Goal?, details: PersonalDetails, onApply: @escaping (GoalSuggestion) -> Void) {
        _viewModel = StateObject(wrappedValue: GoalSuggestionViewModel(goal: goal, details: details))
        self.onApply = onApply
    }

    var body: some View {
        let suggestion = viewModel.suggestion
        NavigationStack {
            Group {
                if viewModel.showingResult, let suggestion {
                    result(suggestion)
                } else {
                    inputForm(canCalculate: suggestion != nil)
                }
            }
            .font(AppTypography.body)
            .background(AppColors.background.ignoresSafeArea())
            .tint(AppColors.action)
            .navigationTitle("Beregn forslag")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Avbryt") { dismiss() }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Ferdig") { editingMeasurement = false }
                        .accessibilityIdentifier("goal-suggestion-hide-keyboard")
                }
            }
        }
    }

    private func inputForm(canCalculate: Bool) -> some View {
        ScrollViewReader { scroll in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if viewModel.showsMissingDetails {
                        missingDetails
                            .id("goal-suggestion-details")
                    }
                    goalChoices
                    preferences
                    if canCalculate {
                        note("Forslaget er ikke tilpasset graviditet, amming eller medisinske ernæringsbehov.")
                    } else if dynamicTypeSize.isAccessibilitySize {
                        note(viewModel.unavailableReason)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 12)
            }
            .onChange(of: activeMeasurement) { _, measurement in
                if let measurement {
                    scroll.scrollTo(measurement, anchor: .bottom)
                } else {
                    scroll.scrollTo("goal-suggestion-details", anchor: .top)
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if activeMeasurement == nil {
                VStack(alignment: .leading, spacing: 8) {
                    if !canCalculate && !dynamicTypeSize.isAccessibilitySize {
                        note(viewModel.unavailableReason)
                    }
                    Button {
                        viewModel.showingResult = true
                    } label: {
                        Text("Se forslag")
                            .font(AppTypography.bodyEmphasis)
                            .foregroundStyle(canCalculate ? AppColors.onVibrant : AppColors.textSecondary)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .background(canCalculate ? AppColors.brand : AppColors.mutedSurface, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(!canCalculate)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(AppColors.background)
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(AppColors.separator)
                        .frame(height: 1)
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }
            }
        }
    }

    private var goalChoices: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Hva er målet ditt?")
                .font(AppTypography.title)
                .foregroundStyle(AppColors.ink)
                .accessibilityAddTraits(.isHeader)
            if dynamicTypeSize.isAccessibilitySize {
                stackedGoalCards
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: 8) {
                        ForEach(GoalIntent.allCases, id: \.self) { intent in
                            goalCard(intent, compact: true)
                        }
                    }
                    stackedGoalCards
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var stackedGoalCards: some View {
        VStack(spacing: 8) {
            ForEach(GoalIntent.allCases, id: \.self) { intent in
                goalCard(intent, compact: false)
            }
        }
    }

    private func goalCard(_ intent: GoalIntent, compact: Bool) -> some View {
        let isSelected = viewModel.intent == intent
        let layout = compact ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
        return Button {
            viewModel.intent = intent
        } label: {
            layout {
                Image(systemName: goalIcon(intent))
                    .foregroundStyle(AppColors.action)
                    .accessibilityHidden(true)
                Text(intent.label)
                    .font(AppTypography.secondaryEmphasis)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(12)
            .padding(.trailing, compact ? 0 : 28)
            .frame(minWidth: compact ? goalCardWidth : nil,
                   idealWidth: compact ? goalCardWidth : nil,
                   maxWidth: .infinity, alignment: .leading)
            .frame(minHeight: compact ? 104 : 52, alignment: .leading)
            .foregroundStyle(AppColors.ink)
            .overlay(alignment: compact ? .topTrailing : .trailing) {
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(AppTypography.secondaryEmphasis)
                        .foregroundStyle(AppColors.action)
                        .padding(10)
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }
            }
            .matLoggCardSurface(
                fill: isSelected ? AppColors.warmSurface : AppColors.surface,
                shadowEnabled: false,
                borderEnabled: !isSelected
            )
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: 18)
                        .strokeBorder(AppColors.action, lineWidth: 2)
                        .allowsHitTesting(false)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("goal-suggestion-intent-\(intent.rawValue)")
    }

    private func goalIcon(_ intent: GoalIntent) -> String {
        switch intent {
        case .lose: "arrow.down.right"
        case .maintain: "equal"
        case .gain: "arrow.up.right"
        }
    }

    private var preferences: some View {
        CardContainer {
            VStack(spacing: 4) {
                if viewModel.intent != .maintain {
                    menuPicker("Tempo", selection: $viewModel.pace) {
                        ForEach(GoalPace.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                    .accessibilityIdentifier("goal-suggestion-pace")
                    Divider()
                }
                menuPicker("Aktivitetsnivå", selection: $viewModel.activity) {
                    ForEach(ActivityLevel.allCases, id: \.self) { Text($0.label).tag($0) }
                }
                Divider()
                menuPicker("Fordeling av næringsstoffer", selection: $viewModel.preset) {
                    ForEach([MacroPreset.balanced, .proteinFocus, .carbFocus], id: \.self) { Text($0.label).tag($0) }
                }
            }
        }
    }

    private var missingDetails: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Om deg")
                .font(AppTypography.title)
                .foregroundStyle(AppColors.ink)
                .accessibilityAddTraits(.isHeader)
            note("Vi bruker opplysningene bare til dette forslaget. De lagres ikke.")
            CardContainer {
                VStack(alignment: .leading, spacing: 12) {
                    if viewModel.needsWeight || viewModel.needsHeight || viewModel.needsAge {
                        let column = dynamicTypeSize.isAccessibilitySize ? GridItem(.flexible()) :
                            GridItem(.adaptive(minimum: fieldWidth), spacing: 8, alignment: .topLeading)
                        LazyVGrid(columns: [column], alignment: .leading, spacing: 12) {
                            if viewModel.needsWeight {
                                detailField(.weight, value: viewModel.weightText)
                            }
                            if viewModel.needsHeight {
                                detailField(.height, value: viewModel.heightText)
                            }
                            if viewModel.needsAge {
                                detailField(.age, value: viewModel.ageText)
                            }
                        }
                    }
                    if let measurement = activeMeasurement {
                        Divider()
                        GoalMeasurementEditor(
                            measurement: measurement,
                            initialText: measurementText(measurement).wrappedValue,
                            editingValue: $editingMeasurement,
                            onCancel: closeMeasurement
                        ) { value in
                            measurementText(measurement).wrappedValue = value
                            closeMeasurement()
                        }
                        .id(measurement)
                    }
                    if viewModel.needsFormulaVariant {
                        menuPicker("Kjønn", selection: $viewModel.formulaVariant) {
                            Text("Velg").tag(nil as GenderOption?)
                            Text(GenderOption.kvinne.label).tag(GenderOption.kvinne as GenderOption?)
                            Text(GenderOption.mann.label).tag(GenderOption.mann as GenderOption?)
                        }
                        .accessibilityIdentifier("goal-suggestion-formula")
                    }
                }
            }
        }
    }

    private func menuPicker<Selection: Hashable, Options: View>(
        _ title: String, selection: Binding<Selection>, @ViewBuilder options: () -> Options
    ) -> some View {
        LabeledContent {
            Picker(title, selection: selection, content: options)
                .labelsHidden()
                .pickerStyle(.menu)
                .frame(minHeight: 44)
                .accessibilityLabel(title)
        } label: {
            Text(title)
                .foregroundStyle(AppColors.ink)
                .accessibilityHidden(true)
        }
    }

    private func measurementText(_ measurement: PersonalMeasurement) -> Binding<String> {
        switch measurement {
        case .weight: $viewModel.weightText
        case .height: $viewModel.heightText
        case .age: $viewModel.ageText
        }
    }

    private func closeMeasurement() {
        editingMeasurement = false
        activeMeasurement = nil
    }

    private func detailField(_ measurement: PersonalMeasurement, value: String) -> some View {
        let isSelected = activeMeasurement == measurement
        return Button {
            editingMeasurement = false
            activeMeasurement = isSelected ? nil : measurement
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(measurement.title)
                    .font(AppTypography.secondaryEmphasis)
                HStack(spacing: 4) {
                    Text(value.isEmpty ? "Velg" : value)
                        .font(AppTypography.secondaryEmphasis)
                        .foregroundStyle(AppColors.action)
                    Spacer(minLength: 0)
                    Text(measurement.unit)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 8)
                .frame(minHeight: 48)
                .matLoggFieldSurface(fill: isSelected ? AppColors.warmSurface : AppColors.surface)
            }
            .foregroundStyle(AppColors.ink)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(measurement.title)
        .accessibilityValue(value.isEmpty ? "Ikke valgt" : "\(value) \(measurement.unit)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("goal-suggestion-\(measurement.rawValue)")
    }

    private func result(_ suggestion: GoalSuggestion) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Forslag til kalorimål")
                            .font(AppTypography.captionEmphasis)
                        Text("ca. \(suggestion.calories.formatted())")
                            .font(AppTypography.heroValue)
                        Text("kcal per dag")
                            .font(AppTypography.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isHeader)
                    Divider()
                    macroRow("Protein", grams: suggestion.macros.proteinG)
                    macroRow("Karbohydrater", grams: suggestion.macros.carbsG)
                    macroRow("Fett", grams: suggestion.macros.fatG)
                }
                .foregroundStyle(AppColors.ink)
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .matLoggCardSurface(fill: AppColors.energySurfaceGradient, cornerRadius: 24,
                                   shadowEnabled: false, borderEnabled: false)
                note("Dette er et anslag, ikke et medisinsk råd.")
                PrimaryButton(title: "Bruk forslaget") {
                    onApply(suggestion)
                    dismiss()
                }
                .accessibilityIdentifier("daily-goals-apply-suggestion")
                note("Du kan justere tallene før du lagrer.")
                Button("Tilbake") { viewModel.showingResult = false }
                    .frame(minHeight: 44)
            }
            .padding(20)
        }
    }

    private func macroRow(_ title: String, grams: Float) -> some View {
        LabeledContent {
            Text("\(grams.formatted(.number.precision(.fractionLength(0...1)))) g/dag")
                .font(AppTypography.bodyEmphasis)
                .foregroundStyle(AppColors.ink)
        } label: {
            Text(title)
        }
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(AppTypography.caption)
            .foregroundStyle(AppColors.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
