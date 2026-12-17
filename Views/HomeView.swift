import SwiftData
import SwiftUI

struct HomeView: View {
    let preferredName: String

    @Query(sort: \Medication.firstDoseAt, order: .forward) private var medications: [Medication]
    @State private var showingMedicationForm = false

    private var activeMedications: [Medication] {
        medications.filter { !$0.isArchived && !$0.isTreatmentComplete }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Um dia de cada vez ❤️")
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(AppStyle.ink)
                        Text(PhraseService.header())
                            .font(.body)
                            .foregroundStyle(AppStyle.mutedInk)
                    }

                    Text("Olá, \(preferredName)! 🌷")
                        .font(.title3.weight(.medium))
                        .foregroundStyle(AppStyle.ink)
                        .accessibilityAddTraits(.isHeader)

                    HStack {
                        Text("Seus medicamentos")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(AppStyle.ink)
                        Spacer()
                        Button {
                            showingMedicationForm = true
                        } label: {
                            Label("Adicionar", systemImage: "plus")
                                .font(.subheadline.weight(.semibold))
                        }
                        .accessibilityHint("Abre o cadastro de um medicamento")
                    }

                    if activeMedications.isEmpty {
                        SoftCard {
                            VStack(spacing: 12) {
                                Image(systemName: "heart.text.clipboard")
                                    .font(.system(size: 34))
                                    .foregroundStyle(AppStyle.rose)
                                    .accessibilityHidden(true)
                                Text("Seus medicamentos aparecerão aqui")
                                    .font(.headline)
                                    .foregroundStyle(AppStyle.ink)
                                    .multilineTextAlignment(.center)
                                Text("Quando quiser, adicione um tratamento para organizar seus horários.")
                                    .font(.subheadline)
                                    .foregroundStyle(AppStyle.mutedInk)
                                    .multilineTextAlignment(.center)
                                Button("Adicionar medicamento") {
                                    showingMedicationForm = true
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(AppStyle.rose)
                                .padding(.top, 4)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    } else {
                        ForEach(activeMedications) { medication in
                            NavigationLink {
                                MedicationDetailView(medication: medication)
                            } label: {
                                MedicationCard(medication: medication)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    SoftCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Uma mensagem para você 💗")
                                .font(.headline)
                                .foregroundStyle(AppStyle.ink)
                            Text(PhraseService.footer())
                                .font(.subheadline)
                                .foregroundStyle(AppStyle.mutedInk)
                        }
                    }

                    Text("Uma ferramenta de organização. Siga sempre as orientações do seu profissional de saúde.")
                        .font(.footnote)
                        .foregroundStyle(AppStyle.mutedInk)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .multilineTextAlignment(.center)
                }
                .padding(AppStyle.pagePadding)
            }
            .appPageBackground()
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showingMedicationForm) {
                MedicationFormView()
            }
        }
    }
}

private struct MedicationCard: View {
    let medication: Medication

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { timeline in
            SoftCard {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .top, spacing: 14) {
                        Image(systemName: "pills.fill")
                            .font(.title2)
                            .foregroundStyle(AppStyle.rose)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(medication.name)
                                .font(.headline)
                                .foregroundStyle(AppStyle.ink)
                            Text("A cada \(medication.intervalHours) horas")
                                .font(.subheadline)
                                .foregroundStyle(AppStyle.mutedInk)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppStyle.mutedInk)
                            .padding(.top, 4)
                            .accessibilityHidden(true)
                    }

                    Text("Próxima dose: \(nextDoseLabel(asOf: timeline.date))")
                        .font(.subheadline)
                        .foregroundStyle(AppStyle.ink)
                    Text("Progresso: \(medication.confirmedDoseCount) de \(medication.totalDoseCount) doses")
                        .font(.caption)
                        .foregroundStyle(AppStyle.mutedInk)
                    ProgressView(value: medication.completionFraction)
                        .tint(AppStyle.rose)
                }
            }
        }
    }

    private func nextDoseLabel(asOf date: Date) -> String {
        guard let nextDose = medication.currentScheduleDoses.first(where: { $0.confirmedAt == nil }) else {
            return "Todas as doses confirmadas"
        }
        let time = nextDose.scheduledAt.formatted(date: .omitted, time: .shortened)
        return nextDose.scheduledAt <= date ? "Pendente · \(time)" : time
    }
}
