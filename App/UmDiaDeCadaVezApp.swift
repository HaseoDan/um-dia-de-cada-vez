import SwiftData
import SwiftUI

@main
struct UmDiaDeCadaVezApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [UserPreferences.self, Medication.self])
    }
}
