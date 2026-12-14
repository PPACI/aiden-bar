import SwiftUI

struct LoginView: View {
    @ObservedObject var app: AppState

    var body: some View {
        VStack(spacing: 14) {
            // Iconic Fellow rainbow circular badge
            ZStack {
                Circle()
                    .stroke(FellowTheme.rainbowAngular, lineWidth: 6)
                    .frame(width: 58, height: 58)
                    .blur(radius: 5)
                    .opacity(0.45)

                Circle()
                    .stroke(FellowTheme.rainbowAngular, lineWidth: 5)
                    .frame(width: 56, height: 56)

                Circle()
                    .fill(FellowTheme.obsidian)
                    .frame(width: 44, height: 44)

                Image(systemName: "cup.and.saucer.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .padding(.top, 6)

            VStack(spacing: 3) {
                Text("AidenBar")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(FellowTheme.ink)
                Text("Connexion directe au compte Fellow")
                    .font(.system(size: 11.5, weight: .medium, design: .rounded))
                    .foregroundStyle(FellowTheme.inkSecondary)
            }

            VStack(spacing: 9) {
                TextField("Email Fellow", text: $app.loginEmail)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13, design: .rounded))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .liquidGlassPill(selectedRainbow: false)

                SecureField("Mot de passe", text: $app.loginPassword)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13, design: .rounded))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .liquidGlassPill(selectedRainbow: false)
                    .onSubmit {
                        Task { await app.signIn() }
                    }
            }

            if let err = app.authError {
                Text(err)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(FellowTheme.heaterCoral)
                    .multilineTextAlignment(.center)
            }

            RainbowGlassCTA(
                title: app.isLoggingIn ? "Connexion..." : "Se connecter",
                isLoading: app.isLoggingIn,
                isDisabled: app.loginEmail.isEmpty || app.loginPassword.isEmpty
            ) {
                Task { await app.signIn() }
            }

            Text("100 % local · mot de passe jamais enregistré · tokens chiffrés dans le Trousseau macOS.")
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(FellowTheme.inkMuted)
                .multilineTextAlignment(.center)
        }
        .padding(16)
        .liquidGlassCard(cornerRadius: 22, tintWhite: 0.65)
    }
}
