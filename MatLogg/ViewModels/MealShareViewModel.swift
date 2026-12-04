import Combine
import Foundation
import UIKit

enum MealShareOutput: String, CaseIterable, Identifiable {
    case card, sticker
    var id: String { rawValue }
    var title: String { self == .card ? "Kort" : "Klistremerke" }
}

enum MealShareStickerTone: String, CaseIterable, Identifiable {
    case light, dark
    var id: String { rawValue }
    var title: String { self == .light ? "Lys tekst" : "Mørk tekst" }
}

struct MealShareLogSource {
    let userId: UUID
    let date: Date
    let mealType: String
    let title: String
    let logs: [FoodLog]
    let productNames: [UUID: String]
}

struct MealShareLogRow: Identifiable {
    let id: UUID
    let title: String
    let amount: String
}

enum MealShareStyle: String, CaseIterable, Identifiable {
    case light, dark, photo
    var id: String { rawValue }
    var title: String {
        switch self { case .light: return "Lys"; case .dark: return "Mørk"; case .photo: return "Foto" }
    }
}

enum MealShareFormat: String, CaseIterable, Identifiable {
    case portrait, story
    var id: String { rawValue }
    var title: String { self == .portrait ? "3:4" : "9:16" }
    var canvasSize: CGSize { CGSize(width: 360, height: self == .portrait ? 480 : 640) }
    var aspectRatio: CGFloat { canvasSize.width / canvasSize.height }
}

struct MealShareContent: Codable, Equatable {
    var calories = true
    var protein = true
    var carbs = true
    var fat = true
    var logo = true

    enum CodingKeys: String, CodingKey { case calories, protein, carbs, fat, logo }

    var hasMacros: Bool { protein || carbs || fat }
    var hasNutrition: Bool { calories || hasMacros }
    var selectedCount: Int { [calories, protein, carbs, fat, logo].filter { $0 }.count }
}

extension MealShareContent {
    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        calories = try values.decodeIfPresent(Bool.self, forKey: .calories) ?? true
        protein = try values.decodeIfPresent(Bool.self, forKey: .protein) ?? true
        carbs = try values.decodeIfPresent(Bool.self, forKey: .carbs) ?? true
        fat = try values.decodeIfPresent(Bool.self, forKey: .fat) ?? true
        // Existing nutrient preferences predate the optional logo.
        logo = try values.decodeIfPresent(Bool.self, forKey: .logo) ?? true
    }
}

struct MealShareSnapshot {
    var name: String
    let imageData: Data?
    let nutrition: NutritionBreakdown
    let sourceText: String?
    var basisText: String? = nil

    init?(source: MealShareLogSource, selectedIDs: Set<UUID>, title: String, showSource: Bool) {
        let logs = source.logs.filter { selectedIDs.contains($0.id) }
        guard !logs.isEmpty, logs.count == selectedIDs.count, Set(logs.map(\.id)).count == logs.count,
              logs.allSatisfy({ log in
                  log.userId == source.userId && log.mealType == source.mealType &&
                  Calendar.current.isDate(log.loggedDate, inSameDayAs: source.date) &&
                  NutritionCalculator.scaledSnapshot(calories: log.calories, protein: log.proteinG,
                      carbs: log.carbsG, fat: log.fatG, from: log.amountG, to: log.amountG) != nil
              }) else { return nil }
        let total = NutritionCalculator.totals(for: logs)
        guard [total.calories, total.protein, total.carbs, total.fat].allSatisfy({ $0.isFinite && $0 >= 0 }) else { return nil }
        name = title
        imageData = nil
        nutrition = total
        basisText = "For valgte matvarer"
        let sources = Set(logs.map { $0.nutritionSource?.displayName ?? "Ukjent (eldre registrering)" }).sorted()
        sourceText = showSource ? "Kilder: " + sources.joined(separator: " · ") : nil
    }

    @MainActor
    init?(meal: SavedMeal, preview: SavedMealNutritionPreview, showSource: Bool) {
        guard preview.validAmounts != nil, let total = preview.total,
              [total.calories, total.protein, total.carbs, total.fat].allSatisfy({ $0.isFinite && $0 >= 0 }) else { return nil }
        name = meal.name
        imageData = meal.localImageData
        nutrition = total
        let sources = Set(meal.items.map { $0.nutritionSource.rawValue }).sorted().map {
            switch $0 { case "matvaretabellen": return "Matvaretabellen"
            case "openFoodFacts": return "Open Food Facts"
            default: return "Brukeroppgitt" }
        }
        sourceText = showSource ? "Kilder: " + sources.joined(separator: " · ") : nil
    }
}

