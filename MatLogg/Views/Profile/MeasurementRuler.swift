import SwiftUI

struct MeasurementRuler: View {
    private struct Drag {
        let start: Double
        let position: Double
    }

    @ObservedObject var viewModel: MeasurementPickerViewModel
    var acceptsDragSelection = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @GestureState private var isDragging = false
    @State private var drag: Drag?

    private var measurement: PersonalMeasurement { viewModel.measurement }

    var body: some View {
        GeometryReader { geometry in
            let layout = MeasurementRulerLayout(width: geometry.size.width, tickCount: viewModel.tickCount)
            let selectedTick = viewModel.selectedTick
            let markerPosition = drag?.position ?? viewModel.rulerPosition
            ZStack(alignment: .top) {
                Color.clear
                ForEach(layout.visibleTicks(around: selectedTick), id: \.self) { tick in
                    tickMark(tick)
                        .position(x: layout.position(of: tick, around: markerPosition ?? Double(selectedTick)), y: 51)
                }
                if markerPosition != nil {
                    Capsule()
                        .fill(AppColors.action)
                        .frame(width: 3, height: 48)
                        .allowsHitTesting(false)
                }
            }
            .clipped()
            .contentShape(Rectangle())
            .simultaneousGesture(rulerDrag(layout))
        }
        .frame(height: 100)
        .onChange(of: isDragging) { _, dragging in
            if !dragging { endDrag() }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(measurement.title)
        .accessibilityValue(viewModel.text + " " + measurement.unit)
        .accessibilityHint(viewModel.rulerPosition == nil
                           ? "Verdien er utenfor skalaen. Sveip opp eller ned for å justere."
                           : "Sveip opp eller ned for å justere verdien.")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: viewModel.adjust(by: 1)
            case .decrement: viewModel.adjust(by: -1)
            @unknown default: break
            }
        }
        .accessibilityIdentifier("measurement-picker-ruler")
    }

    private func tickMark(_ tick: Int) -> some View {
        let value = viewModel.value(at: tick)
        let major = measurement == .age ? Int(value).isMultiple(of: 10)
            : tick.isMultiple(of: measurement.majorInterval)
        return VStack(spacing: 12) {
            Rectangle()
                .fill(major ? AppColors.ink : AppColors.textSecondary)
                .frame(width: major ? 2 : 1, height: major ? 38 : 20)
            if major {
                Text(value, format: .number.precision(.fractionLength(0)))
                    .font(AppTypography.caption)
                    .fixedSize()
            }
        }
        .frame(height: 90, alignment: .top)
    }

    private func rulerDrag(_ layout: MeasurementRulerLayout) -> some Gesture {
        DragGesture(minimumDistance: 8)
            .updating($isDragging) { _, dragging, _ in dragging = true }
            .onChanged { gesture in
                guard acceptsDragSelection else { return }
                let translation = gesture.translation
                guard drag != nil || abs(translation.width) > abs(translation.height) else { return }
                let start = drag?.start ?? viewModel.rulerPosition ?? Double(viewModel.selectedTick)
                let position = layout.position(after: translation.width, from: start)
                drag = Drag(start: start, position: position)
                viewModel.select(tick: layout.nearestTick(to: position))
            }
            .onEnded { _ in endDrag() }
    }

    private func endDrag() {
        guard drag != nil else { return }
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.14)) {
            drag = nil
        }
    }
}

struct MeasurementRulerLayout {
    let width: CGFloat
    let tickCount: Int
    private let tickSpacing: CGFloat = 12

    func visibleTicks(around selectedTick: Int) -> ClosedRange<Int> {
        let visibleOnEachSide = Int((width / (2 * tickSpacing)).rounded(.up))
        return max(0, selectedTick - visibleOnEachSide)...min(tickCount - 1, selectedTick + visibleOnEachSide)
    }

    func position(of tick: Int, around selectedPosition: Double) -> CGFloat {
        width / 2 + CGFloat(Double(tick) - selectedPosition) * tickSpacing
    }

    func position(after translation: CGFloat, from start: Double) -> Double {
        min(max(0, start - Double(translation / tickSpacing)), Double(tickCount - 1))
    }

    func nearestTick(to position: Double) -> Int {
        Int(position.rounded())
    }
}
