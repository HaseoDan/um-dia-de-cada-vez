import Foundation
import SwiftData

@Model
final class UserPreferences {
    var preferredName: String
    var createdAt: Date

    init(preferredName: String = "", createdAt: Date = .now) {
        self.preferredName = preferredName
        self.createdAt = createdAt
    }
}
