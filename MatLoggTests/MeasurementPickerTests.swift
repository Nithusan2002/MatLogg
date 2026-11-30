import CoreFoundation
import Foundation
import Testing
@testable import MatLogg

@MainActor
struct MeasurementPickerTests {
    @Test func openingAndConfirmingPreservesExactInput() {
        let picker = MeasurementPickerViewModel(measurement: .weight, initialText: "72,25")
        picker.select(tick: picker.selectedTick)
        #expect(picker.confirmedText() == "72,25")
    }

    @Test func rulerSelectionUsesMeasurementStep() {
        let weight = MeasurementPickerViewModel(measurement: .weight, initialText: "70")
        weight.select(tick: 525)
        #expect(weight.confirmedText() == "72,5")
        let height = MeasurementPickerViewModel(measurement: .height, initialText: "170")
        height.select(tick: 98)
        #expect(height.confirmedText() == "178")
    }

    @Test func manualInputOutsideRulerRangeIsPreserved() {
        let picker = MeasurementPickerViewModel(measurement: .weight, initialText: "350,25")
        picker.select(tick: picker.selectedTick)
        #expect(picker.confirmedText() == "350,25")
        #expect(picker.rulerPosition == nil)
        picker.text = "15,75"
        picker.select(tick: picker.selectedTick)
        #expect(picker.confirmedText() == "15,75")
        #expect(picker.rulerPosition == nil)
    }

    @Test(arguments: ["0", "-5", "nan", "inf", "feil", ""])
    func invalidManualValuesCannotBeApplied(value: String) {
        let picker = MeasurementPickerViewModel(measurement: .height, initialText: "170")
        picker.text = value
        #expect(picker.confirmedText() == nil)
        #expect(picker.error != nil)
        picker.text = "178,5"
        #expect(picker.error == nil)
        #expect(picker.confirmedText() == "178,5")
    }

    @Test func duplicateManualCommitKeepsValidationError() {
        let picker = MeasurementPickerViewModel(measurement: .weight, initialText: "70")
        picker.text = "0"
        #expect(picker.confirmedText() == nil)
        #expect(picker.error != nil)
        // SwiftUI may commit the same text again when focus/keyboard state changes.
        picker.text = "0"
        #expect(picker.error != nil)
        #expect(picker.text == "0")
        picker.text = "72,25"
        #expect(picker.error == nil)
        #expect(picker.confirmedText() == "72,25")
    }

    @Test func accessibleAdjustmentsStayWithinRulerBounds() {
        let picker = MeasurementPickerViewModel(measurement: .weight, initialText: "300")
        picker.adjust(by: 1)
        #expect(picker.confirmedText() == "300,0")
        picker.text = "20"
        picker.adjust(by: -1)
        #expect(picker.confirmedText() == "20,0")
        picker.adjust(by: 1)
        #expect(picker.confirmedText() == "20,1")
    }

    @Test func agePickerUsesWholeYearsWithinTheCalculationRange() {
        let picker = MeasurementPickerViewModel(measurement: .age, initialText: "",
                                                allowedRange: PersonalMeasurement.age.goalBounds)
        #expect(picker.text == "30")
        picker.select(tick: 0)
        #expect(picker.confirmedText() == "18")
        picker.text = "17"
        #expect(picker.confirmedText() == nil)
        picker.text = "30,5"
        #expect(picker.confirmedText() == nil)
        picker.text = "120"
        picker.adjust(by: 1)
        #expect(picker.confirmedText() == "120")
    }

    @Test func goalWeightPickerPreservesManualPrecisionWithinTheCalculationRange() {
        let picker = MeasurementPickerViewModel(measurement: .weight, initialText: "350,25",
                                                allowedRange: PersonalMeasurement.weight.goalBounds)
        picker.select(tick: picker.selectedTick)
        #expect(picker.confirmedText() == "350,25")
        picker.text = "501"
        #expect(picker.confirmedText() == nil)
    }

    @Test(arguments: [PersonalMeasurement.weight, .height, .age])
    func rulerCentersItsDefaultAndSelectedTicksAtDifferentWidths(measurement: PersonalMeasurement) throws {
        let picker = MeasurementPickerViewModel(measurement: measurement, initialText: "",
                                                allowedRange: measurement.goalBounds)
        let initial = picker.selectedTick
        let defaultPosition = try #require(picker.rulerPosition)
        #expect(abs(picker.value(at: initial) - measurement.startingValue) < 0.0001)
        picker.select(tick: initial - 3)
        let selected = picker.selectedTick
        let selectedPosition = try #require(picker.rulerPosition)
        #expect(selected == initial - 3)
        let widths: [CGFloat] = [280, 330, 400]
        for width in widths {
            let layout = MeasurementRulerLayout(width: width, tickCount: picker.tickCount)
            #expect(abs(layout.position(of: initial, around: defaultPosition) - width / 2) < 0.0001)
            #expect(abs(layout.position(of: selected, around: selectedPosition) - width / 2) < 0.0001)
            #expect(layout.position(of: initial, around: selectedPosition) > width / 2)
        }
    }

    @Test func rulerRepresentsManualDecimalsBetweenTicks() throws {
        for (measurement, input) in [(PersonalMeasurement.weight, " 72,25 "), (.height, "178,5")] {
            let picker = MeasurementPickerViewModel(measurement: measurement, initialText: input)
            let position = try #require(picker.rulerPosition)
            let layout = MeasurementRulerLayout(width: 330, tickCount: picker.tickCount)
            let lowerTick = Int(position.rounded(.down))
            #expect(abs(layout.position(of: lowerTick, around: position) - 159) < 0.0001)
            #expect(abs(layout.position(of: lowerTick + 1, around: position) - 171) < 0.0001)
            #expect(picker.confirmedText() == input.trimmingCharacters(in: .whitespaces))
        }
    }

    @Test func rulerDragMovesBetweenTicksBeforeSnappingTheValue() {
        let layout = MeasurementRulerLayout(width: 330, tickCount: 151)
        let threePoints = layout.position(after: 3, from: 70)
        let ninePoints = layout.position(after: 9, from: 70)
        #expect(layout.position(of: 70, around: threePoints) == 168)
        #expect(layout.position(of: 70, around: ninePoints) == 174)
        #expect(layout.nearestTick(to: threePoints) == 70)
        #expect(layout.nearestTick(to: ninePoints) == 69)
        #expect(layout.position(after: -3, from: 70.5) == 70.75)
        #expect(layout.position(after: 1_000, from: 70) == 0)
        #expect(layout.position(after: -1_000, from: 70) == 150)
    }
}
