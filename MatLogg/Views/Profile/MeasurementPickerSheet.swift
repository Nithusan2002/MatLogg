import SwiftUI

struct MeasurementPickerSheet: View {
    @StateObject private var viewModel: MeasurementPickerViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @FocusState private var editingValue: Bool
    let explanation: String?
    let onApply: (String) -> Void

    init(measurement: PersonalMeasurement, initialText: String, explanation: String? = nil, onApply: @escaping (String) -> Void) {
        _viewModel = StateObject(wrappedValue: MeasurementPickerViewModel(
            measurement: measurement, initialText: initialText))
        self.explanation = explanation
        self.onApply = onApply
    }

    private var measurement: PersonalMeasurement { viewModel.measurement }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                MatLoggSheetHeader(title: measurement.title, onClose: { dismiss() })

                VStack(spacing: 8) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        TextField("Verdi", text: $viewModel.text)
                            .font(AppTypography.hero)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .focused($editingValue)
                            .accessibilityLabel(measurement.title + ", " + measurement.unit)
                            .accessibilityIdentifier("measurement-picker-value")
                        Text(measurement.unit)
                            .font(AppTypography.title)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    .frame(maxWidth: 240)
                    Text("Dra skalaen eller trykk på tallet.")
                        .font(AppTypography.secondary)
                        .foregroundStyle(AppColors.textSecondary)
                    if let error = viewModel.error {
                        ErrorMessageView(error)
                            .font(AppTypography.secondary)
                            .accessibilityIdentifier("measurement-picker-error")
                    }
                }

                CardContainer {
                    MeasurementRuler(viewModel: viewModel)
                }

                Text(explanation ?? (measurement == .weight
                     ? "Dette er grunnlag for målforslag, ikke en registrering i vekthistorikken."
                     : "Høyden brukes som grunnlag for målforslag."))
                    .font(AppTypography.secondary)
                    .foregroundStyle(AppColors.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                PrimaryButton(title: "Bruk verdi") {
                    if let value = viewModel.confirmedText() {
                        onApply(value)
                        dismiss()
                    }
                }
                .accessibilityIdentifier("measurement-picker-apply")

                Button("Fjern opplysningen") {
                    onApply("")
                    dismiss()
                }
                .font(AppTypography.bodyEmphasis)
                .frame(minHeight: 44)
                .accessibilityIdentifier("measurement-picker-clear")
            }
            .padding(16)
        }
        .accessibilityIdentifier("measurement-picker-sheet")
        .background(AppColors.background.ignoresSafeArea())
        .foregroundStyle(AppColors.ink)
        .tint(AppColors.action)
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Ferdig") { editingValue = false }
            }
        }
        .presentationDetents(dynamicTypeSize.isAccessibilitySize ? [.large] : [.height(640), .large])
        .presentationDragIndicator(.visible)
    }
}
