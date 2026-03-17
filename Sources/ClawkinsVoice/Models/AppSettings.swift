import Foundation

struct AppSettings: Codable, Sendable {
    var serverURL: String
    var autoConnect: Bool
    var pushToTalkKey: String

    init(
        serverURL: String = "ws://localhost:8765/ws",
        autoConnect: Bool = true,
        pushToTalkKey: String = "Space"
    ) {
        self.serverURL = serverURL
        self.autoConnect = autoConnect
        self.pushToTalkKey = pushToTalkKey
    }

    static func load() -> AppSettings {
        guard let data = UserDefaults.standard.data(forKey: "appSettings"),
              let settings = try? JSONDecoder().decode(AppSettings.self, from: data)
        else {
            return AppSettings()
        }
        return settings
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: "appSettings")
        }
    }
}
