import SwiftData
import SwiftUI

struct ContentView: View {
    @Query private var preferences: [UserPreferences]
    @Query private var medications: [Medication]
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("pendingDoseActionID") private var pendingDoseActionID = ""
    @State private var showingDoseActions = false

    private var preferredName: String {
        preferences.first?.preferredName.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    var body: some View {
        Group {
            if preferredName.isEmpty {
                NameSetupView()
            } else {
                MainTabView(preferredName: preferredName)
            }
        }
        .tint(AppStyle.rose)
        .task { await DoseAlarmService.reconcile(medications) }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await DoseAlarmService.reconcile(medications) }
            }
        }
        .onChange(of: pendingDoseActionID) { _, value in
            showingDoseActions = !value.isEmpty
        }
        .sheet(isPresented: $showingDoseActions, onDismiss: {
            pendingDoseActionID = ""
        }) {
            if let id = UUID(uuidString: pendingDoseActionID) {
                DoseActionSheet(doseID: id)
            }
        }
    }
}
