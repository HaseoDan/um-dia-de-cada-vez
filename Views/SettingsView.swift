import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var preferences: [UserPreferences]
    @Query private var medications: [Medication]

    @State private var preferredName = ""
    @State private var showingSavedMessage = false
    @State private var errorMessage: String?
    @State private var alarmMessage: String?
    @State private var requestingAlarmAccess = false
    @AppStorage("alarmSyncWarning") private var alarmSyncWarning = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Como podemos chamar você?") {
                    TextField("Nome de preferência", text: $preferredName)
                        .textContentType(.givenName)
                        .textInputAutocapitalization(.words)
                    Button("Salvar nome", action: saveName)
                        .disabled(preferredName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                Section("Sobre o aplicativo") {
                    Text("O Um dia de cada vez é uma ferramenta de organização e não substitui orientações médicas.")
                        .font(.subheadline)
                        .foregroundStyle(AppStyle.mutedInk)
                }

                Section("Lembretes de dose") {
                    Button(requestingAlarmAccess ? "Solicitando autorização…" : "Ativar alarmes") {
                        Task { await enableAlarms() }
                    }
                    .disabled(requestingAlarmAccess)
                    Text(alarmMessage ?? "Os alarmes precisam da sua autorização no iOS.")
                        .font(.footnote)
                        .foregroundStyle(AppStyle.mutedInk)
                    if !alarmSyncWarning.isEmpty {
                        Text(alarmSyncWarning)
                            .font(.footnote)
                            .foregroundStyle(.orange)
                    }
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppStyle.cream)
            .navigationTitle("Ajustes")
            .task(perform: loadName)
            .alert("Nome salvo", isPresented: $showingSavedMessage) {
                Button("OK", role: .cancel) { }
            }
        }
    }

    private func loadName() {
        guard let savedName = preferences.first?.preferredName else { return }
        preferredName = savedName
    }

    private func saveName() {
        let cleanedName = preferredName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanedName.isEmpty else { return }

        if let preference = preferences.first {
            preference.preferredName = cleanedName
        } else {
            modelContext.insert(UserPreferences(preferredName: cleanedName))
        }

        do {
            try modelContext.save()
            showingSavedMessage = true
        } catch {
            modelContext.rollback()
            errorMessage = "Não foi possível salvar agora. Tente novamente."
        }
    }

    private func enableAlarms() async {
        requestingAlarmAccess = true
        defer { requestingAlarmAccess = false }
        do {
            let state = try await DoseAlarmService.requestAuthorization()
            if state == .authorized {
                await DoseAlarmService.reconcile(medications)
                alarmMessage = "Autorização ativa. Os próximos lembretes estão sendo sincronizados."
            } else {
                alarmMessage = "A autorização não foi concedida. Você pode alterá-la nos Ajustes do iOS."
            }
        } catch {
            alarmMessage = "Não foi possível solicitar autorização agora. Tente novamente."
        }
    }
}
