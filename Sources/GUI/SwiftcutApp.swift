import SwiftUI
import AppKit
import Shared

@main
struct SwiftcutApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    init() {
        // Prevent default window from appearing
    }
    
    var body: some Scene {
        Settings {
            EmptyView()
        }
        .commands {
            // Remove default menu items we don't need
        }
    }
}

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem?
    var popover: NSPopover?
    var hotkeyListWindow: NSWindow?
    var addHotkeyWindow: NSWindow?
    var logsWindow: NSWindow?
    var viewModel = HotkeyViewModel()
    // Keep strong reference to hosting views to prevent premature deallocation
    private var addHotkeyHostingView: NSHostingView<AddHotkeyView>?
    // Keep strong reference to window delegates
    var windowDelegates: [NSWindow: WindowDelegate] = [:]
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        AppLogger.shared.info("Application did finish launching")
        
        // Hide dock icon
        NSApp.setActivationPolicy(.accessory)
        AppLogger.shared.debug("Set activation policy to accessory")
        
        // Create status bar item
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: "Swiftcut")
            button.action = #selector(togglePopover)
            button.target = self
            AppLogger.shared.debug("Status bar item created")
        } else {
            AppLogger.shared.error("Failed to create status bar item")
        }
        
        // Create popover for menu
        let popover = NSPopover()
        popover.contentSize = NSSize(width: 250, height: 150)
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: MenuView(viewModel: viewModel, appDelegate: self))
        self.popover = popover
        AppLogger.shared.info("Application initialization complete")
    }
    
    @objc func togglePopover() {
        if let button = statusItem?.button {
            if let popover = popover {
                if popover.isShown {
                    popover.performClose(nil)
                } else {
                    popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
                }
            }
        }
    }
    
    func showHotkeyList() {
        if hotkeyListWindow == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 600, height: 500),
                styleMask: [.titled, .closable, .miniaturizable, .resizable],
                backing: .buffered,
                defer: false
            )
            window.title = "Swiftcut - Hotkeys"
            window.contentView = NSHostingView(rootView: HotkeyListView(viewModel: viewModel, appDelegate: self))
            window.center()
            hotkeyListWindow = window
        }
        hotkeyListWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    func showAddHotkeyWindow(editingHotkey: Hotkey? = nil) {
        AppLogger.shared.info("showAddHotkeyWindow called, editingHotkey: \(editingHotkey?.id.uuidString ?? "nil")")
        
        // Close existing window if any
        if let existingWindow = addHotkeyWindow {
            AppLogger.shared.debug("Closing existing addHotkeyWindow")
            existingWindow.close()
            addHotkeyWindow = nil
        }
        
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 550, height: 400),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = editingHotkey == nil ? "Add Hotkey" : "Edit Hotkey"
        
        let viewModelRef = self.viewModel
        
        // Create view - onClose will post a notification instead of closing directly
        let addHotkeyView = AddHotkeyView(viewModel: viewModelRef, editingHotkey: editingHotkey, onClose: { [weak self] in
            AppLogger.shared.info("onClose callback called - posting notification")
            // Post notification instead of closing directly
            NotificationCenter.default.post(name: NSNotification.Name("CloseAddHotkeyWindow"), object: window)
        })
        
        let hostingView = NSHostingView(rootView: addHotkeyView)
        // Keep strong reference to prevent deallocation
        self.addHotkeyHostingView = hostingView
        window.contentView = hostingView
        
        // Listen for close notification
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name("CloseAddHotkeyWindow"),
            object: window,
            queue: .main
        ) { [weak self] notification in
            AppLogger.shared.info("Close notification received")
            guard let windowToClose = notification.object as? NSWindow else { return }
            
            if windowToClose == self?.addHotkeyWindow {
                AppLogger.shared.debug("Clearing addHotkeyWindow reference")
                self?.addHotkeyWindow = nil
            }
            
            // Close window after SwiftUI has finished updating
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                AppLogger.shared.debug("Closing window from notification...")
                windowToClose.orderOut(nil)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    windowToClose.close()
                    // Clear hosting view reference after window is closed
                    if windowToClose == self?.addHotkeyWindow {
                        self?.addHotkeyHostingView = nil
                    }
                    AppLogger.shared.info("Window closed from notification")
                }
            }
        }
        
        // Set delegate to handle window closing (keep strong reference)
        let windowDelegate = WindowDelegate(appDelegate: self, window: window)
        window.delegate = windowDelegate
        windowDelegates[window] = windowDelegate
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        addHotkeyWindow = window
        AppLogger.shared.info("AddHotkeyWindow created and shown")
    }
    
    func showLogsWindow() {
        if logsWindow == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 800, height: 600),
                styleMask: [.titled, .closable, .miniaturizable, .resizable],
                backing: .buffered,
                defer: false
            )
            window.title = "Swiftcut - Logs"
            window.contentView = NSHostingView(rootView: LogsView())
            window.center()
            logsWindow = window
        }
        logsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}

// Window delegate to handle closing safely
class WindowDelegate: NSObject, NSWindowDelegate {
    weak var appDelegate: AppDelegate?
    weak var window: NSWindow?
    
    init(appDelegate: AppDelegate, window: NSWindow) {
        self.appDelegate = appDelegate
        self.window = window
        super.init()
    }
    
    func windowWillClose(_ notification: Notification) {
        AppLogger.shared.info("Window will close delegate called")
        if let window = window, window == appDelegate?.addHotkeyWindow {
            AppLogger.shared.debug("Clearing addHotkeyWindow in delegate")
            appDelegate?.addHotkeyWindow = nil
            // Remove delegate reference
            appDelegate?.windowDelegates.removeValue(forKey: window)
        }
    }
    
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        AppLogger.shared.info("Window should close delegate called")
        return true
    }
}

