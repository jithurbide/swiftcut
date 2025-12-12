import Foundation
import CoreGraphics

/// Manages the global keyboard event tap
class EventTap {
    private var eventTap: CFMachPort?
    private let shortcutManager: ShortcutManager
    private let actionExecutor: ActionExecutor
    private var runLoopSource: CFRunLoopSource?
    
    init(shortcutManager: ShortcutManager, actionExecutor: ActionExecutor) {
        self.shortcutManager = shortcutManager
        self.actionExecutor = actionExecutor
    }
    
    /// Check if accessibility permissions are granted
    private func checkPermissions() -> Bool {
        // Check if we can create an event tap (this requires permissions)
        // For Input Monitoring, the app must be signed OR the user must manually grant permission
        // For launchd daemons, LimitLoadToSessionType: Aqua must be set in the plist
        let testTap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(1 << CGEventType.keyDown.rawValue),
            callback: { _, _, _, _ in return nil },
            userInfo: nil
        )
        
        if testTap == nil {
            DaemonLogger.shared.error("Event tap creation failed - permissions not granted")
            DaemonLogger.shared.error("")
            DaemonLogger.shared.error("REQUIRED PERMISSIONS:")
            DaemonLogger.shared.error("  1. Accessibility: System Settings → Privacy & Security → Accessibility")
            DaemonLogger.shared.error("     → Add: /usr/local/bin/swiftcut-daemon")
            DaemonLogger.shared.error("")
            DaemonLogger.shared.error("  2. Input Monitoring (CRITICAL for keyboard shortcuts):")
            DaemonLogger.shared.error("     System Settings → Privacy & Security → Input Monitoring")
            DaemonLogger.shared.error("     → Click '+' button → Navigate to /usr/local/bin")
            DaemonLogger.shared.error("     → Select: swiftcut-daemon")
            DaemonLogger.shared.error("")
            DaemonLogger.shared.error("NOTE: For CLI executables, Input Monitoring must be granted MANUALLY.")
            DaemonLogger.shared.error("      macOS does not automatically prompt for this permission.")
            DaemonLogger.shared.error("")
            DaemonLogger.shared.error("After granting permissions, restart the daemon:")
            DaemonLogger.shared.error("  launchctl unload ~/Library/LaunchAgents/ch.baitosoft.swiftcut.plist")
            DaemonLogger.shared.error("  launchctl load ~/Library/LaunchAgents/ch.baitosoft.swiftcut.plist")
            return false
        }
        
        // Clean up test tap
        if let tap = testTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        
        DaemonLogger.shared.info("Permissions verified: Accessibility and Input Monitoring granted")
        return true
    }
    
    /// Install the global event tap
    func install() -> Bool {
        // Check permissions first
        if !checkPermissions() {
            return false
        }
        
        let eventMask = (1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.keyUp.rawValue)
        
        eventTap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(eventMask),
            callback: EventTap.eventCallback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        )
        
        guard let eventTap = eventTap else {
            DaemonLogger.shared.error("Failed to create event tap. Make sure Accessibility permissions are granted.")
            DaemonLogger.shared.error("The system should have prompted for permissions. If not:")
            DaemonLogger.shared.error("  1. Open System Settings")
            DaemonLogger.shared.error("  2. Go to Privacy & Security")
            DaemonLogger.shared.error("  3. Enable 'swiftcut-daemon' in Accessibility")
            DaemonLogger.shared.error("  4. Enable 'swiftcut-daemon' in Input Monitoring")
            return false
        }
        
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, eventTap, 0)
        guard let runLoopSource = runLoopSource else {
            DaemonLogger.shared.error("Failed to create run loop source")
            return false
        }
        
        CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: eventTap, enable: true)
        
        DaemonLogger.shared.info("Event tap installed successfully")
        DaemonLogger.shared.info("Event tap is listening for keyDown and keyUp events")
        return true
    }
    
    /// Uninstall the event tap
    func uninstall() {
        if let eventTap = eventTap {
            CGEvent.tapEnable(tap: eventTap, enable: false)
        }
        if let runLoopSource = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
        }
        eventTap = nil
        runLoopSource = nil
    }
    
    /// Event callback function
    private static let eventCallback: CGEventTapCallBack = { (proxy, type, event, refcon) -> Unmanaged<CGEvent>? in
        guard let refcon = refcon else {
            DaemonLogger.shared.warning("Event callback called with nil refcon")
            return Unmanaged.passUnretained(event)
        }
        
        let eventTap = Unmanaged<EventTap>.fromOpaque(refcon).takeUnretainedValue()
        
        if type == .keyDown {
            let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
            let flags = event.flags
            
            DaemonLogger.shared.debug("KeyDown event: keyCode=\(keyCode), flags=\(flags.rawValue) (0x\(String(format: "%x", flags.rawValue)))")
            
            // Extract individual modifier flags for debugging
            var flagParts: [String] = []
            if flags.contains(.maskCommand) { flagParts.append("cmd") }
            if flags.contains(.maskControl) { flagParts.append("ctrl") }
            if flags.contains(.maskAlternate) { flagParts.append("alt") }
            if flags.contains(.maskShift) { flagParts.append("shift") }
            if flags.contains(.maskSecondaryFn) { flagParts.append("fn") }
            DaemonLogger.shared.debug("  Modifiers: \(flagParts.joined(separator: "-"))")
            
            if let match = eventTap.shortcutManager.findMatch(
                keyCode: CGKeyCode(keyCode),
                flags: flags
            ) {
                DaemonLogger.shared.info("Executing command: '\(match.command)'")
                // Execute the command
                eventTap.actionExecutor.execute(match.command)
                
                // Block the event if requested
                if match.block {
                    DaemonLogger.shared.debug("Blocking original event")
                    return nil
                } else {
                    DaemonLogger.shared.debug("Not blocking original event")
                }
            } else {
                DaemonLogger.shared.debug("No hotkey match found for this key combination")
            }
        } else if type == .keyUp {
            // Don't log keyUp events to avoid spam
        } else {
            DaemonLogger.shared.debug("Other event type: \(type.rawValue)")
        }
        
        return Unmanaged.passUnretained(event)
    }
}

