import SwiftUI
import ServiceManagement

struct LoginSetting: View {
    @AppStorage("loginConfigured") private var configured = false
    @State private var status = SMAppService.mainApp.status
    @State private var errorText: String?
    var automatic = false

    func change(_ enabled: Bool) {
        configured = true
        errorText = nil
        do {
            if enabled { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
        } catch { errorText = error.localizedDescription }
        status = SMAppService.mainApp.status
    }

    var body: some View {
        VStack(alignment:.leading) {
            if !automatic {
                Toggle("Open DockNest at login", isOn: Binding(get:{status == .enabled},set:change))
                if status == .requiresApproval {
                    Button("Approve in Login Items…"){ SMAppService.openSystemSettingsLoginItems() }
                }
                if let errorText { Text(errorText).foregroundStyle(.orange) }
            } else if status == .requiresApproval {
                Button("Approve login…"){ SMAppService.openSystemSettingsLoginItems() }
            } else if errorText != nil { Text("Login failed. See Settings.") }
            Color.clear.frame(width:0,height:0)
        }
        .onAppear {
            if automatic && !configured && Bundle.main.bundleURL.pathExtension == "app"
                && !Bundle.main.bundlePath.hasPrefix("/Volumes/") && !Bundle.main.bundlePath.contains("/AppTranslocation/") {
                if status == .notRegistered { change(true) }
                else { configured = true }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for:NSApplication.didBecomeActiveNotification)) { _ in
            status = SMAppService.mainApp.status
        }
    }
}
