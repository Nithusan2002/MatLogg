import Foundation
import Combine

@MainActor
final class FoodSearchViewModel: ObservableObject {
    enum ReuseList: String, CaseIterable {
        case recent = "Nylig brukt"
        case favorites = "Favoritter"
        case saved = "Måltider"
    }
    @Published var reuseList = ReuseList.recent

    enum Phase { case local, searching, complete, offline, failure }

    @Published private(set) var query = ""
    @Published private(set) var resultSections = FoodSearchResultSections.empty
    var results: [Product] { resultSections.all }
    @Published private var isUpdatingResults = false
    @Published private(set) var recent: [Product] = []
    @Published private(set) var favorites: [Product] = []
    @Published private(set) var suggestions: [Product] = []
    @Published private(set) var isLoading = true
    @Published private(set) var isLoadingCatalog = false {
        didSet {
            catalogFeedback.update(isActive: isLoadingCatalog) { [weak self] in self?.showsCatalogFeedback = $0 }
        }
    }
    @Published private(set) var showsCatalogFeedback = false
    @Published private(set) var showsSearchFeedback = false
    @Published private(set) var showsSlowSearchFeedback = false
    private let slowSearchFeedback = DelayedActivity()
    private let catalogFeedback = DelayedActivity()
    private let searchFeedback = DelayedActivity()
    @Published private(set) var phase: Phase = .local {
        didSet {
            slowSearchFeedback.update(isActive: phase == .searching, delay: .seconds(2)) { [weak self] in self?.showsSlowSearchFeedback = $0 }
            searchFeedback.update(isActive: phase == .searching) { [weak self] in self?.showsSearchFeedback = $0 }
        }
    }
    @Published private(set) var loadError: String?
    @Published private(set) var searchError: String?
    @Published private(set) var selectionError: String?
    @Published private(set) var isPreparing = false
    @Published private(set) var preparingProductID: UUID?
    @Published var selectedProduct: Product?

    @Published private(set) var globalResults: [Product] = []
    @Published private(set) var isSearchingGlobally = false
    @Published private(set) var hasSearchedGlobally = false
    @Published private(set) var globalSearchError: String?
    private var globalTask: Task<Void, Never>?
    private var globalID = UUID()

    var canSearchGlobally: Bool {
        hasQuery && !isLoading && phase != .local && phase != .searching && !hasSearchedGlobally
    }

    private let repository: any FoodSearchRepository
    private var loggedProductTimes: [UUID: Date] = [:]
    private var library: [Product] = []
    private var remoteProducts: [Product] = []
    private var pendingManualProduct: Product?
    private var owner: UUID?
    private var loadID = UUID()
    private var searchID = UUID()
    private var selectionID = UUID()
    private var preparationIndicatorTask: Task<Void, Never>?
    private var searchTask: Task<Void, Never>?
    private var resultsTask: Task<Void, Never>?
    private var resultsID = UUID()
    private let searchIndex = FoodSearchIndex()

