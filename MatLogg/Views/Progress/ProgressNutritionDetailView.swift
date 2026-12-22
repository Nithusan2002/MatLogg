import Charts
import SwiftUI

struct ProgressNutritionDetailView: View {
    @EnvironmentObject private var auth: AuthViewModel
    @StateObject private var model: ProgressViewModel
    private var metric: ProgressNutritionMetric { model.nutritionMetric }
    @State private var selectedDate: Date?
    private let norwegian = Locale(identifier: "nb_NO")

    init(source: ProgressViewModel) {
        _model = StateObject(wrappedValue: source.makeNutritionDetailModel())
    }

    private var selectedDay: ProgressNutritionReport.Day? {
        let days = model.nutritionReport.days
        if let selectedDate,
           let selected = days.first(where: { Calendar.current.isDate($0.date, inSameDayAs: selectedDate) }) {
            return selected
        }
        return days.last(where: { !$0.meals.isEmpty })
    }

    private struct ReadContext: Equatable {
        let owner: UUID?
        let start: Date
        let end: Date
    }

    var body: some View {
        let interval = model.dateRange.interval
        let owner = auth.currentUser?.id
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                periodControls
                if model.owner == owner {
                    if let message = model.errorMessage {
                        Text(message)
                        Button("Prøv igjen") { Task { await model.load(userId: owner, includeProductNames: true) } }
                    }
                    if model.nutritionReport.entryCount > 0 {
                        report
                    } else if model.isLoading {
                        ProgressView("Henter matloggen …")
                    } else if model.errorMessage == nil {
                        Text("Ingen mat registrert i perioden.")
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
        }
        .matLoggTabBarScrollClearance()
        .background(AppColors.background.ignoresSafeArea())
        .navigationTitle("Mat og næring")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .task(id: ReadContext(owner: owner, start: interval.start, end: interval.end)) {
            await model.load(userId: owner, includeProductNames: true)
        }
    }

    private var periodControls: some View {
        VStack(spacing: 8) {
            Picker("Periode", selection: Binding(get: { model.period }, set: {
                selectedDate = nil
                model.selectPeriod($0)
            })) {
                ForEach(ProgressPeriod.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            HStack {
                Button { move(by: -1) } label: {
                    Image(systemName: "chevron.left").frame(minWidth: 44, minHeight: 44)
                }
                .accessibilityLabel(model.period.previousLabel)
                Spacer()
                Text(model.dateRange.label).multilineTextAlignment(.center)
                Spacer()
                Button { move(by: 1) } label: {
                    Image(systemName: "chevron.right").frame(minWidth: 44, minHeight: 44)
                }
                .accessibilityLabel(model.period.nextLabel)
                .disabled(model.isCurrentPeriod)
            }
            .font(AppTypography.bodyEmphasis)
        }
    }

    private func move(by offset: Int) {
        selectedDate = nil
        model.movePeriod(by: offset)
    }

    private var report: some View {
        let data = model.nutritionReport
        return VStack(alignment: .leading, spacing: 16) {
            CardContainer {
                VStack(alignment: .leading, spacing: 10) {
                    Picker("Næringsstoff", selection: $model.nutritionMetric) {
                        ForEach(data.availableMetrics) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.menu)
                    .accessibilityIdentifier("progress-nutrition-metric")
                    if let total = data.total {
                        Text("\(format(total)) registrert").font(AppTypography.sectionTitle)
                        if model.period != .day, data.daysWithValues > 0 {
                            let basis = metric.isCore ? "logget dag" : "dag med oppgitt verdi"
                            Text("\(format(total / Double(data.daysWithValues))) i snitt per \(basis)")
                                .font(AppTypography.secondary)
                        }
                    }
                    Text(model.overview.coverage).font(AppTypography.secondary)
                    if !metric.isCore {
                        Text("\(metric.title) oppgitt for \(data.entriesWithValues) av \(data.entryCount) matregistreringer på \(data.daysWithValues) av \(data.recordedDays) loggede dager")
                            .font(AppTypography.secondary)
                    }
                    if model.period == .day {
                        if let day = selectedDay { mealChart(day) }
                    } else {
                        periodChart
                        Picker("Valgt dag", selection: daySelection) {
                            ForEach(data.days) { day in
                                Text(dayTitle(day.date)).tag(Optional(day.date))
                            }
                        }
                        .pickerStyle(.menu)
                        .accessibilityIdentifier("progress-nutrition-day")
                    }
                }
            }
            if let day = selectedDay { diary(day) }
        }
    }

    private var daySelection: Binding<Date?> {
        Binding(get: { selectedDay?.date }, set: { selectedDate = $0 })
    }

    private var periodChart: some View {
        Chart(model.nutritionReport.days) { day in
            if let total = day.total {
                if total == 0 {
                    PointMark(x: .value("Dag", day.date, unit: .day), y: .value(metric.unit, total))
                        .foregroundStyle(AppColors.brand)
                } else {
                    BarMark(x: .value("Dag", day.date, unit: .day), y: .value(metric.unit, total))
                        .foregroundStyle(day.date == selectedDay?.date ? AppColors.deepInk : AppColors.brand)
                }
            }
        }
        .chartXScale(domain: model.dateRange.interval.start...model.dateRange.interval.end)
        .chartXSelection(value: Binding(get: { selectedDate }, set: { if let day = $0 { selectedDate = day } }))
        .frame(height: 150)
        .accessibilityLabel("Registrert \(metric.title.lowercased()) per dag")
    }

    private func mealChart(_ day: ProgressNutritionReport.Day) -> some View {
        Chart(day.meals) { meal in
            if let total = meal.total {
                if total == 0 {
                    PointMark(x: .value("Måltid", meal.title), y: .value(metric.unit, total))
                        .foregroundStyle(AppColors.brand)
                } else {
                    BarMark(x: .value("Måltid", meal.title), y: .value(metric.unit, total))
                        .foregroundStyle(AppColors.brand)
                }
            }
        }
        .frame(height: 130)
        .accessibilityLabel("Registrert \(metric.title.lowercased()) per måltid")
    }

    private func diary(_ day: ProgressNutritionReport.Day) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(dayTitle(day.date)).font(AppTypography.sectionTitle).accessibilityAddTraits(.isHeader)
            if day.meals.isEmpty {
                Text("Ingen mat registrert denne dagen.")
            } else if let total = day.total {
                Text("\(format(total)) registrert denne dagen").font(AppTypography.secondary)
            } else {
                Text("Ingen oppgitte verdier for \(metric.title.lowercased()) denne dagen.")
                    .font(AppTypography.secondary)
            }
            ForEach(day.meals) { meal in
                CardContainer {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(meal.title).font(AppTypography.bodyEmphasis).accessibilityAddTraits(.isHeader)
                        ForEach(meal.logs) { log in
                            ViewThatFits(in: .horizontal) {
                                HStack(alignment: .firstTextBaseline) {
                                    foodDescription(log)
                                    Spacer(minLength: 12)
                                    contribution(log)
                                }
                                VStack(alignment: .leading, spacing: 4) {
                                    foodDescription(log)
                                    contribution(log)
                                }
                            }
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("progress-nutrition-food")
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private func foodDescription(_ log: FoodLog) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(model.nutritionProductNames[log.productId] ?? "Ukjent matvare")
                .font(AppTypography.body)
            Text(PortionDisplay.amount(Double(log.amountG), unit: log.resolvedAmountUnit,
                                       portion: log.portionSelection, preparation: log.nutritionPreparation))
                .font(AppTypography.secondary)
        }
    }

    private func contribution(_ log: FoodLog) -> some View {
        Text(metric.value(in: log).map(format) ?? "Ingen verdi").font(AppTypography.secondary)
    }

    private func dayTitle(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(norwegian)).capitalized
    }

    private func format(_ value: Double) -> String {
        let digits = metric == .energy ? 0 : 2
        let precision = metric == .energy ? 1.0 : 0.01
        if value > 0, value < precision {
            return "Under \(precision.formatted(.number.locale(norwegian))) \(metric.unit)"
        }
        return "\(value.formatted(.number.precision(.fractionLength(0...digits)).locale(norwegian))) \(metric.unit)"
    }
}
