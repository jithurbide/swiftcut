import SwiftUI
import AppKit
import Shared

struct AddHotkeyView: View {
    @ObservedObject var viewModel: HotkeyViewModel
    let onClose: () -> Void
    let editingHotkey: Hotkey?
    
    @State private var keys: String = ""
    @State private var command: String = ""
    @State private var category: String = "General"
    @State private var isCapturing: Bool = false
    @State private var eventMonitor: Any?
    
    init(viewModel: HotkeyViewModel, editingHotkey: Hotkey? = nil, onClose: @escaping () -> Void) {
        self.viewModel = viewModel
        self.editingHotkey = editingHotkey
        self.onClose = onClose
        _keys = State(initialValue: editingHotkey?.keys ?? "")
        _command = State(initialValue: editingHotkey?.command ?? "")
        _category = State(initialValue: editingHotkey?.category ?? "General")
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Title bar
            HStack {
                Text(editingHotkey == nil ? "Add Hotkey" : "Edit Hotkey")
                    .font(.title2)
                    .fontWeight(.semibold)
                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)
            .padding(.bottom, 16)
            
            // Content area with scroll if needed
            ScrollView {
                VStack(spacing: 20) {
                    // Keyboard shortcut capture
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Keyboard Shortcut")
                            .font(.headline)
                        
                        HStack {
                            // Display captured keys
                            Text(keys.isEmpty ? "No shortcut" : keys)
                                .font(.system(.body, design: .monospaced))
                                .foregroundColor(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .background(Color(NSColor.controlBackgroundColor))
                                .cornerRadius(6)
                            
                            if !keys.isEmpty {
                                Button("Reset") {
                                    keys = ""
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                        
                        Button(isCapturing ? "Stop Capturing" : "Capture Keys") {
                            if isCapturing {
                                stopCapturing()
                            } else {
                                startCapturing()
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .frame(maxWidth: .infinity)
                    }
                    
                    // Command input
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Command")
                            .font(.headline)
                        
                        TextField("Enter command to execute", text: $command)
                            .textFieldStyle(.roundedBorder)
                    }
                    
                    // Category
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Category")
                            .font(.headline)
                        
                        TextField("Category", text: $category)
                            .textFieldStyle(.roundedBorder)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
            }
            
            Divider()
            
            // Buttons bar (always visible at bottom)
            HStack {
                Spacer()
                Button("Cancel") {
                    onClose()
                }
                .keyboardShortcut(.cancelAction)
                .frame(width: 80)
                
                Button("Save") {
                    saveHotkey()
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
                .disabled(keys.isEmpty || command.isEmpty)
                .frame(width: 80)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
            .background(Color(NSColor.controlBackgroundColor))
        }
        .frame(minWidth: 550, minHeight: 400)
    }
    
    private func startCapturing() {
        AppLogger.shared.info("Starting key capture")
        isCapturing = true
        keys = ""
        
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { event in
            if self.isCapturing {
                let keyCode = event.keyCode
                let flags = event.modifierFlags
                
                // Build key string
                var parts: [String] = []
                if flags.contains(.command) { parts.append("cmd") }
                if flags.contains(.control) { parts.append("ctrl") }
                if flags.contains(.option) { parts.append("alt") }
                if flags.contains(.shift) { parts.append("shift") }
                if flags.contains(.function) { parts.append("fn") }
                
                // Convert keyCode to string using the parser
                let parsedKeyString = HotkeyParser.stringify(keyCode: keyCode, flags: [])
                if let lastPart = parsedKeyString.components(separatedBy: "-").last, !lastPart.isEmpty {
                    parts.append(lastPart)
                } else {
                    parts.append("key\(keyCode)")
                }
                
                let keyString = parts.joined(separator: "-")
                AppLogger.shared.info("Captured keys: \(keyString)")
                DispatchQueue.main.async {
                    self.keys = keyString
                    self.stopCapturing()
                }
                return nil // Consume the event
            }
            return event
        }
    }
    
    private func stopCapturing() {
        isCapturing = false
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }
    
    private func saveHotkey() {
        AppLogger.shared.info("Save hotkey called - keys: '\(keys)', command: '\(command)', category: '\(category)'")
        
        // Validate input
        guard !keys.isEmpty else {
            AppLogger.shared.warning("Attempted to save hotkey with empty keys")
            showError(title: "Invalid Shortcut", message: "Please capture a keyboard shortcut first.")
            return
        }
        
        guard !command.isEmpty else {
            AppLogger.shared.warning("Attempted to save hotkey with empty command")
            showError(title: "Invalid Command", message: "Please enter a command to execute.")
            return
        }
        
        // Check if hotkey already exists (excluding the one we're editing)
        let excludingId = editingHotkey?.id
        if viewModel.hotkeyExists(keys: keys, excludingId: excludingId) {
            AppLogger.shared.warning("Hotkey already exists: \(keys)")
            if let existing = viewModel.getHotkeyWithKeys(keys) {
                showError(
                    title: "Shortcut Already Used",
                    message: "The shortcut '\(keys)' is already assigned to:\n\(existing.command)\n\nPlease choose a different shortcut."
                )
            } else {
                showError(
                    title: "Shortcut Already Used",
                    message: "The shortcut '\(keys)' is already in use. Please choose a different shortcut."
                )
            }
            return
        }
        
        if let existing = editingHotkey {
            AppLogger.shared.info("Updating existing hotkey with ID: \(existing.id)")
            // Update existing
            if let index = viewModel.hotkeys.firstIndex(where: { $0.id == existing.id }) {
                AppLogger.shared.debug("Found hotkey at index \(index)")
                viewModel.hotkeys[index] = Hotkey(
                    id: existing.id,
                    keys: keys,
                    command: command,
                    block: existing.block,
                    category: category
                )
                AppLogger.shared.debug("Hotkey updated in array")
            } else {
                AppLogger.shared.error("Could not find hotkey index for ID: \(existing.id)")
                showError(title: "Error", message: "Could not find the hotkey to update.")
                return
            }
        } else {
            AppLogger.shared.info("Adding new hotkey")
            // Add new
            let newHotkey = Hotkey(
                keys: keys,
                command: command,
                block: false,
                category: category
            )
            AppLogger.shared.debug("New hotkey created with ID: \(newHotkey.id)")
            viewModel.hotkeys.append(newHotkey)
            AppLogger.shared.debug("Hotkey added to array, new count: \(viewModel.hotkeys.count)")
        }
        
        AppLogger.shared.info("Calling saveHotkeys()...")
        do {
            try viewModel.saveHotkeys()
            AppLogger.shared.info("saveHotkeys() completed successfully")
        } catch {
            AppLogger.shared.error("saveHotkeys() failed with error: \(error)")
            AppLogger.shared.error("Error type: \(type(of: error))")
            showError(title: "Failed to save hotkey", message: error.localizedDescription)
            return
        }
        
        AppLogger.shared.info("About to call onClose()...")
        // Delay the close slightly to ensure all SwiftUI updates are complete
        DispatchQueue.main.async {
            AppLogger.shared.debug("Calling onClose in async block...")
            self.onClose()
            AppLogger.shared.info("onClose() call completed")
        }
    }
    
    private func showError(title: String, message: String) {
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = title
            alert.informativeText = message
            alert.alertStyle = .warning
            alert.addButton(withTitle: "OK")
            alert.runModal()
        }
    }
}

