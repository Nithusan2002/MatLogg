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
        picker.text = "15,75"
        picker.select(tick: picker.selectedTick)
        #expect(picker.confirmedText() == "15,75")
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
}
