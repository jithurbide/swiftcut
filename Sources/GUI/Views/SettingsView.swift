import SwiftUI
import Shared

struct SettingsView: View {
    @ObservedObject var viewModel: HotkeyViewModel
    @State private var configPath: String = ""
    
    var body: some View {
        Form {
            Section(header: Text("Configuration")) {
                HStack {
                    Text("Config file:")
                    Text(configPath)
                        .foregroundColor(.secondary)
                        .textSelection(.enabled)
                    Spacer()
                }
            }
            
            Section(header: Text("Daemon Status")) {
                HStack {
                    Circle()
                        .fill(viewModel.daemonRunning ? Color.green : Color.red)
                        .frame(width: 10, height: 10)
                    Text(viewModel.daemonRunning ? "Running" : "Stopped")
                    Spacer()
                    Button("Refresh") {
                        viewModel.checkDaemonStatus()
                    }
                }
            }
            
            Section(header: Text("Actions")) {
                Button("Reload Daemon Configuration") {
                    viewModel.reloadDaemon()
                }
                .disabled(!viewModel.daemonRunning)
            }
        }
        .padding()
        .frame(width: 500, height: 300)
        .onAppear {
            configPath = ConfigLoader.shared.configURL.path
        }
    }
}

