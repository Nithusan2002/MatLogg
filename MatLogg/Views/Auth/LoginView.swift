import SwiftUI

struct LoginView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var authViewModel: AuthViewModel
    @State private var email = ""
    @State private var password = ""
    @State private var showPassword = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Logg inn")
                        .font(AppTypography.hero)
                        .foregroundColor(AppColors.deepInk)
                        .accessibilityAddTraits(.isHeader)
                    Text("Du kan bruke Spor Mat uten konto. Matloggen lagres på denne iPhonen uten skybackup.")
                        .font(AppTypography.body)
                        .foregroundColor(AppColors.textSecondary)
                }

                AppleSignInSection()

                Text("Apple lar deg velge hva du deler. Navn er valgfritt, og du kan skjule e-postadressen din.")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)

                if FeatureFlags.emailAuthenticationEnabled {
                    HStack {
                        Rectangle().fill(AppColors.separator).frame(height: 1)
                        Text("eller").font(AppTypography.caption).foregroundColor(AppColors.textSecondary)
                        Rectangle().fill(AppColors.separator).frame(height: 1)
                    }

                    CardContainer {
                        VStack(alignment: .leading, spacing: 14) {
                            authLabel("E-post")
                            TextField("navn@eksempel.no", text: $email)
                                .textContentType(.emailAddress)
                                .keyboardType(.emailAddress)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .authFieldStyle()
                            authLabel("Passord")
                            HStack(spacing: 4) {
                                Group {
                                    if showPassword { TextField("Passord", text: $password) }
                                    else { SecureField("Passord", text: $password) }
                                }
                                .textContentType(.password)
                                Button { showPassword.toggle() } label: {
                                    Image(systemName: showPassword ? "eye.slash" : "eye").frame(width: 44, height: 44)
                                }
                                .foregroundColor(AppColors.textSecondary)
                                .accessibilityLabel(showPassword ? "Skjul passord" : "Vis passord")
                            }
                            .authFieldStyle()
                        }
                    }

                    PrimaryButton(title: authViewModel.isLoading ? "Logger inn …" : "Logg inn med e-post") {
                        Task { await authViewModel.login(email: email, password: password) }
                    }
                    .disabled(authViewModel.isLoading || email.isEmpty || password.isEmpty)

                    NavigationLink(destination: SignUpView()) {
                        Text("Ny i Spor Mat? Opprett konto med e-post")
                            .font(AppTypography.bodyEmphasis)
                            .foregroundColor(AppColors.actionText)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                }
            }
            .padding(20)
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationTitle("Konto")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: authViewModel.authenticatedUser?.id) { _, userId in
            if userId != nil { dismiss() }
        }
    }

    private func authLabel(_ title: String) -> some View {
        Text(title).font(AppTypography.bodyEmphasis).foregroundColor(AppColors.ink)
    }
}

extension View {
    fileprivate func authFieldStyle() -> some View {
        matLoggInputStyle()
    }
}

#Preview {
    NavigationStack { LoginView().environmentObject(AuthViewModel()) }
}
