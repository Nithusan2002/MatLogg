import Foundation
import Combine

enum PersonalMeasurement: String, Identifiable {
    case weight, height, age

    var id: String { rawValue }
    var title: String {
        switch self {
        case .weight: "Vekt"
        case .height: "Høyde"
        case .age: "Alder"
        }
    }
    var unit: String {
        switch self {
        case .weight: "kg"
        case .height: "cm"
        case .age: "år"
        }
    }
    var step: Double { self == .weight ? 0.1 : 1 }
    var scaleBounds: ClosedRange<Double> {
        switch self {
        case .weight: 20...300
        case .height: 80...250
        case .age: goalBounds
        }
    }
    var goalBounds: ClosedRange<Double> {
        switch self {
        case .weight: GoalCalculator.supportedWeightRange
        case .height: GoalCalculator.supportedHeightRange
        case .age:
            Double(GoalCalculator.supportedAgeRange.lowerBound)...Double(GoalCalculator.supportedAgeRange.upperBound)
        }
    }
    var startingValue: Double {
        switch self {
        case .weight: 70
        case .height: 170
        case .age: 30
        }
    }
    var majorInterval: Int { 10 }
}

/// A temporary editing snapshot. Applying it updates the parent draft, never storage.
@MainActor
final class MeasurementPickerViewModel: ObservableObject {
    let measurement: PersonalMeasurement
    private let allowedRange: ClosedRange<Double>?
    private let scaleBounds: ClosedRange<Double>
    @Published var text: String {
        didSet {
            guard text != oldValue else { return }
            selectedTick = tick(for: parsedValue ?? measurement.startingValue)
            error = nil
        }
    }
    @Published private(set) var selectedTick: Int
    @Published private(set) var error: String?

    init(measurement: PersonalMeasurement, initialText: String, allowedRange: ClosedRange<Double>? = nil) {
        self.measurement = measurement
        self.allowedRange = allowedRange
        let bounds = allowedRange ?? measurement.scaleBounds
        scaleBounds = bounds
        let initial = initialText.trimmingCharacters(in: .whitespacesAndNewlines)
        let defaultText = measurement == .age ? String(Int(measurement.startingValue))
            : String(measurement.startingValue).replacingOccurrences(of: ".", with: ",")
        let draft = initial.isEmpty ? defaultText : initialText
        text = draft
        let value = Double(draft.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")) ?? measurement.startingValue
        let finiteValue = value.isFinite ? value : measurement.startingValue
        selectedTick = Int(((min(max(finiteValue, bounds.lowerBound), bounds.upperBound)
            - bounds.lowerBound) / measurement.step).rounded())
    }

    var tickCount: Int { Int(((scaleBounds.upperBound - scaleBounds.lowerBound) / measurement.step).rounded()) + 1 }

    var rulerPosition: Double? {
        guard let value = parsedValue else { return Double(selectedTick) }
        guard scaleBounds.contains(value) else { return nil }
        return (value - scaleBounds.lowerBound) / measurement.step
    }

    func value(at tick: Int) -> Double { scaleBounds.lowerBound + Double(tick) * measurement.step }

    private func text(at tick: Int) -> String {
        value(at: tick).formatted(.number.locale(Locale(identifier: "nb_NO"))
            .precision(.fractionLength(measurement == .weight ? 1 : 0)))
    }

    private var parsedValue: Double? {
        guard let value = Double(text.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")), value.isFinite, value > 0 else { return nil }
        return value
    }

    private func tick(for value: Double) -> Int {
        Int(((min(max(value, scaleBounds.lowerBound), scaleBounds.upperBound)
            - scaleBounds.lowerBound) / measurement.step).rounded())
    }

    func select(tick: Int) {
        guard (0..<tickCount).contains(tick), tick != selectedTick else { return }
        text = text(at: tick)
    }

    func adjust(by direction: Int) {
        let current = parsedValue ?? measurement.startingValue
        let adjusted = min(max(current + Double(direction) * measurement.step,
                               scaleBounds.lowerBound), scaleBounds.upperBound)
        text = text(at: tick(for: adjusted))
    }

    func confirmedText() -> String? {
        let input = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if measurement == .age, Int(input) == nil {
            error = "Skriv alder i hele år."
            return nil
        }
        guard let value = parsedValue else {
            error = "Skriv et gyldig tall over 0 \(measurement.unit)."
            return nil
        }
        if let allowedRange, !allowedRange.contains(value) {
            error = "Velg et tall fra \(Int(allowedRange.lowerBound)) til \(Int(allowedRange.upperBound)) \(measurement.unit)."
            return nil
        }
        return input
    }
}