@MainActor
protocol MealSharePreferences {
    var style: MealShareStyle { get set }
    var format: MealShareFormat { get set }
    var content: MealShareContent { get set }
    var output: MealShareOutput { get set }
    var stickerTone: MealShareStickerTone { get set }
}

@MainActor
final class LocalMealSharePreferences: MealSharePreferences {
    private let defaults: UserDefaults
    init(defaults: UserDefaults) { self.defaults = defaults }
    var output: MealShareOutput {
        get { MealShareOutput(rawValue: defaults.string(forKey: "mealShareOutput") ?? "") ?? .card }
        set { defaults.set(newValue.rawValue, forKey: "mealShareOutput") }
    }
    var stickerTone: MealShareStickerTone {
        get { MealShareStickerTone(rawValue: defaults.string(forKey: "mealShareStickerTone") ?? "") ?? .light }
        set { defaults.set(newValue.rawValue, forKey: "mealShareStickerTone") }
    }
    var style: MealShareStyle {
        get { MealShareStyle(rawValue: defaults.string(forKey: "mealShareStyle") ?? "") ?? .light }
        set { defaults.set(newValue.rawValue, forKey: "mealShareStyle") }
    }
    var format: MealShareFormat {
        get { MealShareFormat(rawValue: defaults.string(forKey: "mealShareFormat") ?? "") ?? .story }
        set { defaults.set(newValue.rawValue, forKey: "mealShareFormat") }
    }
    var content: MealShareContent {
        get {
            guard let data = defaults.data(forKey: "mealShareContent"),
                  let content = try? JSONDecoder().decode(MealShareContent.self, from: data) else {
                return MealShareContent()
            }
            return content
        }
        set {
            guard let data = try? JSONEncoder().encode(newValue) else { return }
            defaults.set(data, forKey: "mealShareContent")
        }
    }
}

@MainActor
protocol MealShareRendering {
    func render(snapshot: MealShareSnapshot, style: MealShareStyle, photo: UIImage?, content: MealShareContent, format: MealShareFormat) async throws -> UIImage
    func renderSticker(snapshot: MealShareSnapshot, tone: MealShareStickerTone, content: MealShareContent) async throws -> UIImage
}

@MainActor
final class MealShareViewModel: ObservableObject {
    struct SharedImage: Identifiable {
        let id = UUID()
        let image: UIImage
        let pngData: Data
    }
    @Published private(set) var snapshot: MealShareSnapshot?
    @Published private(set) var photo: UIImage?
    @Published private(set) var style: MealShareStyle = .light
    @Published private(set) var format: MealShareFormat = .story
    @Published private(set) var content = MealShareContent()
    @Published private(set) var output: MealShareOutput = .card
    @Published private(set) var stickerTone: MealShareStickerTone = .light
    @Published private(set) var title = ""
    @Published private(set) var logRows: [MealShareLogRow] = []
    @Published private(set) var selectedLogIDs: Set<UUID> = []
    var canExport: Bool {
        snapshot != nil && (content.hasNutrition || content.logo ||
            !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || (output == .card && photo != nil))
    }
    private var logSource: MealShareLogSource?
    private var showSource = false
    @Published private(set) var isPreparing = false
    @Published private(set) var isExporting = false
    @Published private(set) var isSaving = false
    var isWorking: Bool { isExporting || isSaving }
    @Published var saveNotice: String?
    @Published private(set) var errorMessage: String?
    @Published private(set) var photoWarning: String?
    @Published var sharedImage: SharedImage?
    private let renderer: any MealShareRendering
    private let photoSaver: any MealSharePhotoSaving
    private var preferences: any MealSharePreferences
    private var generation = UUID()

    init(renderer: any MealShareRendering, preferences: any MealSharePreferences, photoSaver: any MealSharePhotoSaving) {
        self.renderer = renderer
        self.preferences = preferences
        self.photoSaver = photoSaver
    }

    private func begin(showsEnergy: Bool) {
        reset()
        style = preferences.style
        format = preferences.format
        content = preferences.content
        // Apply the current privacy choice without overwriting the saved export preference.
        if !showsEnergy { content.calories = false }
        output = preferences.output
        stickerTone = preferences.stickerTone
    }

    func open(source: MealShareLogSource, showSource: Bool, showsEnergy: Bool) {
        begin(showsEnergy: showsEnergy)
        logSource = source
        self.showSource = showSource
        title = source.title
        selectedLogIDs = Set(source.logs.map(\.id))
        logRows = source.logs.map {
            MealShareLogRow(id: $0.id, title: source.productNames[$0.productId] ?? "Ukjent produkt",
                amount: PortionDisplay.amount(Double($0.amountG), unit: $0.resolvedAmountUnit,
                    portion: $0.portionSelection, preparation: $0.nutritionPreparation))
        }
        rebuildSnapshot()
    }

