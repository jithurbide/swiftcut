import Foundation

/// Handles loading and saving of configuration files
public class ConfigLoader {
    public static let shared = ConfigLoader()
    
    private let configFileName = "config.json"
    public let appSupportDirectory: URL
    
    public init() {
        let fileManager = FileManager.default
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        appSupportDirectory = appSupport.appendingPathComponent("Swiftcut", isDirectory: true)
        
        // Create directory if it doesn't exist
        try? fileManager.createDirectory(at: appSupportDirectory, withIntermediateDirectories: true)
    }
    
    public var configURL: URL {
        appSupportDirectory.appendingPathComponent(configFileName)
    }
    
    /// Load configuration from file
    public func load() -> Config {
        guard FileManager.default.fileExists(atPath: configURL.path) else {
            return Config()
        }
        
        do {
            let data = try Data(contentsOf: configURL)
            let decoder = JSONDecoder()
            let config = try decoder.decode(Config.self, from: data)
            return config
        } catch {
            print("Error loading config: \(error)")
            return Config()
        }
    }
    
    /// Save configuration to file
    public func save(_ config: Config) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(config)
        try data.write(to: configURL)
    }
    
    /// Get default configuration with examples
    static func defaultConfig() -> Config {
        return Config(hotkeys: [
            Hotkey(keys: "alt-h", command: "echo 'Hello from Swiftcut'", block: false, category: "Examples"),
            Hotkey(keys: "alt-j", command: "open -a Finder", block: false, category: "Examples")
        ])
    }
}

