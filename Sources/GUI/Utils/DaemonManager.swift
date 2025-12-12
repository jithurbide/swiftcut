import Foundation
import AppKit
import Shared

/// Manages the Swiftcut daemon lifecycle
@MainActor
class DaemonManager {
    static let shared = DaemonManager()
    
    private let launchAgentsDir: URL
    private let plistFileName = "ch.baitosoft.swiftcut.plist"
    private var plistURL: URL {
        launchAgentsDir.appendingPathComponent(plistFileName)
    }
    
    private let pidFileURL: URL
    
    private init() {
        launchAgentsDir = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library")
            .appendingPathComponent("LaunchAgents")
        
        pidFileURL = ConfigLoader.shared.appSupportDirectory.appendingPathComponent("daemon.pid")
    }
    
    /// Check if daemon is running
    func isDaemonRunning() -> Bool {
        // First, check if PID file exists and process is running
        if let pid = getDaemonPID(), isProcessRunning(pid: pid) {
            AppLogger.shared.debug("Daemon is running (PID from file: \(pid))")
            return true
        }
        
        // If PID file doesn't exist or process is not running, check launchctl
        // Use specific service name to avoid matching GUI
        let process = Process()
        process.launchPath = "/bin/launchctl"
        process.arguments = ["list", "ch.baitosoft.swiftcut"]
        
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        
        do {
            try process.run()
            process.waitUntilExit()
            
            // If launchctl list returns 0, the service exists
            if process.terminationStatus == 0 {
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                if let output = String(data: data, encoding: .utf8) {
                    // launchctl list with a specific service returns JSON
                    // Try to parse as JSON first
                    if let jsonData = output.data(using: .utf8),
                       let json = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] {
                        
                        // First, check if there's a PID in the JSON
                        if let pidValue = json["PID"] {
                            // PID can be an Int or a String representation
                            var pid: Int32? = nil
                            if let pidInt = pidValue as? Int {
                                pid = Int32(pidInt)
                            } else if let pidString = pidValue as? String, let pidInt = Int32(pidString) {
                                pid = pidInt
                            }
                            
                            if let pid = pid, pid > 0 {
                                // Check if the process is actually running
                                if isProcessRunning(pid: pid) {
                                    AppLogger.shared.debug("Daemon is running via launchctl JSON (PID: \(pid))")
                                    return true
                                } else {
                                    AppLogger.shared.debug("Daemon PID \(pid) found in launchctl but process is not running")
                                }
                            }
                        }
                        
                        // Check LastExitStatus - if it's non-zero, the service crashed
                        if let lastExitStatus = json["LastExitStatus"] as? Int {
                            if lastExitStatus != 0 {
                                AppLogger.shared.debug("Daemon service found but LastExitStatus is \(lastExitStatus) (crashed)")
                                return false
                            }
                        }
                        
                        // If no PID in JSON but LastExitStatus is 0, try to find the process
                        AppLogger.shared.debug("Daemon service is loaded in launchctl, checking process list")
                        return isDaemonProcessRunning()
                    } else {
                        // Fallback: try to parse as text (older launchctl versions)
                        let lines = output.components(separatedBy: .newlines)
                        for line in lines {
                            let trimmed = line.trimmingCharacters(in: .whitespaces)
                            if trimmed.isEmpty { continue }
                            
                            let components = trimmed.components(separatedBy: .whitespaces).filter { !$0.isEmpty }
                            if components.count >= 3 {
                                let label = components[2]
                                if label == "ch.baitosoft.swiftcut" {
                                    let pidString = components[0]
                                    if pidString != "-" && pidString != "0", let pid = Int32(pidString) {
                                        if isProcessRunning(pid: pid) {
                                            AppLogger.shared.debug("Daemon is running via launchctl (PID: \(pid))")
                                            return true
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            } else {
                // Service not found in launchctl
                AppLogger.shared.debug("Daemon service not found in launchctl (exit code: \(process.terminationStatus))")
            }
        } catch {
            AppLogger.shared.error("Failed to check daemon status: \(error.localizedDescription)")
        }
        
        AppLogger.shared.debug("Daemon is not running")
        return false
    }
    
    /// Check if the daemon process is actually running by checking the binary
    private func isDaemonProcessRunning() -> Bool {
        let daemonPath = "/usr/local/bin/swiftcut-daemon"
        let process = Process()
        process.launchPath = "/bin/ps"
        process.arguments = ["aux"]
        
        let pipe = Pipe()
        process.standardOutput = pipe
        
        do {
            try process.run()
            process.waitUntilExit()
            
            if process.terminationStatus == 0 {
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                if let output = String(data: data, encoding: .utf8) {
                    // Check if swiftcut-daemon is in the process list
                    if output.contains("swiftcut-daemon") && !output.contains("grep") {
                        // Extract PID from ps output
                        let lines = output.components(separatedBy: .newlines)
                        for line in lines {
                            if line.contains("swiftcut-daemon") && !line.contains("grep") {
                                let components = line.components(separatedBy: .whitespaces).filter { !$0.isEmpty }
                                if components.count >= 2, let pid = Int32(components[1]) {
                                    if isProcessRunning(pid: pid) {
                                        AppLogger.shared.debug("Daemon process found running (PID: \(pid))")
                                        return true
                                    }
                                }
                            }
                        }
                    }
                }
            }
        } catch {
            AppLogger.shared.debug("Failed to check process list: \(error.localizedDescription)")
        }
        
        return false
    }
    
    /// Get daemon PID if available
    func getDaemonPID() -> Int32? {
        guard FileManager.default.fileExists(atPath: pidFileURL.path) else {
            return nil
        }
        
        do {
            let pidString = try String(contentsOf: pidFileURL, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines)
            return Int32(pidString)
        } catch {
            AppLogger.shared.error("Failed to read PID file: \(error.localizedDescription)")
            return nil
        }
    }
    
    /// Check if a process with given PID is running
    private func isProcessRunning(pid: Int32) -> Bool {
        // Use kill with signal 0 to check if process exists
        return kill(pid, 0) == 0
    }
    
    /// Get daemon PID from launchctl if available
    private func getDaemonPIDFromLaunchctl() -> Int32? {
        // First, try to get PID from launchctl JSON
        let process = Process()
        process.launchPath = "/bin/launchctl"
        process.arguments = ["list", "ch.baitosoft.swiftcut"]
        
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        
        do {
            try process.run()
            process.waitUntilExit()
            
            if process.terminationStatus == 0 {
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                if let output = String(data: data, encoding: .utf8),
                   let jsonData = output.data(using: .utf8),
                   let json = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] {
                    
                    // Extract PID from JSON
                    if let pidValue = json["PID"] {
                        var pid: Int32? = nil
                        if let pidInt = pidValue as? Int {
                            pid = Int32(pidInt)
                        } else if let pidString = pidValue as? String, let pidInt = Int32(pidString) {
                            pid = pidInt
                        }
                        
                        if let pid = pid, pid > 0, isProcessRunning(pid: pid) {
                            return pid
                        }
                    }
                }
            }
        } catch {
            AppLogger.shared.debug("Failed to get PID from launchctl: \(error.localizedDescription)")
        }
        
        // Fallback: check the actual running process
        let psProcess = Process()
        psProcess.launchPath = "/bin/ps"
        psProcess.arguments = ["aux"]
        
        let psPipe = Pipe()
        psProcess.standardOutput = psPipe
        
        do {
            try psProcess.run()
            psProcess.waitUntilExit()
            
            if psProcess.terminationStatus == 0 {
                let data = psPipe.fileHandleForReading.readDataToEndOfFile()
                if let output = String(data: data, encoding: .utf8) {
                    let lines = output.components(separatedBy: .newlines)
                    for line in lines {
                        if line.contains("swiftcut-daemon") && !line.contains("grep") {
                            let components = line.components(separatedBy: .whitespaces).filter { !$0.isEmpty }
                            if components.count >= 2, let pid = Int32(components[1]) {
                                if isProcessRunning(pid: pid) {
                                    return pid
                                }
                            }
                        }
                    }
                }
            }
        } catch {
            AppLogger.shared.debug("Failed to get PID from process list: \(error.localizedDescription)")
        }
        
        return nil
    }
    
    /// Get daemon status as a human-readable string
    func getDaemonStatus() -> (isRunning: Bool, message: String) {
        if isDaemonRunning() {
            // Try to get PID from file first, then from launchctl
            if let pid = getDaemonPID() {
                return (true, "Running (PID: \(pid))")
            } else if let pid = getDaemonPIDFromLaunchctl() {
                return (true, "Running (PID: \(pid))")
            } else {
                return (true, "Running")
            }
        } else {
            return (false, "Not running")
        }
    }
    
    /// Start the daemon
    func startDaemon() async throws {
        AppLogger.shared.info("Starting daemon...")
        
        guard FileManager.default.fileExists(atPath: plistURL.path) else {
            throw DaemonError.launchAgentNotFound
        }
        
        // Check if daemon binary exists
        let daemonPath = "/usr/local/bin/swiftcut-daemon"
        guard FileManager.default.fileExists(atPath: daemonPath) else {
            throw DaemonError.failedToStart("Daemon binary not found at \(daemonPath). Please install the daemon first.")
        }
        
        let process = Process()
        process.launchPath = "/bin/launchctl"
        process.arguments = ["load", plistURL.path]
        
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        
        do {
            try process.run()
            process.waitUntilExit()
            
            let errorData = pipe.fileHandleForReading.readDataToEndOfFile()
            let errorOutput = String(data: errorData, encoding: .utf8) ?? ""
            
            if process.terminationStatus != 0 {
                let errorMessage = "launchctl load returned status \(process.terminationStatus). Error: \(errorOutput)"
                AppLogger.shared.error(errorMessage)
                throw DaemonError.failedToStart(errorMessage)
            }
            
            // Wait for daemon to start (with multiple checks)
            var daemonStarted = false
            for i in 1...5 {
                try await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
                
                if isDaemonRunning() {
                    daemonStarted = true
                    AppLogger.shared.info("Daemon started successfully after \(i * 500)ms")
                    break
                }
                
                // Check error logs to see if daemon crashed
                let errorLogPath = "/tmp/swiftcut-daemon.error.log"
                let daemonLogPath = ConfigLoader.shared.appSupportDirectory.appendingPathComponent("swiftcut-daemon.log")
                
                // Check error log
                if FileManager.default.fileExists(atPath: errorLogPath),
                   let errorLog = try? String(contentsOf: URL(fileURLWithPath: errorLogPath), encoding: .utf8),
                   (errorLog.contains("permissions not granted") || errorLog.contains("Failed to install event tap")) {
                    let detailedError = "Daemon failed to start: Missing permissions. Please grant Accessibility and Input Monitoring permissions in System Settings.\n\nNote: If permissions are already granted, try:\n1. Remove swiftcut-daemon from System Settings\n2. Run: /usr/local/bin/swiftcut-daemon --request-permissions\n3. Grant permissions when prompted"
                    AppLogger.shared.error(detailedError)
                    throw DaemonError.failedToStart(detailedError)
                }
                
                // Check daemon log for permission errors
                if FileManager.default.fileExists(atPath: daemonLogPath.path),
                   let daemonLog = try? String(contentsOf: daemonLogPath, encoding: .utf8),
                   let lastLines = daemonLog.components(separatedBy: .newlines).suffix(5).joined(separator: "\n") as String?,
                   (lastLines.contains("permissions not granted") || lastLines.contains("Failed to install event tap")) {
                    let detailedError = "Daemon failed to start: Missing permissions. Please grant Accessibility and Input Monitoring permissions in System Settings.\n\nNote: If permissions are already granted, try:\n1. Remove swiftcut-daemon from System Settings\n2. Run: /usr/local/bin/swiftcut-daemon --request-permissions\n3. Grant permissions when prompted"
                    AppLogger.shared.error(detailedError)
                    throw DaemonError.failedToStart(detailedError)
                }
            }
            
            if !daemonStarted {
                // Check daemon logs for more details
                let daemonLogPath = ConfigLoader.shared.appSupportDirectory.appendingPathComponent("swiftcut-daemon.log")
                var errorDetails = "Daemon did not start after loading LaunchAgent."
                
                if FileManager.default.fileExists(atPath: daemonLogPath.path) {
                    if let logContent = try? String(contentsOf: daemonLogPath, encoding: .utf8),
                       let lastLines = logContent.components(separatedBy: .newlines).suffix(5).joined(separator: "\n") as String? {
                        if lastLines.contains("permissions not granted") || lastLines.contains("Failed to install event tap") {
                            errorDetails = "Daemon failed to start: Missing permissions. Please grant Accessibility and Input Monitoring permissions in System Settings.\n\nCheck logs: \(daemonLogPath.path)"
                        } else {
                            errorDetails = "Daemon did not start. Last log entries:\n\(lastLines)\n\nCheck full logs: \(daemonLogPath.path)"
                        }
                    }
                }
                
                AppLogger.shared.error(errorDetails)
                throw DaemonError.failedToStart(errorDetails)
            }
            
            AppLogger.shared.info("Daemon started successfully")
        } catch let error as DaemonError {
            throw error
        } catch {
            AppLogger.shared.error("Failed to start daemon: \(error.localizedDescription)")
            throw DaemonError.failedToStart(error.localizedDescription)
        }
    }
    
    /// Stop the daemon
    func stopDaemon() throws {
        AppLogger.shared.info("Stopping daemon...")
        
        guard FileManager.default.fileExists(atPath: plistURL.path) else {
            throw DaemonError.launchAgentNotFound
        }
        
        let process = Process()
        process.launchPath = "/bin/launchctl"
        process.arguments = ["unload", plistURL.path]
        
        do {
            try process.run()
            process.waitUntilExit()
            
            if process.terminationStatus != 0 {
                let errorMessage = "launchctl unload returned status \(process.terminationStatus)"
                AppLogger.shared.error(errorMessage)
                throw DaemonError.failedToStop(errorMessage)
            }
            
            AppLogger.shared.info("Daemon stopped successfully")
        } catch {
            AppLogger.shared.error("Failed to stop daemon: \(error.localizedDescription)")
            throw DaemonError.failedToStop(error.localizedDescription)
        }
    }
    
    /// Restart the daemon
    func restartDaemon() async throws {
        AppLogger.shared.info("Restarting daemon...")
        
        // Stop if running
        if isDaemonRunning() {
            try? stopDaemon()
            // Wait a moment for daemon to stop
            try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
        }
        
        // Start
        try await startDaemon()
        
        AppLogger.shared.info("Daemon restarted successfully")
    }
    
    /// Reload daemon configuration (send SIGUSR1)
    func reloadDaemonConfig() throws {
        guard let pid = getDaemonPID() else {
            throw DaemonError.daemonNotRunning
        }
        
        guard isProcessRunning(pid: pid) else {
            throw DaemonError.daemonNotRunning
        }
        
        AppLogger.shared.info("Reloading daemon configuration (PID: \(pid))")
        
        // Send SIGUSR1 signal
        if kill(pid, SIGUSR1) != 0 {
            let errorMessage = "Failed to send SIGUSR1 to daemon (PID: \(pid))"
            AppLogger.shared.error(errorMessage)
            throw DaemonError.failedToReload(errorMessage)
        }
        
        AppLogger.shared.info("Configuration reload signal sent")
    }
}

enum DaemonError: LocalizedError {
    case launchAgentNotFound
    case daemonNotRunning
    case failedToStart(String)
    case failedToStop(String)
    case failedToReload(String)
    
    var errorDescription: String? {
        switch self {
        case .launchAgentNotFound:
            return "LaunchAgent not found. Please install the daemon first."
        case .daemonNotRunning:
            return "Daemon is not running."
        case .failedToStart(let message):
            return "Failed to start daemon: \(message)"
        case .failedToStop(let message):
            return "Failed to stop daemon: \(message)"
        case .failedToReload(let message):
            return "Failed to reload daemon: \(message)"
        }
    }
}

