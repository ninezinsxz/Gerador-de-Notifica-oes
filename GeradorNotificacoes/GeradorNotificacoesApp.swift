import SwiftUI
import UserNotifications

@main
struct GeradorNotificacoesApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
                .onAppear {
                    model.start()
                }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                Task { await model.handleBecameActive() }
            }
        }
    }
}