struct MenuView: View {
    @ObservedObject var viewModel: HotkeyViewModel
    let appDelegate: AppDelegate
    @State private var isAutoStartEnabled = LaunchAgentManager.shared.isAutoStartEnabled()
    @State private var daemonStatus: (isRunning: Bool, message: String) = (false, "Checking...")
    @State private var isRestarting = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: {
                appDelegate.popover?.performClose(nil)
                appDelegate.showHotkeyList()
            }) {
                HStack {
                    Image(systemName: "list.bullet")
                    Text("Show Hotkeys")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            
            Button(action: {
                appDelegate.popover?.performClose(nil)
                appDelegate.showAddHotkeyWindow()
            }) {
                HStack {
                    Image(systemName: "plus")
                    Text("Add Hotkey")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            
            Divider()
            
            Button(action: {
                appDelegate.popover?.performClose(nil)
                appDelegate.showLogsWindow()
            }) {
                HStack {
                    Image(systemName: "doc.text")
                    Text("View Logs")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            
            Divider()
            
            // Daemon status section
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Circle()
                        .fill(daemonStatus.isRunning ? Color.green : Color.red)
                        .frame(width: 8, height: 8)
                    Text("Daemon: \(daemonStatus.message)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 12)
                .padding(.top, 8)
                
                HStack(spacing: 4) {
                    Button(action: {
                        Task { @MainActor in
                            await refreshDaemonStatus()
                        }
                    }) {
                        Text("Refresh")
                            .font(.caption)
                    }
                    .buttonStyle(.plain)
                    .controlSize(.small)
                    
                    if isRestarting {
                        ProgressView()
                            .scaleEffect(0.5)
                            .frame(width: 16, height: 16)
                    } else {
                        Button(action: {
                            Task { @MainActor in
                                await restartDaemon()
                            }
                        }) {
                            Text(daemonStatus.isRunning ? "Restart" : "Start")
                                .font(.caption)
                        }
                        .buttonStyle(.plain)
                        .controlSize(.small)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 4)
            }
            
            Divider()
            
            // Auto-start option
            HStack {
                Toggle(isOn: Binding(
                    get: { isAutoStartEnabled },
                    set: { newValue in
                        Task { @MainActor in
                            do {
                                if newValue {
                                    try LaunchAgentManager.shared.enableAutoStart()
                                    AppLogger.shared.info("Auto-start enabled")
                                } else {
                                    try LaunchAgentManager.shared.disableAutoStart()
                                    AppLogger.shared.info("Auto-start disabled")
                                }
                                isAutoStartEnabled = newValue
                                
                                // Show feedback
                                let alert = NSAlert()
                                alert.messageText = newValue ? "Auto-start Enabled" : "Auto-start Disabled"
                                alert.informativeText = newValue 
                                    ? "Swiftcut will start automatically when you log in."
                                    : "Swiftcut will no longer start automatically."
                                alert.alertStyle = .informational
                                alert.addButton(withTitle: "OK")
                                alert.runModal()
                            } catch {
                                AppLogger.shared.error("Failed to \(newValue ? "enable" : "disable") auto-start: \(error.localizedDescription)")
                                
                                // Revert toggle state on error
                                isAutoStartEnabled = !newValue
                                
                                // Show error alert
                                let alert = NSAlert()
                                alert.messageText = "Error"
                                alert.informativeText = "Failed to \(newValue ? "enable" : "disable") auto-start: \(error.localizedDescription)"
                                alert.alertStyle = .critical
                                alert.addButton(withTitle: "OK")
                                alert.runModal()
                            }
                        }
                    }
                )) {
                    Text("Start at Login")
                }
                .toggleStyle(.checkbox)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            
            Divider()
            
            Button(action: {
                NSApplication.shared.terminate(nil)
            }) {
                HStack {
                    Image(systemName: "power")
                    Text("Quit")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .padding(.vertical, 4)
        .frame(width: 240)
        .onAppear {
            // Refresh auto-start status when menu appears
            isAutoStartEnabled = LaunchAgentManager.shared.isAutoStartEnabled()
            Task { @MainActor in
                await refreshDaemonStatus()
            }
        }
    }
    
    private func refreshDaemonStatus() async {
        daemonStatus = DaemonManager.shared.getDaemonStatus()
        AppLogger.shared.debug("Daemon status refreshed: \(daemonStatus.message)")
    }
    
    private func restartDaemon() async {
        isRestarting = true
        defer { isRestarting = false }
        
            do {
                if daemonStatus.isRunning {
                    AppLogger.shared.info("Restarting daemon...")
                    try await DaemonManager.shared.restartDaemon()
                } else {
                    AppLogger.shared.info("Starting daemon...")
                    try await DaemonManager.shared.startDaemon()
                }
            
            // Refresh status after restart
            try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
            await refreshDaemonStatus()
            
            // Show success alert
            let alert = NSAlert()
            alert.messageText = "Success"
            alert.informativeText = daemonStatus.isRunning 
                ? "Daemon has been restarted successfully."
                : "Daemon has been started successfully."
            alert.alertStyle = .informational
            alert.addButton(withTitle: "OK")
            alert.runModal()
        } catch {
            AppLogger.shared.error("Failed to restart/start daemon: \(error.localizedDescription)")
            
            // Refresh status to show current state
            await refreshDaemonStatus()
            
            // Show error alert
            let alert = NSAlert()
            alert.messageText = "Error"
            alert.informativeText = "Failed to \(daemonStatus.isRunning ? "restart" : "start") daemon: \(error.localizedDescription)"
            alert.alertStyle = .critical
            alert.addButton(withTitle: "OK")
            alert.runModal()
        }
    }
}
