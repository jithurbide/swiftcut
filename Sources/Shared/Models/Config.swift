import Foundation

/// Configuration structure for the hotkey system
public struct Config: Codable {
    public var hotkeys: [Hotkey]
    
    public init(hotkeys: [Hotkey] = []) {
        self.hotkeys = hotkeys
    }
}

