import SwiftData
import SwiftUI

struct HistoryView: View {
    @Query(sort: \Medication.createdAt, order: .reverse) private var medications: [Medication]

    private var history: [Medication] {
        medications.filter { $0.isArchived || $0.isTreatmentComplete }
    }

    var body: some View {
        NavigationStack {
            Group {
                if history.isEmpty {
                    VStack(spacing: 14) {
                        Image(systemName: "heart.text.square")
                            .font(.system(size: 38))
                            .foregroundStyle(AppStyle.rose)
                            .accessibilityHidden(true)
                        Text("Seu histórico ficará aqui")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(AppStyle.ink)
                        Text("Tratamentos concluídos ou arquivados aparecerão aqui, junto com suas confirmações.")
                            .font(.subheadline)
                            .foregroundStyle(AppStyle.mutedInk)
                            .multilineTextAlignment(.center)
                    }
                    .padding(32)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 14) {
                            ForEach(history) { medication in
                                NavigationLink {
                                    MedicationDetailView(medication: medication)
                                } label: {
                                    HistoryCard(medication: medication)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(AppStyle.pagePadding)
                    }
                }
            }
            .appPageBackground()
            .navigationTitle("Histórico")
        }
    }
}

private struct HistoryCard: View {
    let medication: Medication

    var body: some View {
        SoftCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(medication.name)
                        .font(.headline)
                        .foregroundStyle(AppStyle.ink)
                    Spacer()
                    Text(medication.isArchived ? "Arquivado" : "Concluído")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppStyle.mutedInk)
                }
                Text("\(medication.confirmedDoseCount) de \(medication.totalDoseCount) doses confirmadas")
                    .font(.subheadline)
                    .foregroundStyle(AppStyle.mutedInk)
                ProgressView(value: medication.completionFraction)
                    .tint(AppStyle.rose)
                Text("Toque para consultar as doses e confirmações")
                    .font(.caption)
                    .foregroundStyle(AppStyle.mutedInk)
            }
        }
    }
}
