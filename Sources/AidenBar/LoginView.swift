import SwiftUI

struct LoginView: View {
    @ObservedObject var app: AppState

    var body: some View {
        VStack(spacing: 16) {
            // Iconic Fellow rainbow circular badge
            ZStack {
                Circle()
                    .stroke(FellowTheme.rainbowAngular, lineWidth: 6)
                    .frame(width: 60, height: 60)
                    .blur(radius: 6)
                    .opacity(0.45)

                Circle()
                    .stroke(FellowTheme.rainbowAngular, lineWidth: 5)
                    .frame(width: 58, height: 58)

                Circle()
                    .fill(FellowTheme.obsidian)
                    .frame(width: 45, height: 45)

                Image(systemName: "cup.and.saucer.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .padding(.top, 4)

            Text("AidenBar")
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .foregroundStyle(FellowTheme.ink)

            VStack(spacing: 10) {
                TextField("Email Fellow", text: $app.loginEmail)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13, design: .rounded))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .liquidGlassPill(selectedRainbow: false)

                SecureField("Mot de passe", text: $app.loginPassword)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13, design: .rounded))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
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
                    .fixedSize(horizontal: false, vertical: true)
                    .help(err)
            }

            RainbowGlassCTA(
                title: app.isLoggingIn ? "" : "Se connecter",
                isLoading: app.isLoggingIn,
                isDisabled: app.loginEmail.isEmpty || app.loginPassword.isEmpty
            ) {
                Task { await app.signIn() }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 22)
    }
}
