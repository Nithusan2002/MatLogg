import SwiftUI

struct GoalMeasurementEditor: View {
    @StateObject private var viewModel: MeasurementPickerViewModel
    let editingValue: FocusState<Bool>.Binding
    let onCancel: () -> Void
    let onApply: (String) -> Void

    init(measurement: PersonalMeasurement, initialText: String, editingValue: FocusState<Bool>.Binding,
         onCancel: @escaping () -> Void, onApply: @escaping (String) -> Void) {
        _viewModel = StateObject(wrappedValue: MeasurementPickerViewModel(
            measurement: measurement, initialText: initialText, allowedRange: measurement.goalBounds))
        self.editingValue = editingValue
        self.onCancel = onCancel
        self.onApply = onApply
    }

    var body: some View {
        let measurement = viewModel.measurement
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(measurement.title)
                    .font(AppTypography.sectionTitle)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button("Avbryt", action: onCancel)
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("goal-measurement-cancel")
            }
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                TextField("Verdi", text: $viewModel.text)
                    .font(AppTypography.heroValue)
                    .multilineTextAlignment(.center)
                    .keyboardType(measurement == .age ? .numberPad : .decimalPad)
                    .focused(editingValue)
                    .accessibilityLabel("\(measurement.title) (\(measurement.unit))")
                    .accessibilityIdentifier("goal-measurement-value")
                Text(measurement.unit)
                    .font(AppTypography.title)
                    .foregroundStyle(AppColors.textSecondary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 48)
            .matLoggFieldSurface()
            Text("Dra skalaen eller trykk på tallet.")
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
            MeasurementRuler(viewModel: viewModel, acceptsScrollSelection: !editingValue.wrappedValue)
            if let error = viewModel.error {
                ErrorMessageView(error)
            }
            PrimaryButton(title: "Bruk verdi", height: 44) {
                if let value = viewModel.confirmedText() {
                    onApply(value)
                }
            }
            .accessibilityIdentifier("goal-measurement-apply")
        }
    }
}
