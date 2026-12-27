//
//  MatLoggApp.swift
//  MatLogg
//
//  Created by Nithusan Krishnasamymudali on 21/01/2026.
//

import SwiftUI

struct MatLoggContent: View {
    @StateObject private var appState: AppState
    @StateObject private var progressViewModel: ProgressViewModel
    @StateObject private var progressHubViewModel: ProgressHubViewModel
    @StateObject private var stepCountViewModel: StepCountViewModel
    @StateObject private var healthIntegrationViewModel: HealthIntegrationViewModel
    @StateObject private var healthWeightViewModel: HealthWeightViewModel
    @StateObject private var healthWorkoutViewModel: HealthWorkoutViewModel
    @StateObject private var scanHistoryViewModel: ScanHistoryViewModel
    @StateObject private var logViewModel: LogViewModel
    @StateObject private var mealReuseViewModel: MealReuseViewModel
    @StateObject private var waterViewModel: WaterViewModel
    @StateObject private var mealShareViewModel: MealShareViewModel
    @StateObject private var savedMealsViewModel: SavedMealsViewModel
    @StateObject private var loggingDraftViewModel: FoodLoggingDraftViewModel
    @StateObject private var quickLogViewModel: QuickLogViewModel
    @StateObject private var productViewModel: ProductViewModel
    @StateObject private var healthProfileViewModel: HealthProfileViewModel
    @StateObject private var profileFavoritesViewModel: ProfileFavoritesViewModel
    @StateObject private var personalDetailsViewModel: PersonalDetailsViewModel
    @StateObject private var onboardingViewModel: OnboardingViewModel
    @StateObject private var authViewModel: AuthViewModel
    @StateObject private var preferencesViewModel: PreferencesViewModel
    @StateObject private var profileExportViewModel: ProfileExportViewModel
    @StateObject private var networkMonitor: NetworkMonitor
    @Environment(\.scenePhase) private var scenePhase
    private let foodLogRepository: any FoodLogRepository
    private let foodSearchRepository: any FoodSearchRepository
    private let productDetailImageLookup: (any ProductDetailImageLookup)?
    private let databaseStartupFailed: Bool
    private let databaseStartupDetail: String?

    #if DEBUG
    private let portionQARepository: any ProductRepository
    #endif
    private let isDemo: Bool

