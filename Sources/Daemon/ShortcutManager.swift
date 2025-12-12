import Foundation
import CoreGraphics
import Shared

/// Manages hotkey matching and lookup
class ShortcutManager {
    private var hotkeyMatches: [HotkeyMatch] = []
    private let configLoader = ConfigLoader.shared
    
    init() {
        reload()
    }
    
    /// Reload configuration and rebuild hotkey mappings
    func reload() {
        DaemonLogger.shared.info("Reloading hotkey configuration...")
        let config = configLoader.load()
        DaemonLogger.shared.info("Loaded config with \(config.hotkeys.count) hotkeys")
        
        hotkeyMatches = config.hotkeys.compactMap { hotkey in
            guard let (keyCode, flags) = HotkeyParser.parse(hotkey.keys) else {
                DaemonLogger.shared.warning("Could not parse hotkey '\(hotkey.keys)'")
                return nil
            }
            let match = HotkeyMatch(
                keyCode: keyCode,
                flags: flags,
                command: hotkey.command,
                block: hotkey.block,
                id: hotkey.id
            )
            DaemonLogger.shared.debug("Parsed hotkey: '\(hotkey.keys)' -> keyCode: \(keyCode), flags: \(flags.rawValue) (0x\(String(format: "%x", flags.rawValue))), command: '\(hotkey.command)'")
            return match
        }
        DaemonLogger.shared.info("Loaded \(hotkeyMatches.count) hotkeys successfully")
        
        // Log all loaded hotkeys for debugging
        for (index, match) in hotkeyMatches.enumerated() {
            DaemonLogger.shared.debug("Hotkey \(index): keyCode=\(match.keyCode), flags=0x\(String(format: "%x", match.flags.rawValue)), command='\(match.command)'")
        }
    }
    
    /// Extract only modifier flags (ignore system flags)
    private func extractModifierFlags(_ flags: CGEventFlags) -> CGEventFlags {
        var modifierFlags: CGEventFlags = []
        if flags.contains(.maskCommand) {
            modifierFlags.insert(.maskCommand)
        }
        if flags.contains(.maskControl) {
            modifierFlags.insert(.maskControl)
        }
        if flags.contains(.maskAlternate) {
            modifierFlags.insert(.maskAlternate)
        }
        if flags.contains(.maskShift) {
            modifierFlags.insert(.maskShift)
        }
        if flags.contains(.maskSecondaryFn) {
            modifierFlags.insert(.maskSecondaryFn)
        }
        return modifierFlags
    }
    
    /// Find matching hotkey for given keyCode and flags
    func findMatch(keyCode: CGKeyCode, flags: CGEventFlags) -> HotkeyMatch? {
        // Extract only modifier flags to ignore system flags
        let modifierFlags = extractModifierFlags(flags)
        DaemonLogger.shared.debug("Finding match for keyCode: \(keyCode), flags: \(flags.rawValue) (0x\(String(format: "%x", flags.rawValue))), modifiers: \(modifierFlags.rawValue) (0x\(String(format: "%x", modifierFlags.rawValue)))")
        
        let match = hotkeyMatches.first { match in
            let keyMatch = match.keyCode == keyCode
            // Compare only modifier flags, not all flags
            let expectedModifiers = extractModifierFlags(match.flags)
            let flagsMatch = expectedModifiers == modifierFlags
            
            if !keyMatch || !flagsMatch {
                DaemonLogger.shared.debug("  No match: keyCode \(match.keyCode) vs \(keyCode) (\(keyMatch)), modifiers 0x\(String(format: "%x", expectedModifiers.rawValue)) vs 0x\(String(format: "%x", modifierFlags.rawValue)) (\(flagsMatch))")
            }
            
            return keyMatch && flagsMatch
        }
        
        if let match = match {
            DaemonLogger.shared.info("Match found! keyCode: \(keyCode), modifiers: 0x\(String(format: "%x", modifierFlags.rawValue)), command: '\(match.command)'")
        } else {
            DaemonLogger.shared.debug("No match found for keyCode: \(keyCode), modifiers: 0x\(String(format: "%x", modifierFlags.rawValue))")
        }
        
        return match
    }
}

