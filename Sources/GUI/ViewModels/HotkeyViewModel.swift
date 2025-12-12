import Foundation
import SwiftUI
import Combine
import Darwin
import Shared

/// ViewModel for managing hotkeys
@MainActor
class HotkeyViewModel: ObservableObject {
    @Published var hotkeys: [Hotkey] = []
    @Published var selectedHotkey: Hotkey?
    @Published var isEditing = false
    @Published var daemonRunning = false
    
    private let configLoader = ConfigLoader.shared
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        loadHotkeys()
        checkDaemonStatus()
    }
    
    func loadHotkeys() {
        AppLogger.shared.info("Loading hotkeys from config")
        let config = configLoader.load()
        hotkeys = config.hotkeys
        AppLogger.shared.info("Loaded \(hotkeys.count) hotkeys")
    }
    
    func saveHotkeys() throws {
        AppLogger.shared.info("Saving hotkeys... (count: \(hotkeys.count))")
        do {
            let config = Config(hotkeys: hotkeys)
            AppLogger.shared.debug("Config created, saving to file...")
            try configLoader.save(config)
            AppLogger.shared.info("Hotkeys saved successfully")
            AppLogger.shared.debug("Reloading daemon...")
            reloadDaemon()
            AppLogger.shared.info("Daemon reload signal sent")
        } catch {
            AppLogger.shared.error("Failed to save hotkeys: \(error.localizedDescription)")
            AppLogger.shared.error("Error details: \(error)")
            throw error
        }
    }
    
    func addHotkey() {
        // This is now handled by AddHotkeyView
    }
    
    func deleteHotkey(_ hotkey: Hotkey) {
        AppLogger.shared.info("Deleting hotkey: \(hotkey.keys) -> \(hotkey.command)")
        hotkeys.removeAll { $0.id == hotkey.id }
        do {
            try saveHotkeys()
        } catch {
            AppLogger.shared.error("Failed to delete hotkey: \(error.localizedDescription)")
        }
    }
    
    func updateHotkey(_ hotkey: Hotkey) {
        AppLogger.shared.info("Updating hotkey: \(hotkey.keys) -> \(hotkey.command)")
        if let index = hotkeys.firstIndex(where: { $0.id == hotkey.id }) {
            hotkeys[index] = hotkey
            do {
                try saveHotkeys()
            } catch {
                AppLogger.shared.error("Failed to update hotkey: \(error.localizedDescription)")
            }
        } else {
            AppLogger.shared.warning("Hotkey not found for update: \(hotkey.id)")
        }
    }
    
    func categories() -> [String] {
        let allCategories = Set(hotkeys.map { $0.category })
        return Array(allCategories).sorted()
    }
    
    func hotkeysForCategory(_ category: String) -> [Hotkey] {
        hotkeys.filter { $0.category == category }
    }
    
    /// Check if a hotkey with the given keys already exists (excluding the editing hotkey if provided)
    func hotkeyExists(keys: String, excludingId: UUID? = nil) -> Bool {
        return hotkeys.contains { hotkey in
            hotkey.keys.lowercased() == keys.lowercased() && hotkey.id != excludingId
        }
    }
    
    /// Get the hotkey that uses the given keys (if any)
    func getHotkeyWithKeys(_ keys: String) -> Hotkey? {
        return hotkeys.first { $0.keys.lowercased() == keys.lowercased() }
    }
    
    func checkDaemonStatus() {
        let pidFile = configLoader.appSupportDirectory.appendingPathComponent("daemon.pid")
        if FileManager.default.fileExists(atPath: pidFile.path) {
            if let pidString = try? String(contentsOf: pidFile, encoding: .utf8),
               let pid = Int32(pidString.trimmingCharacters(in: .whitespacesAndNewlines)) {
                // Check if process is still running
                let result = kill(pid, 0)
                daemonRunning = (result == 0 || errno == EPERM)
            } else {
                daemonRunning = false
            }
        } else {
            daemonRunning = false
        }
    }
    
    func reloadDaemon() {
        let pidFile = configLoader.appSupportDirectory.appendingPathComponent("daemon.pid")
        if let pidString = try? String(contentsOf: pidFile, encoding: .utf8),
           let pid = Int32(pidString.trimmingCharacters(in: .whitespacesAndNewlines)) {
            kill(pid, SIGUSR1)
            print("Sent reload signal to daemon (PID: \(pid))")
        }
    }
}

