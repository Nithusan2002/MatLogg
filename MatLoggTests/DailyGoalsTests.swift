import Foundation
import Testing
@testable import MatLogg

@MainActor
struct DailyGoalsTests {
    private func goal(userId: UUID = UUID()) -> Goal {
        Goal(userId: userId, goalType: "weight_loss", dailyCalories: 2137,
             proteinTargetG: 123.45678, carbsTargetG: 201.23456, fatTargetG: 68.98765,
             intent: .lose, pace: .standard, activityLevel: .hoy)
    }

    @Test func decodesGoalStoredByVersionWithSafeModeField() throws {
        let id = UUID()
        let userId = UUID()
        let data = Data("""
        {
          "id": "\(id.uuidString)",
          "userId": "\(userId.uuidString)",
          "goalType": "maintain",
          "dailyCalories": 2100,
          "proteinTargetG": 120,
          "carbsTargetG": 250,
          "fatTargetG": 70,
          "safeModeEnabled": true,
          "createdDate": 0
        }
        """.utf8)

        let goal = try JSONDecoder().decode(Goal.self, from: data)

        #expect(goal.id == id)
        #expect(goal.userId == userId)
        #expect(goal.dailyCalories == 2100)
    }

    @Test func unchangedSavePreservesExactValuesAndDoesNotEnqueueAnEvent() async {
        let repository = GoalRepositoryStub()
        let original = goal()
        let vm = DailyGoalsViewModel(repository: repository)
        vm.begin(goal: original, userId: original.userId)
        #expect(await vm.save())
        #expect(vm.didSave)
        #expect(repository.saved.isEmpty)
        #expect(Float(vm.protein.replacingOccurrences(of: ",", with: ".")) == original.proteinTargetG)
    }

    @Test func editsPreserveOtherValuesAndMetadataAndPublishAfterSave() async {
        let repository = GoalRepositoryStub()
        let original = goal()
        var published: Goal?
        let vm = DailyGoalsViewModel(repository: repository) { published = $0 }
        vm.begin(goal: original, userId: original.userId)
        vm.protein = "134,75"
        #expect(await vm.save())
        #expect(published?.proteinTargetG == 134.75)
        #expect(published?.carbsTargetG == original.carbsTargetG)
        #expect(published?.fatTargetG == original.fatTargetG)
        #expect(published?.dailyCalories == original.dailyCalories)
        #expect(published?.intent == original.intent)
        #expect(published?.pace == original.pace)
        #expect(published?.activityLevel == original.activityLevel)
        #expect(published?.userId == original.userId)
        #expect(repository.saved.count == 1)
    }

    @Test(arguments: ["", "0", "1199", "4501", "2000.5", "nan", "9999999999999999999999999"])
    func rejectsInvalidCalories(value: String) async {
        let repository = GoalRepositoryStub()
        let original = goal()
        let vm = DailyGoalsViewModel(repository: repository)
        vm.begin(goal: original, userId: original.userId)
        vm.calories = value
        #expect(!(await vm.save()))
        #expect(vm.errors[.calories] != nil)
        #expect(repository.saved.isEmpty)
    }

    @Test(arguments: ["", "-1", "nan", "inf", "1e40", "1e19", "ikke et tall"])
    func rejectsInvalidMacros(value: String) async {
        let repository = GoalRepositoryStub()
        let original = goal()
        let vm = DailyGoalsViewModel(repository: repository)
        vm.begin(goal: original, userId: original.userId)
        vm.protein = value
        vm.carbs = value
        vm.fat = value
        #expect(!(await vm.save()))
        #expect(vm.errors.count == 3)
        #expect(repository.saved.isEmpty)
    }

    @Test(arguments: [1200, 4500])
    func acceptsCalorieBoundariesAndZeroMacros(calories: Int) async {
        let repository = GoalRepositoryStub()
        let vm = DailyGoalsViewModel(repository: repository)
        vm.begin(goal: nil, userId: UUID())
        vm.calories = String(calories)
        vm.protein = "0"
        vm.carbs = "0"
        vm.fat = "0"
        #expect(await vm.save())
        #expect(repository.saved.last?.dailyCalories == calories)
    }

