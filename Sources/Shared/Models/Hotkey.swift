import Foundation
import CoreGraphics

/// Represents a keyboard shortcut with its associated action
public struct Hotkey: Codable, Identifiable, Hashable {
    public let id: UUID
    public var keys: String  // e.g., "alt-h", "cmd-shift-a"
    public var command: String
    public var block: Bool  // Whether to block the original event
    public var category: String
    
    public init(id: UUID = UUID(), keys: String, command: String, block: Bool = false, category: String = "General") {
        self.id = id
        self.keys = keys
        self.command = command
        self.block = block
        self.category = category
    }
}

/// Internal representation of a hotkey for matching
public struct HotkeyMatch {
    public let keyCode: CGKeyCode
    public let flags: CGEventFlags
    public let command: String
    public let block: Bool
    public let id: UUID
    
    public init(keyCode: CGKeyCode, flags: CGEventFlags, command: String, block: Bool, id: UUID) {
        self.keyCode = keyCode
        self.flags = flags
        self.command = command
        self.block = block
        self.id = id
    }
}

/// Parser for converting string representations to key codes and flags
public struct HotkeyParser {
    /// Parse a string like "alt-h" or "cmd-shift-a" into keyCode and flags
    public static func parse(_ keyString: String) -> (keyCode: CGKeyCode, flags: CGEventFlags)? {
        let parts = keyString.lowercased().split(separator: "-")
        guard !parts.isEmpty else { return nil }
        
        var flags: CGEventFlags = []
        var keyPart: String = ""
        
        for part in parts {
            let partStr = String(part)
            switch partStr {
            case "cmd", "command":
                flags.insert(.maskCommand)
            case "ctrl", "control":
                flags.insert(.maskControl)
            case "alt", "option":
                flags.insert(.maskAlternate)
            case "shift":
                flags.insert(.maskShift)
            case "fn":
                flags.insert(.maskSecondaryFn)
            default:
                keyPart = partStr
            }
        }
        
        guard !keyPart.isEmpty else { return nil }
        
        guard let keyCode = keyCodeFromString(keyPart) else {
            return nil
        }
        
        return (keyCode, flags)
    }
    
    /// Convert a string key name to CGKeyCode
    private static func keyCodeFromString(_ key: String) -> CGKeyCode? {
        // Map common key names to key codes
        let keyMap: [String: CGKeyCode] = [
            "a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5,
            "z": 6, "x": 7, "c": 8, "v": 9, "b": 11,
            "q": 12, "w": 13, "e": 14, "r": 15, "y": 16, "t": 17,
            "1": 18, "2": 19, "3": 20, "4": 21, "6": 22, "5": 23,
            "=": 24, "9": 25, "7": 26, "-": 27, "8": 28, "0": 29,
            "]": 30, "o": 31, "u": 32, "[": 33, "i": 34, "p": 35,
            "return": 36, "l": 37, "j": 38, "'": 39, "k": 40,
            ";": 41, "\\": 42, ",": 43, "/": 44, "n": 45, "m": 46,
            ".": 47, "tab": 48, "space": 49, "`": 50, "delete": 51,
            "escape": 53, "enter": 36, "up": 126, "down": 125,
            "left": 123, "right": 124, "pageup": 116, "pagedown": 121,
            "home": 115, "end": 119, "f1": 122, "f2": 120, "f3": 99,
            "f4": 118, "f5": 96, "f6": 97, "f7": 98, "f8": 100,
            "f9": 101, "f10": 109, "f11": 103, "f12": 111
        ]
        
        return keyMap[key.lowercased()]
    }
    
    /// Convert keyCode and flags back to string representation
    public static func stringify(keyCode: CGKeyCode, flags: CGEventFlags) -> String {
        var parts: [String] = []
        
        if flags.contains(.maskCommand) {
            parts.append("cmd")
        }
        if flags.contains(.maskControl) {
            parts.append("ctrl")
        }
        if flags.contains(.maskAlternate) {
            parts.append("alt")
        }
        if flags.contains(.maskShift) {
            parts.append("shift")
        }
        if flags.contains(.maskSecondaryFn) {
            parts.append("fn")
        }
        
        // Convert keyCode to string
        let keyString = stringFromKeyCode(keyCode)
        parts.append(keyString)
        
        return parts.joined(separator: "-")
    }
    
    /// Convert CGKeyCode to string representation
    private static func stringFromKeyCode(_ keyCode: CGKeyCode) -> String {
        let keyMap: [CGKeyCode: String] = [
            0: "a", 1: "s", 2: "d", 3: "f", 4: "h", 5: "g",
            6: "z", 7: "x", 8: "c", 9: "v", 11: "b",
            12: "q", 13: "w", 14: "e", 15: "r", 16: "y", 17: "t",
            18: "1", 19: "2", 20: "3", 21: "4", 22: "6", 23: "5",
            24: "=", 25: "9", 26: "7", 27: "-", 28: "8", 29: "0",
            30: "]", 31: "o", 32: "u", 33: "[", 34: "i", 35: "p",
            36: "return", 37: "l", 38: "j", 39: "'", 40: "k",
            41: ";", 42: "\\", 43: ",", 44: "/", 45: "n", 46: "m",
            47: ".", 48: "tab", 49: "space", 50: "`", 51: "delete",
            53: "escape", 126: "up", 125: "down",
            123: "left", 124: "right", 116: "pageup", 121: "pagedown",
            115: "home", 119: "end", 122: "f1", 120: "f2", 99: "f3",
            118: "f4", 96: "f5", 97: "f6", 98: "f7", 100: "f8",
            101: "f9", 109: "f10", 103: "f11", 111: "f12"
        ]
        
        return keyMap[keyCode] ?? "unknown"
    }
}

