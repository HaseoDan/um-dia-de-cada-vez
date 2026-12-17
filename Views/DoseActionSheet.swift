import SwiftData
import SwiftUI

struct DoseActionSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var doses: [Dose]

    let doseID: UUID
    @State private var errorMessage: String?
    @State private var working = false

    private var dose: Dose? { doses.first { $0.id == doseID } }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if let dose {
                    Image(systemName: "heart.text.square.fill")
                        .font(.system(size: 42))
                        .foregroundStyle(AppStyle.rose)
                    Text(dose.medication.name)
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(AppStyle.ink)
                    Text("Dose prevista para \(dose.scheduledAt.formatted(date: .abbreviated, time: .shortened))")
                        .font(.subheadline)
                        .foregroundStyle(AppStyle.mutedInk)
                    Button("Vou tomar agora ❤️", action: confirmDose)
                        .buttonStyle(.borderedProminent)
                        .tint(AppStyle.rose)
                        .disabled(working || dose.confirmedAt != nil || dose.scheduledAt > .now)
                    Button("Lembrar depois (15 minutos)", action: snoozeDose)
                        .buttonStyle(.bordered)
                        .disabled(working || dose.confirmedAt != nil || dose.snoozeUsed || dose.scheduledAt > .now)
                    if dose.snoozeUsed {
                        Text("O lembrete adicional já foi usado para esta dose.")
                            .font(.footnote)
                            .foregroundStyle(AppStyle.mutedInk)
                    }
                } else {
                    Text("Esta dose não está mais disponível.")
                        .foregroundStyle(AppStyle.mutedInk)
                }
                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
                Spacer(minLength: 0)
            }
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .appPageBackground()
            .navigationTitle("Ações da dose")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fechar") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .tint(AppStyle.rose)
    }

    private func confirmDose() {
        guard let dose else { return }
        do {
            try TreatmentService.confirmDose(dose, in: modelContext)
            Task { await DoseAlarmService.cancelAlarms(for: dose) }
            dismiss()
        } catch {
            errorMessage = "Não foi possível confirmar esta dose. Confira o tratamento e tente novamente."
        }
    }

    private func snoozeDose() {
        guard let dose else { return }
        working = true
        Task {
            defer { working = false }
            do {
                try await DoseAlarmService.snooze(dose, in: modelContext)
                dismiss()
            } catch SnoozeError.alreadyUsed {
                errorMessage = "O lembrete adicional já foi usado para esta dose."
            } catch {
                errorMessage = "Não foi possível agendar o lembrete. Confira a autorização de alarmes e tente novamente."
            }
        }
    }
}
