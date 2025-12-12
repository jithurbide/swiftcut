import Foundation
import CoreGraphics
import Darwin
import Shared

/// Main entry point for the daemon
class Daemon {
    private let shortcutManager: ShortcutManager
    private let actionExecutor: ActionExecutor
    private let eventTap: EventTap
    private var shouldRun = true
    
    init() {
        shortcutManager = ShortcutManager()
        actionExecutor = ActionExecutor.shared
        eventTap = EventTap(shortcutManager: shortcutManager, actionExecutor: actionExecutor)
    }
    
    func start() {
        DaemonLogger.shared.info("Initializing daemon...")
        
        // Setup signal handler for reload
        signal(SIGUSR1) { _ in
            DaemonLogger.shared.info("SIGUSR1 signal received")
            NotificationCenter.default.post(name: NSNotification.Name("ReloadConfig"), object: nil)
        }
        
        // Listen for reload notifications
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name("ReloadConfig"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            DaemonLogger.shared.info("Received reload notification")
            self?.shortcutManager.reload()
        }
        
        // Install event tap
        DaemonLogger.shared.info("Installing event tap...")
        guard eventTap.install() else {
            DaemonLogger.shared.error("Failed to install event tap. Exiting.")
            exit(1)
        }
        
        // Write PID to file for GUI communication
        writePID()
        
        DaemonLogger.shared.info("Swiftcut daemon started (PID: \(ProcessInfo.processInfo.processIdentifier))")
        DaemonLogger.shared.info("Send SIGUSR1 to reload configuration")
        DaemonLogger.shared.info("Log file: \(DaemonLogger.shared.logFilePath)")
        
        // Run the event loop
        CFRunLoopRun()
    }
    
    func stop() {
        shouldRun = false
        eventTap.uninstall()
        CFRunLoopStop(CFRunLoopGetCurrent())
    }
    
    private func writePID() {
        let pidFile = ConfigLoader.shared.appSupportDirectory.appendingPathComponent("daemon.pid")
        let pid = String(ProcessInfo.processInfo.processIdentifier)
        try? pid.write(to: pidFile, atomically: true, encoding: .utf8)
    }
}

// Handle command line arguments
let arguments = CommandLine.arguments

if arguments.contains("--check-permissions") {
    // Just check permissions and exit
    DaemonLogger.shared.info("Checking permissions...")
    let testTap = CGEvent.tapCreate(
        tap: .cghidEventTap,
        place: .headInsertEventTap,
        options: .defaultTap,
        eventsOfInterest: CGEventMask(1 << CGEventType.keyDown.rawValue),
        callback: { _, _, _, _ in return nil },
        userInfo: nil
    )
    
    if testTap == nil {
        print("❌ Permissions not granted")
        print("Please grant permissions in System Settings:")
        print("  System Settings → Privacy & Security → Accessibility")
        print("  System Settings → Privacy & Security → Input Monitoring")
        exit(1)
    } else {
        print("✅ Permissions granted")
        if let tap = testTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        exit(0)
    }
}

if arguments.contains("--request-permissions") {
    // Request permissions by creating and enabling an event tap
    // This mode runs for a few seconds to trigger permission dialogs
    print("🔐 Requesting Input Monitoring permission...")
    print("A permission dialog should appear. Please grant Input Monitoring access.")
    print("")
    
    let eventMask = (1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.keyUp.rawValue)
    
    // Create event tap - this should trigger permission request
    guard let eventTap = CGEvent.tapCreate(
        tap: .cghidEventTap,
        place: .headInsertEventTap,
        options: .defaultTap,
        eventsOfInterest: CGEventMask(eventMask),
        callback: { _, _, _, _ in return nil },
        userInfo: nil
    ) else {
        print("⚠️  Event tap creation failed.")
        print("This might mean permissions are not granted yet.")
        print("Please check System Settings → Privacy & Security → Input Monitoring")
        exit(1)
    }
    
    // Create run loop source and add to run loop
    guard let runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, eventTap, 0) else {
        print("❌ Failed to create run loop source")
        CGEvent.tapEnable(tap: eventTap, enable: false)
        exit(1)
    }
    
    CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
    
    // Enable the event tap - this is crucial for Input Monitoring permission
    CGEvent.tapEnable(tap: eventTap, enable: true)
    
    print("✅ Event tap created and enabled.")
    print("Waiting 10 seconds for permission dialog...")
    print("(If no dialog appears, you may need to grant permissions manually)")
    print("")
    
    // Run for 10 seconds to allow permission dialog to appear
    let runUntil = Date().addingTimeInterval(10.0)
    while Date() < runUntil {
        CFRunLoopRunInMode(.defaultMode, 0.1, false)
    }
    
    // Clean up
    CGEvent.tapEnable(tap: eventTap, enable: false)
    CFRunLoopRemoveSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
    
    print("")
    print("✅ Permission request completed!")
    print("Please verify in System Settings → Privacy & Security → Input Monitoring")
    print("that 'swiftcut-daemon' is listed and enabled.")
    exit(0)
}

// Start the daemon
let daemon = Daemon()
daemon.start()