    @Test func failureRetainsDraftAndRetryPublishesOnlyAfterSuccess() async {
        let repository = GoalRepositoryStub()
        repository.shouldFail = true
        let original = goal()
        var publications = 0
        let vm = DailyGoalsViewModel(repository: repository) { _ in publications += 1 }
        vm.begin(goal: original, userId: original.userId)
        vm.calories = "2345"
        #expect(!(await vm.save()))
        #expect(vm.calories == "2345")
        #expect(vm.errorMessage != nil)
        #expect(!vm.isSaving && !vm.didSave)
        #expect(publications == 0)
        repository.shouldFail = false
        #expect(await vm.save())
        #expect(publications == 1)
        #expect(repository.saved.count == 1)
    }

    @Test func repeatedSaveWhileSuspendedWritesOnce() async {
        let repository = GoalRepositoryStub()
        repository.suspend = true
        let original = goal()
        let vm = DailyGoalsViewModel(repository: repository)
        vm.begin(goal: original, userId: original.userId)
        vm.calories = "2345"
        let first = Task { await vm.save() }
        while repository.continuation == nil { await Task.yield() }
        #expect(vm.isSaving)
        #expect(!(await vm.save()))
        repository.continuation?.resume()
        #expect(await first.value)
        #expect(repository.saved.count == 1)
    }

    @Test func discardAndReopenRestoreOriginalWithoutWriting() {
        let repository = GoalRepositoryStub()
        let original = goal()
        let vm = DailyGoalsViewModel(repository: repository)
        vm.begin(goal: original, userId: original.userId)
        vm.calories = "2345"
        vm.discard()
        vm.begin(goal: original, userId: original.userId)
        #expect(vm.calories == "2137")
        #expect(repository.saved.isEmpty)
    }

    @Test func missingSessionAndMismatchedOwnerNeverReuseAnotherUsersGoal() async {
        let repository = GoalRepositoryStub()
        let vm = DailyGoalsViewModel(repository: repository)
        vm.begin(goal: goal(), userId: UUID())
        #expect(!vm.hasGoal && vm.calories.isEmpty)
        vm.begin(goal: nil, userId: nil)
        #expect(!(await vm.save()))
        #expect(repository.saved.isEmpty)
    }

    @Test func suggestionRecalculatesFromStoredAgeAndOnlyAppliesToDraft() throws {
        let original = goal()
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let calendar = Calendar(identifier: .gregorian)
        let birthDate = calendar.date(byAdding: .year, value: -30, to: now)!
        let details = PersonalDetails(weightKg: 75, heightCm: 180, birthDate: birthDate, gender: .mann)
        let suggestionVM = GoalSuggestionViewModel(goal: original, details: details, now: now, calendar: calendar)
        #expect(!suggestionVM.showsMissingDetails)
        let initial = try #require(suggestionVM.suggestion).calories
        suggestionVM.activity = .veldigHoy
        let active = try #require(suggestionVM.suggestion).calories
        #expect(active != initial)
        suggestionVM.intent = .gain
        let gaining = try #require(suggestionVM.suggestion).calories
        #expect(gaining != active)
        suggestionVM.pace = .fast
        let fast = try #require(suggestionVM.suggestion)
        #expect(fast.calories != gaining)
        let repository = GoalRepositoryStub()
        let editor = DailyGoalsViewModel(repository: repository)
        editor.begin(goal: original, userId: original.userId)
        #expect(editor.calories == "2137")
        editor.apply(fast)
        #expect(editor.calories == String(fast.calories))
        #expect(repository.saved.isEmpty)
    }

    @Test func automaticSuggestionUsesTheSameWholeGramsInThePreviewAndDraft() throws {
        let wizard = GoalSuggestionViewModel(goal: nil, details: PersonalDetails(weightKg: 80, heightCm: 166))
        wizard.ageText = "30"
        wizard.formulaVariant = .mann
        let proposal = try #require(wizard.suggestion)
        #expect(proposal.calories == 2330)
        #expect(proposal.macros.proteinG == 87)
        #expect(proposal.macros.carbsG == 291)
        #expect(proposal.macros.fatG == 91)

        let repository = GoalRepositoryStub()
        let editor = DailyGoalsViewModel(repository: repository)
        editor.begin(goal: nil, userId: UUID())
        editor.apply(proposal)
        #expect(editor.protein == "87")
        #expect(editor.carbs == "291")
        #expect(editor.fat == "91")
        #expect(repository.saved.isEmpty)
    }

