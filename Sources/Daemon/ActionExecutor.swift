import Foundation

/// Executes shell commands and other actions
class ActionExecutor {
    static let shared = ActionExecutor()
    
    private init() {}
    
    /// Execute a shell command asynchronously
    func execute(_ command: String) {
        DaemonLogger.shared.info("Executing command: '\(command)'")
        DispatchQueue.global(qos: .userInitiated).async {
            let process = Process()
            process.launchPath = "/bin/zsh"
            process.arguments = ["-lc", command]
            
            // Capture output to avoid blocking
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe
            
            do {
                DaemonLogger.shared.debug("Starting process for command: '\(command)'")
                try process.run()
                process.waitUntilExit()
                
                let exitCode = process.terminationStatus
                if exitCode == 0 {
                    DaemonLogger.shared.info("Command executed successfully: '\(command)'")
                } else {
                    DaemonLogger.shared.warning("Command exited with code \(exitCode): '\(command)'")
                }
                
                // Read output if any
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                if !data.isEmpty, let output = String(data: data, encoding: .utf8) {
                    DaemonLogger.shared.debug("Command output: \(output)")
                }
            } catch {
                DaemonLogger.shared.error("Error executing command '\(command)': \(error)")
            }
        }
    }
}