    func toggleLog(_ id: UUID) {
        guard !isWorking, logRows.contains(where: { $0.id == id }) else { return }
        if selectedLogIDs.contains(id) { selectedLogIDs.remove(id) } else { selectedLogIDs.insert(id) }
        rebuildSnapshot()
    }

    private func rebuildSnapshot() {
        guard let logSource else { return }
        snapshot = MealShareSnapshot(source: logSource, selectedIDs: selectedLogIDs, title: title, showSource: showSource)
        errorMessage = snapshot == nil ? "Velg minst én matvare med gyldig mengde og næringsgrunnlag." : nil
    }

    func setTitle(_ value: String) {
        guard !isWorking else { return }
        title = String(value.prefix(100))
        if logSource != nil { rebuildSnapshot() } else { snapshot?.name = title }
    }

    func selectOutput(_ value: MealShareOutput) {
        guard !isWorking else { return }
        output = value
        preferences.output = value
    }

    func selectStickerTone(_ value: MealShareStickerTone) {
        guard !isWorking else { return }
        stickerTone = value
        preferences.stickerTone = value
    }

    func open(meal: SavedMeal, preview: SavedMealNutritionPreview, showSource: Bool, showsEnergy: Bool = true) async {
        begin(showsEnergy: showsEnergy)
        guard let value = MealShareSnapshot(meal: meal, preview: preview, showSource: showSource) else {
            errorMessage = "Kontroller mengdene og næringsgrunnlaget før du deler måltidet."
            return
        }
        snapshot = value
        title = value.name
        isPreparing = true
        let request = generation
        let data = value.imageData
        let decoded = await Task.detached(priority: .userInitiated) { data.flatMap { UIImage(data: $0) } }.value
        guard request == generation, !Task.isCancelled else { return }
        photo = decoded
        if data != nil && decoded == nil { photoWarning = "Bildet kunne ikke leses. Kortet deles uten bilde." }
        isPreparing = false
    }

    func select(_ style: MealShareStyle) {
        guard !isWorking else { return }
        self.style = style
        preferences.style = style
        if snapshot != nil { errorMessage = nil }
    }

    func export() async {
        guard canExport, let snapshot, !isPreparing, !isWorking else { return }
        let request = generation
        defer { if request == generation { isExporting = false } }
        isExporting = true
        errorMessage = nil
        do {
            let image = try await render(snapshot)
            guard let pngData = image.pngData() else { throw CocoaError(.coderInvalidValue) }
            guard request == generation, !Task.isCancelled else { return }
            sharedImage = SharedImage(image: image, pngData: pngData)
        } catch {
            guard request == generation, !Task.isCancelled else { return }
            errorMessage = "Kunne ikke lage bildet. Prøv igjen."
        }
    }

    func setContent(_ content: MealShareContent) {
        guard !isWorking else { return }
        self.content = content
        preferences.content = content
        if snapshot != nil { errorMessage = nil }
    }

    func selectFormat(_ format: MealShareFormat) {
        guard !isWorking else { return }
        self.format = format
        preferences.format = format
        if snapshot != nil { errorMessage = nil }
    }

    func saveToPhotos() async {
        guard canExport, let snapshot, !isPreparing, !isWorking else { return }
        let request = generation
        isSaving = true
        saveNotice = nil
        errorMessage = nil
        defer { if request == generation { isSaving = false } }
        do {
            try await photoSaver.requestAuthorization()
            guard request == generation, !Task.isCancelled else { return }
            let image = try await render(snapshot)
            guard request == generation, !Task.isCancelled else { return }
            try await photoSaver.save(image)
            guard request == generation, !Task.isCancelled else { return }
            saveNotice = "Bildet er lagret i Bilder."
        } catch {
            guard request == generation, !Task.isCancelled else { return }
            if let error = error as? MealSharePhotoSaveError, case .accessDenied = error {
                saveNotice = "Spor Mat har ikke tillatelse til å lagre bilder. Du kan gi tilgang til å legge til bilder i Innstillinger."
            } else {
                saveNotice = "Kunne ikke lagre bildet. Prøv igjen."
            }
        }
    }

    private func render(_ snapshot: MealShareSnapshot) async throws -> UIImage {
        if output == .sticker {
            return try await renderer.renderSticker(snapshot: snapshot, tone: stickerTone, content: content)
        }
        return try await renderer.render(snapshot: snapshot, style: style, photo: photo, content: content, format: format)
    }

    func reset() {
        generation = UUID()
        logSource = nil
        logRows = []
        selectedLogIDs = []
        title = ""
        snapshot = nil
        photo = nil
        sharedImage = nil
        isPreparing = false
        isExporting = false
        isSaving = false
        saveNotice = nil
        errorMessage = nil
        photoWarning = nil
    }
}