    @Test func invalidPersonalDetailsDoNotProduceAGuessedSuggestion() {
        let details = PersonalDetails(weightKg: .infinity, heightCm: .nan, birthDate: Date())
        let vm = GoalSuggestionViewModel(goal: nil, details: details)
        #expect(vm.needsWeight && vm.needsHeight)
        #expect(vm.suggestion == nil)
    }

    @Test func minorsAndUnspecifiedFormulaBasisDoNotProduceSuggestions() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let calendar = Calendar(identifier: .gregorian)
        let minorBirthDate = calendar.date(byAdding: .year, value: -17, to: now)!
        let adultBirthDate = calendar.date(byAdding: .year, value: -30, to: now)!
        let minor = GoalSuggestionViewModel(
            goal: nil,
            details: PersonalDetails(weightKg: 60, heightCm: 170, birthDate: minorBirthDate, gender: .kvinne),
            now: now,
            calendar: calendar
        )
        let unspecified = GoalSuggestionViewModel(
            goal: nil,
            details: PersonalDetails(weightKg: 75, heightCm: 180, birthDate: adultBirthDate, gender: .annet),
            now: now,
            calendar: calendar
        )
        #expect(minor.suggestion == nil)
        #expect(!minor.showsMissingDetails)
        minor.ageText = "30"
        #expect(minor.suggestion == nil)
        #expect(unspecified.suggestion == nil)
        unspecified.formulaVariant = .mann
        #expect(unspecified.suggestion == nil)
    }

    @Test func suggestionUsesTemporaryValuesOnlyForMissingDetails() throws {
        let details = PersonalDetails(heightCm: 175)
        let vm = GoalSuggestionViewModel(goal: nil, details: details)
        #expect(vm.showsMissingDetails)
        #expect(vm.needsWeight && !vm.needsHeight && vm.needsAge && vm.needsFormulaVariant)
        vm.intent = .gain
        vm.pace = .fast
        vm.weightText = "72,5"
        vm.heightText = "5"
        vm.formulaVariant = .mann
        vm.ageText = "17"
        #expect(vm.suggestion == nil)
        vm.ageText = "30"
        let proposal = try #require(vm.suggestion)
        #expect(proposal.intent == .gain && proposal.pace == .fast)
        let reopened = GoalSuggestionViewModel(goal: nil, details: details)
        #expect(reopened.weightText.isEmpty && reopened.ageText.isEmpty)
        #expect(reopened.suggestion == nil)
    }

    @Test func savedGoalAndSyncEventSurviveReopeningLocalStore() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("goals.sqlite")
        let userId = UUID()
        var eventId: UUID?
        do {
            let repository = LocalGoalRepository(store: try LocalStore(databaseURL: url))
            let vm = DailyGoalsViewModel(repository: repository)
            vm.begin(goal: nil, userId: userId)
            vm.calories = "2100"
            vm.protein = "120,25"
            vm.carbs = "220,75"
            vm.fat = "70,125"
            #expect(await vm.save())
            let events = repository.store.fetchPendingEvents(limit: 10)
            #expect(events.count == 1)
            eventId = events.first?.eventId
        }
        let reopened = try LocalStore(databaseURL: url)
        let saved = try #require(try reopened.getLatestGoal(userId: userId))
        #expect(saved.dailyCalories == 2100)
        #expect(saved.proteinTargetG == 120.25)
        #expect(saved.carbsTargetG == 220.75)
        #expect(saved.fatTargetG == 70.125)
        let event = try #require(reopened.fetchPendingEvents(limit: 10).first)
        #expect(event.eventId == eventId)
        #expect(event.type == "goal.set")
        #expect(event.entityId == saved.id.uuidString)
    }
}

@MainActor
private final class GoalRepositoryStub: GoalRepository {
    var saved: [Goal] = []
    var shouldFail = false
    var suspend = false
    var continuation: CheckedContinuation<Void, Never>?
    func saveGoal(_ goal: Goal) async throws {
        if suspend { await withCheckedContinuation { continuation = $0 } }
        if shouldFail { throw CocoaError(.fileWriteUnknown) }
        saved.append(goal)
    }
    func latestGoal(userId: UUID) async -> Goal? { saved.last { $0.userId == userId } }
}

private struct LocalGoalRepository: GoalRepository {
    let store: LocalStore
    func saveGoal(_ goal: Goal) async throws { try store.saveGoal(goal) }
    func latestGoal(userId: UUID) async throws  -> Goal? { try store.getLatestGoal(userId: userId) }
}
