import Foundation

struct Config {
    static let supabaseURL: String = value(for: "SUPABASE_URL")
    static let supabaseAnonKey: String = value(for: "SUPABASE_ANON_KEY")

    private static func value(for key: String) -> String {
        guard let url = Bundle.main.url(forResource: "Config", withExtension: "plist"),
              let dict = NSDictionary(contentsOf: url),
              let value = dict[key] as? String,
              !value.hasPrefix("YOUR_") else {
            return ""
        }
        return value
    }
}