    init(databaseService: DatabaseService = DatabaseService(), defaults: UserDefaults = .standard, isDemo: Bool = false, accountRepository: (any AccountAuthRepository)? = nil) {
        let timing = PerformanceSignposts.begin("Startup.Compose")
        defer { PerformanceSignposts.end(timing) }
        self.isDemo = isDemo
        _healthIntegrationViewModel = StateObject(wrappedValue: HealthIntegrationViewModel(
            repository: DefaultHealthIntegrationRepository(store: databaseService.healthExportStorage,
                client: AppleHealthKitClient(), enabled: { !isDemo && FeatureFlags.healthIntegrationEnabled })))
        _mealShareViewModel = StateObject(wrappedValue: MealShareViewModel(
            renderer: MealShareRenderingService(), preferences: LocalMealSharePreferences(defaults: defaults),
            photoSaver: MealSharePhotoLibraryService()))
        _loggingDraftViewModel = StateObject(wrappedValue: FoodLoggingDraftViewModel(repository: databaseService))
        foodLogRepository = databaseService
        #if DEBUG
        portionQARepository = databaseService
        #endif
        let nameSearchAPI: APIService
        #if DEBUG
        if let client = ProductSearchRetryQAFixture.makeClient() {
            nameSearchAPI = APIService(httpClient: client)
        } else {
            nameSearchAPI = APIService()
        }
        #else
        nameSearchAPI = APIService()
        #endif
        productDetailImageLookup = {
            guard !isDemo,
                  Bundle.main.object(forInfoDictionaryKey: "KASSALAPP_PRODUCT_IMAGES") as? String == "YES",
                  let configuration = try? SupabaseConfiguration.load(),
                  configuration.url.scheme == "https" else { return nil }
            return KassalappProductImageLookup(
                endpoint: configuration.url.appending(path: "functions/v1/product-name-search"),
                publishableKey: configuration.publishableKey
            )
        }()
        let nameSearchProvider: any ProductNameSearchService = {
            guard !isDemo,
                  Bundle.main.object(forInfoDictionaryKey: "KASSALAPP_NAME_SEARCH") as? String == "YES",
                  let configuration = try? SupabaseConfiguration.load() else { return nameSearchAPI }
            var supportedURL = configuration.url.scheme == "https"
            #if DEBUG
            supportedURL = supportedURL || (configuration.url.scheme == "http" &&
                configuration.url.host == "localhost")
            #endif
            guard supportedURL else { return nameSearchAPI }
            return KassalappNameSearch(
                openFoodFacts: nameSearchAPI,
                endpoint: configuration.url.appending(path: "functions/v1/product-name-search"),
                publishableKey: configuration.publishableKey
            )
        }()
        let searchRepository = DefaultFoodSearchRepository(
            products: databaseService, catalog: MatvaretabellenService(), remote: nameSearchProvider,
            recentFoods: databaseService, includesExternalCatalogs: !isDemo
        )
        foodSearchRepository = searchRepository
        let quickChoicesRepository: any FoodSearchRepository
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--quick-choices-read-failure-qa") {
            quickChoicesRepository = QuickChoicesReadFailureQAFixture(base: searchRepository)
        } else {
            quickChoicesRepository = searchRepository
        }
        #else
        quickChoicesRepository = searchRepository
        #endif
        _quickLogViewModel = StateObject(wrappedValue: QuickLogViewModel(repository: quickChoicesRepository))
        let localAuthStore = AuthService(defaults: defaults)
        let authRepository: any AccountAuthRepository
        let syncAPIClient: any SyncAPIClient
        let accountConfiguration: SupabaseConfiguration?
        #if DEBUG
        accountConfiguration = ProcessInfo.processInfo.arguments.contains("--missing-account-configuration-qa")
            ? nil : try? SupabaseConfiguration.load()
        #else
        accountConfiguration = try? SupabaseConfiguration.load()
        #endif
        if let accountRepository {
            authRepository = accountRepository
            syncAPIClient = UnavailableSyncAPIClient()
        } else if !isDemo, let configuration = accountConfiguration {
            let supabaseService = SupabaseService(configuration: configuration)
            authRepository = supabaseService
            syncAPIClient = supabaseService
        } else {
            authRepository = UnavailableAccountAuthRepository()
            syncAPIClient = UnavailableSyncAPIClient()
        }
        let syncEngine = SyncEngine(
            databaseService: databaseService,
            apiService: syncAPIClient,
            syncEnabled: { !isDemo && FeatureFlags.backendSyncEnabled },
            uploadPolicy: .localOnly
        )
        databaseStartupFailed = !databaseService.isAvailable
        if let error = databaseService.startupError,
           case LocalStoreError.unsupportedSchema(let version) = error {
            databaseStartupDetail = "Databasen har versjon \(version). Denne appen støtter versjon \(LocalStore.latestSchemaVersion). Bruk en appversjon som støtter databasen."
        } else {
            databaseStartupDetail = nil
        }
        _appState = StateObject(wrappedValue: AppState(
            databaseService: databaseService,
            syncEngine: syncEngine
        ))
        _waterViewModel = StateObject(wrappedValue: WaterViewModel(repository: databaseService))
        _progressViewModel = StateObject(wrappedValue: ProgressViewModel(repository: databaseService))
        _progressHubViewModel = StateObject(wrappedValue: ProgressHubViewModel(
            repository: UserDefaultsProgressHubRepository(defaults: defaults)))
        let stepRepository: any HealthReadRepository<StepCountSnapshot>
        let weightRepository: any HealthReadRepository<HealthWeightSnapshot>
        var workoutRepository: any HealthReadRepository<HealthWorkoutSnapshot> =
            isDemo ? DemoHealthReadRepository<HealthWorkoutSnapshot>(makeExample: DemoHealthSamples.workouts) : HealthWorkoutRepository()
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--health-workouts-qa") {
            workoutRepository = QAHealthWorkoutRepository()
        }
        if ProcessInfo.processInfo.arguments.contains("--steps-qa") {
            stepRepository = QAStepCountRepository(count: ProcessInfo.processInfo.arguments.contains("--steps-qa-no-data") ? nil : 6543)
        } else {
            stepRepository = isDemo ? DemoHealthReadRepository<StepCountSnapshot>(makeExample: DemoHealthSamples.steps) : HealthKitStepCountRepository()
        }
        if ProcessInfo.processInfo.arguments.contains("--health-weight-qa") {
            weightRepository = QAHealthWeightRepository()
        } else {
            weightRepository = isDemo ? DemoHealthReadRepository<HealthWeightSnapshot>(makeExample: DemoHealthSamples.weight) : HealthWeightRepository()
        }
        #else
        stepRepository = isDemo ? DemoHealthReadRepository<StepCountSnapshot>(makeExample: DemoHealthSamples.steps) : HealthKitStepCountRepository()
        weightRepository = isDemo ? DemoHealthReadRepository<HealthWeightSnapshot>(makeExample: DemoHealthSamples.weight) : HealthWeightRepository()
        #endif
        _stepCountViewModel = StateObject(wrappedValue: StepCountViewModel(
            repository: stepRepository, connections: UserDefaultsHealthConnectionRepository(defaults: defaults, kind: .steps)))
        _healthWeightViewModel = StateObject(wrappedValue: HealthWeightViewModel(
            repository: weightRepository, connections: UserDefaultsHealthConnectionRepository(defaults: defaults, kind: .weight)))
        _healthWorkoutViewModel = StateObject(wrappedValue: HealthWorkoutViewModel(
            repository: workoutRepository, connections: UserDefaultsHealthConnectionRepository(defaults: defaults, kind: .workouts)))
        _scanHistoryViewModel = StateObject(wrappedValue: ScanHistoryViewModel(repository: databaseService))
        _logViewModel = StateObject(wrappedValue: LogViewModel(repository: databaseService))
        _mealReuseViewModel = StateObject(wrappedValue: MealReuseViewModel(repository: databaseService))
        _savedMealsViewModel = StateObject(wrappedValue: SavedMealsViewModel(
            savedMealRepository: databaseService,
            foodLogRepository: databaseService,
            photoRepository: LocalMealPhotoRepository()
        ))
        let productAPI = APIService()
        let barcodeRepository: any BarcodeLookupRepository = isDemo
            ? DemoBarcodeLookupRepository()
            : DefaultBarcodeLookupRepository(products: databaseService, remote: productAPI)
        _productViewModel = StateObject(wrappedValue: ProductViewModel(
            repository: databaseService, catalogService: MatvaretabellenService(),
            barcodeService: productAPI, nameSearchService: productAPI,
            barcodeRepository: barcodeRepository
        ))
        let favoritesRepository: any FavoriteListRepository
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--favorite-read-failure-qa") {
            favoritesRepository = FavoriteReadFailureQAFixture(base: databaseService)
        } else {
            favoritesRepository = databaseService
        }
        #else
        favoritesRepository = databaseService
        #endif
        _profileFavoritesViewModel = StateObject(wrappedValue: ProfileFavoritesViewModel(repository: favoritesRepository))
        let healthProfile = HealthProfileViewModel(repository: databaseService, personalDetailsStore: UserDefaultsPersonalDetailsStore(defaults: defaults))
        _healthProfileViewModel = StateObject(wrappedValue: healthProfile)
        _personalDetailsViewModel = StateObject(wrappedValue: PersonalDetailsViewModel(
            store: UserDefaultsPersonalDetailsStore(defaults: defaults), onSaved: healthProfile.acceptSavedPersonalDetails
        ))
        _onboardingViewModel = StateObject(wrappedValue: OnboardingViewModel(
            goalRepository: databaseService, personalDetailsStore: UserDefaultsPersonalDetailsStore(defaults: defaults)
        ))
        _authViewModel = StateObject(wrappedValue: AuthViewModel(
            authRepository: authRepository,
            localStore: localAuthStore,
            localProfileManager: databaseService
        ))
        _preferencesViewModel = StateObject(wrappedValue: PreferencesViewModel(defaults: defaults))
        _profileExportViewModel = StateObject(wrappedValue: ProfileExportViewModel(exporter: UserDataExportService(
            logRepository: databaseService,
            savedMealRepository: databaseService,
            waterRepository: databaseService,
            healthRepository: databaseService,
            productRepository: databaseService,
            personalDetailsStore: UserDefaultsPersonalDetailsStore(defaults: defaults),
            profileDataRepository: databaseService
        )))
        _networkMonitor = StateObject(wrappedValue: NetworkMonitor())
    }
    
    var body: some View {
        let timing = PerformanceSignposts.begin("UI.RootBody")
        defer { PerformanceSignposts.end(timing) }
        return rootContent
            .preferredColorScheme(preferencesViewModel.appearance.colorScheme)
    }

    @ViewBuilder
    private var rootContent: some View {
        if databaseStartupFailed {
            ContentUnavailableView {
                Label("Kan ikke åpne Spor Mat", systemImage: "externaldrive.badge.xmark")
            } description: {
                if let databaseStartupDetail {
                    Text("Den lokale databasen kunne ikke åpnes. Dataene er ikke slettet. \(databaseStartupDetail)")
                } else {
                    Text("Den lokale databasen kunne ikke åpnes. Dataene er ikke slettet. Avslutt appen og prøv igjen.")
                }
            }
        } else if !isDemo && !skipAuthForDev && !authViewModel.isAccountServiceConfigured {
            ContentUnavailableView {
                Label("Denne appversjonen kan ikke starte", systemImage: "exclamationmark.triangle")
            } description: {
                Text("Denne versjonen mangler nødvendig kontooppsett. Ikke slett appen. Installer en korrigert versjon for å fortsette med dataene dine.")
            }
            .accessibilityIdentifier("account-configuration-unavailable")
        } else {
            operationalContent
        }
    }

    private var operationalContent: some View {
        configuredContent
            .onChange(of: waterViewModel.mutationRevision) { _, _ in
                Task { await appState.refreshSyncStatus() }
            }
            .onDisappear { appState.updateAuthenticatedUser(nil) }
            .onChange(of: authViewModel.currentUser?.id) { _, userId in
                logViewModel.resetSelectedSummary()
                progressViewModel.reset()
                progressHubViewModel.reset()
                healthProfileViewModel.resetUserState()
                scanHistoryViewModel.reset()
                quickLogViewModel.reset()
                profileExportViewModel.reset()
                mealShareViewModel.reset()
                personalDetailsViewModel.begin(details: .empty, userId: nil)
                appState.updateAuthenticatedUser(authViewModel.authenticatedUser?.id)
                mealReuseViewModel.reset()
                savedMealsViewModel.reset()
            }
            .onChange(of: authViewModel.currentUser?.id, initial: true) { _, owner in
                healthIntegrationViewModel.selectOwner(owner)
                Task { await healthIntegrationViewModel.refresh() }
                stepCountViewModel.activate(owner: owner)
                healthWeightViewModel.activate(owner: owner)
                healthWorkoutViewModel.activate(owner: owner)
            }
            .onChange(of: appState.selectedTab) { _, tab in
                if tab != .progress { suspendHealthReads() }
            }
            .alert(item: $appState.activeError) { error in
                Alert(
                    title: Text(error.title),
                    message: Text(error.message),
                    dismissButton: .default(Text("OK")) { appState.activeError = nil }
                )
            }
            .onChange(of: authViewModel.currentUser?.id) { _, _ in
                PerformanceSignposts.event("Startup.UserChanged")
            }
            .onChange(of: authViewModel.isRestoringSession) { _, _ in
                PerformanceSignposts.event("Startup.SessionStateChanged")
            }
            .onAppear {
                PerformanceSignposts.event("Startup.ContentAppeared")
                if isDemo {
                    authViewModel.continueLocally()
                } else if skipAuthForDev {
                    authViewModel.enableDebugSession()
                }
                appState.updateAuthenticatedUser(authViewModel.authenticatedUser?.id)
                appState.updateNetworkAvailability(isConnected: networkMonitor.isConnected)
                Task { await appState.triggerSync(reason: .appLaunch) }
            }
            .task {
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("--search-metadata-qa") {
                    do {
                        for product in SearchMetadataQAFixture.products {
                            try await portionQARepository.cacheCatalogProduct(product)
                        }
                    } catch { appState.errorMessage = "Kunne ikke lagre testproduktene lokalt." }
                }
                if ProcessInfo.processInfo.arguments.contains("--prepared-nutrition-qa") {
                    do { try await portionQARepository.cacheCatalogProduct(PortionQAFixture.preparedProduct) }
                    catch { appState.errorMessage = "Kunne ikke lagre testproduktet lokalt." }
                }
                if ProcessInfo.processInfo.arguments.contains("--portion-qa") {
                    do { try await portionQARepository.cacheCatalogProduct(PortionQAFixture.product) }
                    catch { appState.errorMessage = "Kunne ikke lagre testproduktet lokalt." }
                }
                #endif
                guard !isDemo && !skipAuthForDev else { return }
                let timing = PerformanceSignposts.begin("Startup.RestoreSession")
                defer { PerformanceSignposts.end(timing) }
                await authViewModel.restoreSession()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .background { suspendHealthReads() }
                if phase == .active {
                    Task { await appState.triggerSync(reason: .foreground); await healthIntegrationViewModel.refresh() }
                }
            }
            .onChange(of: networkMonitor.restorationCount) { oldValue, newValue in
                guard newValue > oldValue else { return }
                Task { await appState.triggerSync(reason: .networkRestored) }
            }
            .onChange(of: networkMonitor.isConnected) { _, isConnected in
                appState.updateNetworkAvailability(isConnected: isConnected)
            }
            .onReceive(NotificationCenter.default.publisher(for: .healthDomainDidChange)) { _ in
                Task { await healthIntegrationViewModel.refresh() }
            }
            .onReceive(NotificationCenter.default.publisher(for: .authSessionExpired)) { _ in
                authViewModel.handleSessionExpired()
            }
            .onOpenURL { url in
                Task { await authViewModel.handleAuthCallback(url) }
            }
            .task(id: authViewModel.currentUser?.id) { await loadHealthProfile() }
            .task(id: authViewModel.currentUser?.id) { await loggingDraftViewModel.load(owner: authViewModel.currentUser?.id) }
    }

    private func suspendHealthReads() {
        stepCountViewModel.suspend()
        healthWeightViewModel.suspend()
        healthWorkoutViewModel.suspend()
    }

    private func loadHealthProfile() async {
        let timing = PerformanceSignposts.begin("Startup.LoadHealthProfile")
        defer { PerformanceSignposts.end(timing) }
        if let userId = authViewModel.currentUser?.id {
            await healthProfileViewModel.loadGoal(userId: userId)
            #if DEBUG
            if authViewModel.currentUser?.authProvider == "debug" {
                healthProfileViewModel.useDevelopmentGoalIfMissing(userId: userId)
            }
            #endif
        } else {
            healthProfileViewModel.resetUserState()
        }
    }

    private let productImageRepository = CachedProductImageRepository()

    private var configuredContent: some View {
        Group {
            if isDemo || skipAuthForDev {
                HomeView()
            } else if authViewModel.isRestoringSession {
                AppStartupLoadingView()
            } else if authViewModel.pendingLocalDataSummary != nil {
                NavigationStack { LoginView() }
            } else if authViewModel.currentUser != nil {
                HomeView()
            } else {
                WelcomeView()
            }
        }
        .environmentObject(appState)
        .environmentObject(progressViewModel)
        .environmentObject(progressHubViewModel)
        .environmentObject(stepCountViewModel)
        .environmentObject(healthIntegrationViewModel)
        .environmentObject(healthWeightViewModel)
        .environmentObject(healthWorkoutViewModel)
        .environmentObject(scanHistoryViewModel)
        .environmentObject(logViewModel)
        .environmentObject(mealReuseViewModel)
        .environmentObject(savedMealsViewModel)
        .environmentObject(mealShareViewModel)
        .environmentObject(waterViewModel)
        .environmentObject(productViewModel)
        .environmentObject(quickLogViewModel)
        .environmentObject(loggingDraftViewModel)
        .environment(\.productImageRepository, productImageRepository)
        .environment(\.productDetailImageLookup, productDetailImageLookup)
        .environment(\.foodSearchRepository, foodSearchRepository)
        .environment(\.foodLogRepository, foodLogRepository)
        .environmentObject(healthProfileViewModel)
        .environmentObject(personalDetailsViewModel)
        .environmentObject(profileFavoritesViewModel)
        .environmentObject(onboardingViewModel)
        .environmentObject(authViewModel)
        .environmentObject(preferencesViewModel)
        .environmentObject(profileExportViewModel)
    }

    private var skipAuthForDev: Bool {
        #if DEBUG
        // Keep the real authentication flow as the Debug default. Feature and
        // UI tests can opt into a deterministic local developer session.
        return ProcessInfo.processInfo.arguments.contains("--skip-auth")
        #else
        return false
        #endif
    }
}
