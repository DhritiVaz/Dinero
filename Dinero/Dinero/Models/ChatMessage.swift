import Foundation
import SwiftData

@Model
class ChatMessage {
    var id: UUID = UUID()
    var role: String = "user"
    var content: String = ""
    var timestamp: Date = Date()

    init(role: String, content: String) {
        self.id = UUID()
        self.role = role
        self.content = content
        self.timestamp = Date()
    }
}
