import AidenCore
import Combine
import SwiftUI

@main
struct AidenBarApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        MenuBarExtra("Aiden", systemImage: "cup.and.saucer.fill") {
            VStack(alignment: .leading, spacing: 12) {
                Text("AidenBar")
                    .font(.headline)
                Text(model.statusLine)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Divider()
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
            }
            .padding()
            .frame(width: 280)
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
final class AppModel: ObservableObject {
    let client = FellowAPIClient()
    @Published var statusLine = "UI design selection pending"
}
