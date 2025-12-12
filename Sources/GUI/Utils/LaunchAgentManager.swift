import Foundation
import AppKit

/// Manages the LaunchAgent for auto-starting the GUI application
@MainActor
class LaunchAgentManager {
    static let shared = LaunchAgentManager()
    
    private let launchAgentsDir: URL
    private let plistFileName = "ch.baitosoft.swiftcut.gui.plist"
    private var plistURL: URL {
        launchAgentsDir.appendingPathComponent(plistFileName)
    }
    
    private init() {
        launchAgentsDir = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library")
            .appendingPathComponent("LaunchAgents")
    }
    
    /// Check if auto-start is enabled
    func isAutoStartEnabled() -> Bool {
        return FileManager.default.fileExists(atPath: plistURL.path)
    }
    
    /// Enable auto-start by creating LaunchAgent plist
    func enableAutoStart() throws {
        AppLogger.shared.info("Enabling auto-start for GUI")
        
        // Get the app bundle path
        let appPath = Bundle.main.bundlePath
        guard !appPath.isEmpty else {
            throw LaunchAgentError.appBundleNotFound
        }
        
        // Ensure LaunchAgents directory exists
        if !FileManager.default.fileExists(atPath: launchAgentsDir.path) {
            try FileManager.default.createDirectory(
                at: launchAgentsDir,
                withIntermediateDirectories: true
            )
        }
        
        // Create plist content
        let plistContent: [String: Any] = [
            "Label": "ch.baitosoft.swiftcut.gui",
            "ProgramArguments": [
                "/usr/bin/open",
                "-a",
                appPath
            ],
            "RunAtLoad": true,
            "KeepAlive": false
        ]
        
        // Write plist file
        let plistData = try PropertyListSerialization.data(
            fromPropertyList: plistContent,
            format: .xml,
            options: 0
        )
        
        try plistData.write(to: plistURL)
        AppLogger.shared.info("LaunchAgent plist created at: \(plistURL.path)")
        
        // Load the LaunchAgent
        let process = Process()
        process.launchPath = "/bin/launchctl"
        process.arguments = ["load", plistURL.path]
        
        do {
            try process.run()
            process.waitUntilExit()
            if process.terminationStatus == 0 {
                AppLogger.shared.info("LaunchAgent loaded successfully")
            } else {
                AppLogger.shared.warning("LaunchAgent load returned status: \(process.terminationStatus)")
            }
        } catch {
            AppLogger.shared.error("Failed to load LaunchAgent: \(error.localizedDescription)")
            throw LaunchAgentError.failedToLoad(error)
        }
    }
    
    /// Disable auto-start by removing LaunchAgent plist
    func disableAutoStart() throws {
        AppLogger.shared.info("Disabling auto-start for GUI")
        
        // Unload LaunchAgent if it exists
        if FileManager.default.fileExists(atPath: plistURL.path) {
            let process = Process()
            process.launchPath = "/bin/launchctl"
            process.arguments = ["unload", plistURL.path]
            
            do {
                try process.run()
                process.waitUntilExit()
                AppLogger.shared.info("LaunchAgent unloaded")
            } catch {
                AppLogger.shared.warning("Failed to unload LaunchAgent: \(error.localizedDescription)")
                // Continue to delete the file anyway
            }
        }
        
        // Remove plist file
        if FileManager.default.fileExists(atPath: plistURL.path) {
            try FileManager.default.removeItem(at: plistURL)
            AppLogger.shared.info("LaunchAgent plist removed")
        }
    }
}

enum LaunchAgentError: LocalizedError {
    case appBundleNotFound
    case failedToLoad(Error)
    
    var errorDescription: String? {
        switch self {
        case .appBundleNotFound:
            return "Could not find application bundle path"
        case .failedToLoad(let error):
            return "Failed to load LaunchAgent: \(error.localizedDescription)"
        }
    }
}

