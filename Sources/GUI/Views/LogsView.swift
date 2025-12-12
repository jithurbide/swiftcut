import SwiftUI

struct LogsView: View {
    @State private var logContent: String = ""
    @State private var isRefreshing = false
    let logger = AppLogger.shared
    
    var body: some View {
        VStack(spacing: 0) {
            // Toolbar
            HStack {
                Text("Application Logs")
                    .font(.title2)
                    .fontWeight(.semibold)
                Spacer()
                Button(action: {
                    refreshLogs()
                }) {
                    Image(systemName: "arrow.clockwise")
                    Text("Refresh")
                }
                .disabled(isRefreshing)
                
                Button(action: {
                    clearLogs()
                }) {
                    Image(systemName: "trash")
                    Text("Clear")
                }
                .foregroundColor(.red)
            }
            .padding()
            .background(Color(NSColor.controlBackgroundColor))
            
            Divider()
            
            // Log content
            ScrollView {
                Text(logContent)
                    .font(.system(.caption, design: .monospaced))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            
            Divider()
            
            // Footer with file path
            HStack {
                Text("Log file: \(logger.logFilePath)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Button("Open in Finder") {
                    NSWorkspace.shared.selectFile(logger.logFilePath, inFileViewerRootedAtPath: "")
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(Color(NSColor.controlBackgroundColor))
        }
        .frame(width: 800, height: 600)
        .onAppear {
            refreshLogs()
        }
    }
    
    private func refreshLogs() {
        isRefreshing = true
        DispatchQueue.global(qos: .userInitiated).async {
            if let content = try? String(contentsOfFile: logger.logFilePath, encoding: .utf8) {
                DispatchQueue.main.async {
                    // Show last 5000 lines to avoid performance issues
                    let lines = content.components(separatedBy: .newlines)
                    let recentLines = lines.suffix(5000)
                    self.logContent = recentLines.joined(separator: "\n")
                    self.isRefreshing = false
                }
            } else {
                DispatchQueue.main.async {
                    self.logContent = "No logs available"
                    self.isRefreshing = false
                }
            }
        }
    }
    
    private func clearLogs() {
        AppLogger.shared.log("=== Logs cleared by user ===", level: .info)
        refreshLogs()
    }
}

