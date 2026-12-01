import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var auth: AuthViewModel
    @Environment(\.colorScheme) private var colorScheme
    let onContinue: (AppTab) -> Void

    var body: some View {
        NavigationStack {
            introduction
                .toolbar(.hidden, for: .navigationBar)
        }
        .tint(AppColors.action)
    }

    private var introduction: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 0) {
                    VStack(spacing: 8) {
                        Image("MatLoggStartupLogo")
                            .renderingMode(colorScheme == .dark ? .template : .original)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 100, height: 100)
                            .foregroundStyle(AppColors.ink)
                            .background {
                                Circle()
                                    .fill(RadialGradient(
                                        colors: [AppColors.brand.opacity(0.25), AppColors.brand.opacity(0.08), .clear],
                                        center: .center, startRadius: 12, endRadius: 74
                                    ))
                                    .frame(width: 148, height: 148)
                            }
                            .accessibilityHidden(true)
                        Text("Spor Mat")
                            .font(AppTypography.hero)
                            .foregroundStyle(AppColors.deepInk)
                            .accessibilityAddTraits(.isHeader)
                        Text("Logg det du spiser, og få oversikt over dagen.")
                            .font(AppTypography.body)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    .padding(.top, min(128, max(0, geometry.size.height - 500) / 2))
                    .padding(.bottom, 36)
                    VStack(spacing: 4) {
                        PrimaryButton(title: "Logg første matvare") { onContinue(.search) }
                            .accessibilityIdentifier("onboarding-start-logging")
                        Button { onContinue(.home) } label: {
                            Text("Gå til Hjem")
                                .font(AppTypography.bodyEmphasis)
                                .foregroundStyle(AppColors.ink)
                                .padding(.horizontal, 16)
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("onboarding-go-home")
                    }
                    .disabled(auth.isLoading)
                    Spacer(minLength: 24)
                    VStack(spacing: 10) {
                        if FeatureFlags.emailAuthenticationEnabled {
                            NavigationLink {
                                LoginView().toolbar(.visible, for: .navigationBar)
                            } label: {
                                Text("Logg inn")
                                    .font(AppTypography.bodyEmphasis)
                                    .foregroundStyle(AppColors.actionText)
                                    .frame(minWidth: 44, minHeight: 44)
                                    .contentShape(Rectangle())
                            }
                        } else {
                            AppleSignInSection()
                                .frame(maxWidth: 280)
                        }
                        Text("Konto er valgfri. Matloggen lagres på denne iPhonen uten skybackup.")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                            .accessibilityIdentifier("onboarding-local-storage-note")
                    }
                }
                .multilineTextAlignment(.center)
                .padding(24)
                .frame(maxWidth: 440)
                .frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }
            .accessibilityIdentifier("onboarding-introduction")
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(AppColors.background.ignoresSafeArea())
    }
}
