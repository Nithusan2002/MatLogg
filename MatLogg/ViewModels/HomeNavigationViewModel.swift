import Combine

/// The tab container observes navigation and overlays, not logging or sync work.
@MainActor
final class HomeNavigationViewModel: ObservableObject {
    @Published private(set) var selectedTab: AppTab = .home
    @Published private(set) var isOnboarding = false
    @Published private(set) var savedMealReceipt: SavedMealReceipt?

    private let appState: AppState
    private let auth: AuthViewModel

    init(appState: AppState, auth: AuthViewModel, savedMeals: SavedMealsViewModel) {
        self.appState = appState
        self.auth = auth
        appState.$selectedTab.removeDuplicates().assign(to: &$selectedTab)
        auth.$isOnboarding.removeDuplicates().assign(to: &$isOnboarding)
        savedMeals.$receipt.removeDuplicates().assign(to: &$savedMealReceipt)
    }

    func completeOnboarding(opening tab: AppTab) {
        guard auth.isOnboarding, !auth.isLoading else { return }
        appState.selectedTab = tab
        auth.finishOnboarding()
    }
}