    var hasQuery: Bool { !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var showsEmptyResults: Bool {
        hasQuery && results.isEmpty && !isLoading && !isLoadingCatalog && !isUpdatingResults
            && loadError == nil && searchError == nil && phase != .searching
    }

    init(repository: any FoodSearchRepository) { self.repository = repository }

    func load(owner: UUID?) async {
        let timing = PerformanceSignposts.begin("Search.Load")
        defer { PerformanceSignposts.end(timing) }
        let localTiming = PerformanceSignposts.begin("Search.FirstLocal")
        var localEnded = false
        defer { if !localEnded { PerformanceSignposts.end(localTiming) } }
        let request = UUID()
        if self.owner != owner {
            reset(owner: owner)
        }
        loadID = request
        loadError = nil
        isLoadingCatalog = true
        do {
            let loaded = try await repository.loadLibrary(owner: owner) { local in
                guard self.loadID == request, self.owner == owner, !Task.isCancelled else { return }
                self.apply(local)
                self.isLoading = false
                if !localEnded {
                    PerformanceSignposts.end(localTiming)
                    localEnded = true
                }
            }
            guard loadID == request, self.owner == owner, !Task.isCancelled else { return }
            apply(loaded)
            await resultsTask?.value
            guard loadID == request, self.owner == owner, !Task.isCancelled else { return }
        } catch {
            guard loadID == request, self.owner == owner, !Task.isCancelled else { return }
            loadError = "Kunne ikke hente lagrede matvarer. Prøv igjen."
        }
        isLoading = false
        isLoadingCatalog = false
    }

    private func apply(_ loaded: FoodSearchLibrary) {
        loggedProductTimes = loaded.loggedProductTimes
        library = loaded.products
        recent = loaded.recent
        favorites = loaded.favorites
        suggestions = loaded.suggestions
        updateResults()
    }

    func reset(owner: UUID?) {
        reuseList = .recent
        loadID = UUID()
        resultsID = UUID()
        resultsTask?.cancel()
        isUpdatingResults = false
        cancelSearch()
        self.owner = owner
        selectionID = UUID()
        query = ""
        library = []; remoteProducts = []; resultSections = .empty; loggedProductTimes = [:]
        recent = []; favorites = []; suggestions = []
        selectedProduct = nil
        pendingManualProduct = nil
        selectionError = nil
        preparationIndicatorTask?.cancel()
        preparationIndicatorTask = nil
        preparingProductID = nil
        isPreparing = false
        loadError = nil
        isLoading = true
        isLoadingCatalog = false
    }

    func setQuery(_ value: String) {
        let limited = String(value.prefix(80))
        guard query != limited else { return }
        cancelSearch()
        query = limited
        resultSections = .empty
        remoteProducts = []
        selectionError = nil
        updateResults()
    }

    func search() {
        guard hasQuery, !isLoading, phase != .searching else { return }
        cancelSearch()
        let request = UUID()
        searchID = request
        let submittedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let submittedOwner = owner
        phase = .searching
        searchTask = Task { [weak self] in
            let timing = PerformanceSignposts.begin("Search.RemoteToState")
            defer { PerformanceSignposts.end(timing) }
            guard let self else { return }
            do {
                let products = try await repository.searchRemote(query: submittedQuery, owner: submittedOwner)
                guard searchID == request, owner == submittedOwner, !Task.isCancelled else { return }
                remoteProducts = products
                updateResults()
                await resultsTask?.value
                guard searchID == request, owner == submittedOwner, !Task.isCancelled else { return }
                phase = .complete
            } catch {
                guard searchID == request, owner == submittedOwner, !Task.isCancelled else { return }
                // Local matches stay available even when the external service fails.
                await resultsTask?.value
                guard searchID == request, owner == submittedOwner, !Task.isCancelled else { return }
                phase = results.isEmpty ? .failure : .offline
                searchError = Self.message(for: error)
            }
        }
    }

    func cancelSearch() {
        cancelGlobalSearch()
        searchID = UUID()
        searchTask?.cancel()
        searchTask = nil
        phase = .local
        searchError = nil
    }

    func suspend() {
        cancelGlobalSearch()
        searchID = UUID()
        searchTask?.cancel()
        searchTask = nil
        if phase == .searching {
            phase = .local
            remoteProducts = []
            updateResults()
        }
        selectionID = UUID()
        preparationIndicatorTask?.cancel()
        preparationIndicatorTask = nil
        preparingProductID = nil
        isPreparing = false
    }

    private func cancelGlobalSearch() {
        globalID = UUID()
        globalTask?.cancel()
        globalTask = nil
        globalResults = []
        isSearchingGlobally = false
        hasSearchedGlobally = false
        globalSearchError = nil
    }

    func searchGlobally() {
        guard canSearchGlobally, !isSearchingGlobally else { return }
        let request = UUID()
        globalID = request
        let submittedQuery = query
        let submittedOwner = owner
        isSearchingGlobally = true
        globalSearchError = nil
        globalTask = Task { [weak self] in
            guard let self else { return }
            do {
                let products = try await repository.searchRemote(query: submittedQuery, owner: submittedOwner, scope: .global)
                guard globalID == request, owner == submittedOwner, !Task.isCancelled else { return }
                let ranked = try await searchIndex.results(library: [], remote: products, query: submittedQuery,
                    favoriteIDs: Set(favorites.map(\.id)), loggedProductTimes: loggedProductTimes)
                guard globalID == request, owner == submittedOwner, !Task.isCancelled else { return }
                globalResults = FoodSearchMatcher.unique(results + ranked).filter { product in
                    !self.results.contains { $0.id == product.id }
                }
                hasSearchedGlobally = true
            } catch {
                guard globalID == request, owner == submittedOwner, !Task.isCancelled else { return }
                globalSearchError = Self.message(for: error)
            }
            isSearchingGlobally = false
        }
    }

    func saveManual(_ product: Product) async throws {
        guard let owner else { throw DatabaseServiceError.unavailable }
        try await repository.saveManual(product, owner: owner)
        guard self.owner == owner, !Task.isCancelled else { throw CancellationError() }
    }

    func manualProductSaved(_ product: Product) { pendingManualProduct = product }

    func finishManualCreation() {
        selectedProduct = pendingManualProduct
        pendingManualProduct = nil
    }

    func open(_ product: Product) async {
        guard !isPreparing, selectedProduct == nil else { return }
        guard let owner else {
            selectionError = "Åpne en lokal profil for å loggføre mat."
            return
        }
        let request = UUID()
        selectionID = request
        isPreparing = true
        selectionError = nil
        preparationIndicatorTask = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(180)) }
            catch { return }
            guard let self, self.selectionID == request, !Task.isCancelled else { return }
            self.preparingProductID = product.id
        }
        defer {
            if selectionID == request {
                preparationIndicatorTask?.cancel()
                preparationIndicatorTask = nil
                preparingProductID = nil
                isPreparing = false
            }
        }
        do {
            try await repository.prepare(product, owner: owner)
            guard selectionID == request, self.owner == owner, !Task.isCancelled else { return }
            selectedProduct = product
        } catch {
            guard selectionID == request, self.owner == owner, !Task.isCancelled else { return }
            selectionError = "Kunne ikke åpne matvaren. Prøv igjen."
        }
    }

    private func updateResults() {
        resultsTask?.cancel()
        let request = UUID()
        resultsID = request
        isUpdatingResults = hasQuery
        guard isUpdatingResults else { return }
        let query = query
        let library = library
        let remote = remoteProducts
        let times = loggedProductTimes
        let favoriteIDs = Set(favorites.map(\.id))
        let index = searchIndex
        resultsTask = Task { [weak self] in
            let timing = PerformanceSignposts.begin("Search.ResultsToState")
            defer { PerformanceSignposts.end(timing) }
            guard let computed = try? await index.sections(library: library, remote: remote, query: query, loggedProductTimes: times, favoriteIDs: favoriteIDs), let self, resultsID == request, !Task.isCancelled else { return }
            resultSections = computed
            globalResults = FoodSearchMatcher.unique(computed.all + globalResults).filter { product in
                !computed.all.contains { $0.id == product.id }
            }
            isUpdatingResults = false
        }
    }

    private static func message(for error: Error) -> String {
        if let apiError = error as? APIService.APIError {
            switch apiError {
            case .rateLimited:
                return apiError.localizedDescription
            case .serverError(let status) where (500...599).contains(status):
                return "Kunne ikke hente nye treff akkurat nå. Du kan fortsatt bruke lagrede matvarer."
            default:
                break
            }
        }
        return "Kunne ikke hente nye produkter fra Open Food Facts. Lagrede matvarer kan fortsatt brukes."
    }
}
