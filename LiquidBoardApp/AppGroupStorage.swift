import Foundation
import LiquidBoardCore

public enum AppGroupStorage {
    public static let suiteIdentifier = "group.com.liquidboard.shared"
    private static let sizeConfigKey = "liquidboard.sizeConfig.v1"
    private static let geminiConfigKey = "liquidboard.geminiConfig.v1"

    /// Uses App Group UserDefaults if provisioned in the signed build, otherwise falls back
    /// to standard local UserDefaults so free Personal Team / SideStore builds never crash or block.
    public static func resolvedDefaults() -> UserDefaults {
        if FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: suiteIdentifier) != nil,
           let groupDefaults = UserDefaults(suiteName: suiteIdentifier) {
            return groupDefaults
        }
        return .standard
    }

    public static func loadSizeConfig(from defaults: UserDefaults) -> KeyboardSizeConfiguration {
        guard let data = defaults.data(forKey: sizeConfigKey),
              let cfg = try? JSONDecoder().decode(KeyboardSizeConfiguration.self, from: data) else {
            return KeyboardSizeConfiguration(preset: .compact, fineHeightOffset: 0, glassEnabled: true)
        }
        return cfg
    }

    public static func saveSizeConfig(_ config: KeyboardSizeConfiguration, to defaults: UserDefaults) {
        if let data = try? JSONEncoder().encode(config) {
            defaults.set(data, forKey: sizeConfigKey)
        }
    }

    public static func loadGeminiConfig(from defaults: UserDefaults) -> GeminiConfig {
        guard let data = defaults.data(forKey: geminiConfigKey),
              let cfg = try? JSONDecoder().decode(GeminiConfig.self, from: data) else {
            return GeminiConfig()
        }
        return cfg
    }

    public static func saveGeminiConfig(_ config: GeminiConfig, to defaults: UserDefaults) {
        if let data = try? JSONEncoder().encode(config) {
            defaults.set(data, forKey: geminiConfigKey)
        }
    }
}
