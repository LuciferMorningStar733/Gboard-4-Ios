import Foundation

public enum EmojiCategory: String, CaseIterable, Identifiable {
    case recent = "Recent"
    case smileys = "Smileys"
    case savage = "Savage"
    case tech = "Tech"
    case india = "India"

    public var id: String { rawValue }
}

public final class EmojiCatalog {
    public static let shared = EmojiCatalog()
    private let defaults: UserDefaults
    private let recentKey = "glassboard.emoji.recent.v1"

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func emojis(for category: EmojiCategory) -> [String] {
        switch category {
        case .recent:
            let saved = defaults.stringArray(forKey: recentKey) ?? []
            return saved.isEmpty ? ["😂", "😭", "💀", "🔥", "❤️", "🙏", "👍", "💯", "✨", "🤝"] : saved
        case .smileys:
            return ["😀", "😂", "🥹", "😊", "😇", "😉", "😍", "😘", "😜", "🤪", "🤨", "🧐", "😎", "🥳", "😏", "😒", "🙄", "😔", "😢", "😭", "😤", "😡", "🤯", "😳", "🥵", "🥶", "😱", "😴", "🤮", "🤧"]
        case .savage:
            return ["💀", "☠️", "🤡", "🔥", "💯", "🧢", "🫡", "🤌", "💅", "👀", "🗣️", "🐐", "👑", "⚡", "💥", "🫠", "🙃", "🤭", "🤫", "🤐", "🤝", "👏", "🙌", "🙏", "✌️", "🤞", "🫶", "💔", "❤️‍🔥", "🚩"]
        case .tech:
            return ["💻", "🖥️", "⌨️", "📱", "📲", "⚙️", "🛠️", "🔧", "🧪", "🧬", "🚀", "🛸", "🤖", "🧠", "⚡", "🔋", "🔌", "💾", "💿", "📡", "🌐", "🔒", "🔑", "🐛", "🪲", "📊", "📈", "📦", "🗂️", "📝"]
        case .india:
            return ["🇮🇳", "🍛", "🍲", "🫓", "🍚", "🫖", "☕", "🌶️", "🥭", "🥥", "🪔", "🎆", "🏏", "🏆", "🛺", "🚂", "🚇", "🕌", "🛕", "🦚", "🐘", "🐯", "🌺", "🪷", "🎶", "🥁", "🎬", "💸", "🪙", "🙏"]
        }
    }

    public func recordUsed(_ emoji: String) {
        var list = defaults.stringArray(forKey: recentKey) ?? []
        list.removeAll { $0 == emoji }
        list.insert(emoji, at: 0)
        if list.count > 24 { list = Array(list.prefix(24)) }
        defaults.set(list, forKey: recentKey)
    }
}
