import SwiftUI

/// First use reuses the ordinary search, amount selection and local save flow.
struct OnboardingView: View {
    @EnvironmentObject private var auth: AuthViewModel
    @StateObject private var flow = FirstLoggingFlowViewModel()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var showScanner = false
    let onLogComplete: (ReceiptPayload) -> Void

    var body: some View {
        NavigationStack {
            Group {
                switch flow.step {
                case .introduction:
                    introduction
                case .logging:
                    FoodSearchView(
                        focusOnAppear: true,
                        isFirstLog: true,
                        onScan: { showScanner = true },
                        onLogComplete: onLogComplete
                    )
                }
            }
            .navigationTitle(flow.step == .introduction ? "Spor Mat" : "")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if flow.step == .logging {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Gå til Hjem") { auth.finishOnboarding() }
                            .accessibilityIdentifier("first-log-skip")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink("Logg inn") { LoginView() }
                        .accessibilityIdentifier("first-log-login")
                }
            }
        }
        .tint(AppColors.action)
        .fullScreenCover(isPresented: $showScanner) {
            CameraView(onLogComplete: onLogComplete)
        }
    }

    private var introduction: some View {
        TabView(selection: Binding(
            get: { flow.introPage },
            set: { flow.selectPage($0) }
        )) {
            ForEach(FirstLoggingFlowViewModel.IntroPage.allCases, id: \.rawValue) { page in
                introductionPage(page)
                    .tag(page)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .background(AppColors.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            if verticalSizeClass != .compact {
                introductionActions(for: flow.introPage)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 12)
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
                    .background(AppColors.background)
            }
        }
    }

    private func introductionActions(for page: FirstLoggingFlowViewModel.IntroPage) -> some View {
        VStack(spacing: 8) {
            HStack(spacing: 4) {
                ForEach(FirstLoggingFlowViewModel.IntroPage.allCases, id: \.rawValue) { target in
                    Button { changePage(target) } label: {
                        Capsule()
                            .fill(page == target ? AppColors.action : AppColors.separator)
                            .frame(width: page == target ? 28 : 8, height: 8)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Introside \(target.rawValue + 1) av 2: \(target.title)")
                    .accessibilityAddTraits(page == target ? .isSelected : [])
                }
            }
            PrimaryButton(title: page == .logging ? "Neste" : "Logg din første matvare") {
                let animatesPage = page == .logging && !reduceMotion
                withAnimation(animatesPage ? .easeInOut(duration: 0.32) : nil) {
                    flow.advanceIntroduction()
                }
            }
            .accessibilityIdentifier(page == .logging ? "onboarding-next" : "onboarding-start-logging")
            if page == .logging {
                Button("Hopp over intro") { flow.startLogging() }
                    .font(AppTypography.bodyEmphasis)
                    .foregroundStyle(AppColors.actionText)
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("onboarding-skip-intro")
            }
        }
    }

    private func introductionPage(_ page: FirstLoggingFlowViewModel.IntroPage) -> some View {
        ScrollView {
            VStack(spacing: 28) {
                VStack(spacing: 12) {
                    Text(page.title)
                        .font(AppTypography.hero)
                        .foregroundStyle(AppColors.deepInk)
                        .accessibilityAddTraits(.isHeader)
                    Text(page.message)
                        .font(AppTypography.body)
                        .foregroundStyle(AppColors.textSecondary)
                }
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                if verticalSizeClass == .compact {
                    introductionActions(for: page)
                }
                OnboardingIllustration(page: page)
            }
            .padding(24)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
    }

    private func changePage(_ page: FirstLoggingFlowViewModel.IntroPage) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.32)) {
            flow.selectPage(page)
        }
    }
}
