import SwiftData
import SwiftUI

struct MedicationDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let medication: Medication

    @State private var showingEditForm = false
    @State private var confirmingDelete = false
    @State private var errorMessage: String?

    private var orderedDoses: [Dose] {
        medication.doses.sorted { $0.scheduledAt < $1.scheduledAt }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 18) {
                SoftCard {
                    VStack(alignment: .leading, spacing: 14) {
                        Label(medication.name, systemImage: "pills.fill")
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(AppStyle.ink)
                        detailRow("Intervalo", value: "A cada \(medication.intervalHours) horas")
                        detailRow("Primeira dose", value: medication.firstDoseAt.formatted(date: .long, time: .shortened))
                        detailRow("Duração", value: "\(medication.durationDays) dias")
                        detailRow("Progresso", value: "\(medication.confirmedDoseCount) de \(medication.totalDoseCount) doses")
                        ProgressView(value: medication.completionFraction)
                            .tint(AppStyle.rose)
                        if medication.isArchived {
                            Label("Tratamento arquivado", systemImage: "archivebox")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(AppStyle.mutedInk)
                        } else if medication.isTreatmentComplete {
                            Label("Tratamento concluído", systemImage: "checkmark.heart")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(AppStyle.mutedInk)
                        }
                    }
                }
                Text("Siga a prescrição recebida. Se tiver dúvidas sobre uma dose, consulte seu profissional de saúde.")
                    .font(.footnote)
                    .foregroundStyle(AppStyle.mutedInk)
                    .padding(.horizontal, 4)
                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
                if !medication.isArchived {
                    Button("Editar tratamento", systemImage: "pencil") {
                        showingEditForm = true
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppStyle.rose)
                    .frame(maxWidth: .infinity)
                    Button("Arquivar tratamento", systemImage: "archivebox", role: .destructive) {
                        confirmingDelete = true
                    }
                    .frame(maxWidth: .infinity)
                }

                Text("Doses")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(AppStyle.ink)
                    .padding(.top, 8)

                TimelineView(.periodic(from: .now, by: 60)) { timeline in
                    ForEach(orderedDoses) { dose in
                        DoseRow(dose: dose, asOf: timeline.date, isArchived: medication.isArchived) {
                            confirm(dose, at: .now)
                        }
                    }
                }
            }
            .padding(AppStyle.pagePadding)
        }
        .appPageBackground()
        .navigationTitle("Detalhes")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingEditForm) {
            MedicationFormView(medication: medication)
        }
        .confirmationDialog("Arquivar este tratamento?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Arquivar tratamento", role: .destructive, action: archiveMedication)
            Button("Cancelar", role: .cancel) { }
        } message: {
            Text("O tratamento sairá da tela inicial. As doses e confirmações serão mantidas no histórico.")
        }
    }

    private func detailRow(_ title: String, value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .foregroundStyle(AppStyle.mutedInk)
            Spacer()
            Text(value)
                .foregroundStyle(AppStyle.ink)
                .multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }

    private func confirm(_ dose: Dose, at date: Date) {
        do {
            try TreatmentService.confirmDose(dose, at: date, in: modelContext)
            Task { await DoseAlarmService.cancelAlarms(for: dose) }
        } catch {
            errorMessage = "Não foi possível confirmar esta dose. Confira o estado do tratamento e tente novamente."
        }
    }

    private func archiveMedication() {
        do {
            try TreatmentService.archiveMedication(medication, in: modelContext)
            Task {
                for dose in medication.doses {
                    await DoseAlarmService.cancelAlarms(for: dose)
                }
            }
        } catch {
            errorMessage = "Não foi possível arquivar agora. Tente novamente."
        }
    }
}

private struct DoseRow: View {
    let dose: Dose
    let asOf: Date
    let isArchived: Bool
    let confirm: () -> Void

    private var statusText: String {
        switch dose.status(at: asOf) {
        case .awaiting: "Aguardando horário"
        case .pending: "Pendente"
        case .confirmed: "Confirmada às \(dose.confirmedAt?.formatted(date: .omitted, time: .shortened) ?? "")"
        }
    }

    var body: some View {
        SoftCard {
            VStack(alignment: .leading, spacing: 10) {
                Text(dose.scheduledAt.formatted(date: .complete, time: .shortened))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppStyle.ink)
                Text(dose.isIncludedInCurrentSchedule ? statusText : "Cronograma anterior · \(statusText)")
                    .font(.footnote)
                    .foregroundStyle(AppStyle.mutedInk)
                if dose.status(at: asOf) != .confirmed && dose.isIncludedInCurrentSchedule && !isArchived {
                    Button("Confirmar que tomei ❤️", action: confirm)
                        .buttonStyle(.bordered)
                        .tint(AppStyle.rose)
                        .disabled(dose.scheduledAt > asOf)
                        .accessibilityHint("Confirma explicitamente esta dose e registra o horário")
                }
            }
        }
    }
}
