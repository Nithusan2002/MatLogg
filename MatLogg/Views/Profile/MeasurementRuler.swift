import SwiftUI

struct MeasurementRuler: View {
    @ObservedObject var viewModel: MeasurementPickerViewModel
    var acceptsScrollSelection = true

    private var measurement: PersonalMeasurement { viewModel.measurement }

    var body: some View {
        GeometryReader { geometry in
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: 0) {
                    ForEach(0..<viewModel.tickCount, id: \.self) { tick in
                        let value = viewModel.value(at: tick)
                        let major = measurement == .age ? Int(value).isMultiple(of: 10)
                            : tick.isMultiple(of: measurement.majorInterval)
                        VStack(spacing: 12) {
                            Rectangle()
                                .fill(major ? AppColors.ink : AppColors.textSecondary)
                                .frame(width: major ? 2 : 1, height: major ? 38 : 20)
                            if major {
                                Text(value.formatted(.number.precision(.fractionLength(0))))
                                    .font(AppTypography.caption)
                                    .fixedSize()
                            }
                        }
                        .frame(width: 12, height: 90, alignment: .top)
                        .id(tick)
                    }
                }
                .scrollTargetLayout()
            }
            .contentMargins(.horizontal, max(0, (geometry.size.width - 12) / 2), for: .scrollContent)
            .scrollIndicators(.hidden)
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: Binding<Int?>(
                get: { viewModel.selectedTick },
                set: { if acceptsScrollSelection, let tick = $0 { viewModel.select(tick: tick) } }
            ), anchor: .center)
            .overlay(alignment: .top) {
                Capsule()
                    .fill(AppColors.action)
                    .frame(width: 3, height: 48)
                    .offset(y: -6)
                    .allowsHitTesting(false)
            }
        }
        .frame(height: 100)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(measurement.title)
        .accessibilityValue(viewModel.text + " " + measurement.unit)
        .accessibilityHint("Sveip opp eller ned for å justere verdien.")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: viewModel.adjust(by: 1)
            case .decrement: viewModel.adjust(by: -1)
            @unknown default: break
            }
        }
        .accessibilityIdentifier("measurement-picker-ruler")
    }
}
