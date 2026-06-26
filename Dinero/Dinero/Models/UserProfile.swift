import Foundation
import SwiftData

@Model
class UserProfile {
    var id: UUID = UUID()
    var supabaseId: String = ""
    var email: String = ""
    var displayName: String = ""
    var avatarURL: String = ""
    var theme: String = "system"
    var logStreak: Int = 0
    var lastLogDate: Date? = nil
    var createdAt: Date = Date()

    init(supabaseId: String = "", email: String = "", displayName: String = "", avatarURL: String = "") {
        self.id = UUID()
        self.supabaseId = supabaseId
        self.email = email
        self.displayName = displayName
        self.avatarURL = avatarURL
        self.theme = "system"
        self.logStreak = 0
        self.createdAt = Date()
    }
}
