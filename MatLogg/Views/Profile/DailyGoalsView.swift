import SwiftUI

struct DailyGoalsView: View {
    @StateObject private var viewModel: DailyGoalsViewModel
    @ObservedObject private var healthProfile: HealthProfileViewModel
    @EnvironmentObject private var auth: AuthViewModel
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: DailyGoalsViewModel.Field?
    @State private var initialized = false
    @State private var showSuggestion = false

    init(healthProfile: HealthProfileViewModel) {
        self.healthProfile = healthProfile
        _viewModel = StateObject(wrappedValue: healthProfile.makeDailyGoalsEditor())
    }

    private var showsNewGoalSetup: Bool {
        !viewModel.hasGoal && healthProfile.shouldOfferGoalSetup(to: auth.currentUser?.id)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let error = healthProfile.goalLoadError {
                    ErrorMessageView(error)
                    Button("Prøv igjen") {
                        Task {
                            guard let owner = auth.currentUser?.id else { return }
                            await healthProfile.loadGoal(userId: owner)
                            guard healthProfile.goalLoadError == nil else { return }
                            viewModel.begin(goal: healthProfile.currentGoal, userId: owner)
                        }
                    }
                    .frame(minHeight: 44)
                }
                if showsNewGoalSetup {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Få et forslag til kalorier og makroer.")
                            .foregroundStyle(AppColors.textSecondary)
                        PrimaryButton(title: "Beregn forslag", action: openSuggestion)
                            .accessibilityIdentifier("daily-goals-suggest")
                    }
                }
                CardContainer {
                    VStack(alignment: .leading, spacing: 16) {
                        if showsNewGoalSetup {
                            Text("Skriv inn egne mål")
                                .font(AppTypography.sectionTitle)
                                .foregroundStyle(AppColors.deepInk)
                                .accessibilityAddTraits(.isHeader)
                        }
                        goalField("Kalorier", unit: "kcal/dag", field: .calories, text: $viewModel.calories)
                        goalField("Protein", unit: "g/dag", field: .protein, text: $viewModel.protein)
                        goalField("Karbohydrater", unit: "g/dag", field: .carbs, text: $viewModel.carbs)
                        goalField("Fett", unit: "g/dag", field: .fat, text: $viewModel.fat)
                    }
                }
                .disabled(healthProfile.goalLoadError != nil)
                if !showsNewGoalSetup {
                    Button("Beregn forslag", action: openSuggestion)
                        .frame(minHeight: 44)
                        .accessibilityIdentifier("daily-goals-suggest")
                        .disabled(healthProfile.goalLoadError != nil)
                }
                if let error = viewModel.errorMessage {
                    ErrorMessageView(error)
                        .accessibilityIdentifier("daily-goals-error")
                }
                PrimaryButton(title: viewModel.isSaving ? "Lagrer …" : "Lagre endringer") {
                    focusedField = nil
                    Task {
                        if await viewModel.save() {
                            await appState.refreshSyncStatus()
                        }
                    }
                }
                .accessibilityIdentifier("daily-goals-save")
                .disabled(healthProfile.goalLoadError != nil)
                Text("Lagres på enheten, også uten nett. Målene er veiledende.")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
            }
            .font(AppTypography.body)
            .padding(20)
            .disabled(viewModel.isSaving || viewModel.didSave)
        }
        .matLoggTabBarScrollClearance()
        .background(AppColors.background.ignoresSafeArea())
        .tint(AppColors.action)
        .navigationTitle("Daglige mål")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Avbryt") {
                    viewModel.discard()
                    dismiss()
                }
                .disabled(viewModel.isSaving)
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Ferdig") { focusedField = nil }
            }
        }
        .onAppear {
            guard !initialized else { return }
            viewModel.begin(goal: healthProfile.currentGoal, userId: auth.currentUser?.id)
            initialized = true
        }
        .sheet(isPresented: $showSuggestion) {
            GoalSuggestionView(goal: healthProfile.currentGoal, details: healthProfile.personalDetails) {
                viewModel.apply($0)
            }
        }
        .alert("Målene er lagret på enheten", isPresented: Binding(
            get: { viewModel.didSave },
            set: { _ in }
        )) {
            Button("Ferdig") {
                viewModel.discard()
                dismiss()
            }
        }
    }

    private func openSuggestion() {
        focusedField = nil
        showSuggestion = true
    }

    private func goalField(_ title: String, unit: String, field: DailyGoalsViewModel.Field,
                           text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("\(title) (\(unit))").font(AppTypography.bodyEmphasis)
            TextField(title, text: text)
                .keyboardType(field == .calories ? .numberPad : .decimalPad)
                .matLoggInputStyle()
                .frame(minHeight: 44)
                .focused($focusedField, equals: field)
                .accessibilityLabel("\(title), \(unit)")
                .accessibilityIdentifier("daily-goals-\(field)")
            if let error = viewModel.errors[field] {
                ErrorMessageView(error).font(AppTypography.caption)
            }
        }
    }
}
