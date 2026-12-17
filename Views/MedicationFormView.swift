import SwiftData
import SwiftUI

struct MedicationFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var medications: [Medication]

    let medication: Medication?

    @State private var name = ""
    @State private var firstDoseAt = Date.now
    @State private var intervalText = ""
    @State private var durationText = ""
    @State private var errorMessage: String?

    init(medication: Medication? = nil) {
        self.medication = medication
    }

    private var parsedInterval: Int? { Int(intervalText) }
    private var parsedDuration: Int? { Int(durationText) }
    var body: some View {
        NavigationStack {
            Form {
                Section("Medicamento") {
                    TextField("Nome do medicamento", text: $name)
                        .textInputAutocapitalization(.words)
                        .accessibilityLabel("Nome do medicamento")
                }

                Section("Tratamento") {
                    DatePicker("Primeira dose", selection: $firstDoseAt)
                    TextField("Intervalo em horas", text: $intervalText)
                        .keyboardType(.numberPad)
                        .accessibilityLabel("Intervalo em horas, número inteiro positivo")
                    Text("Use um número inteiro maior que zero.")
                        .font(.footnote)
                        .foregroundStyle(AppStyle.mutedInk)
                    TextField("Duração em dias", text: $durationText)
                        .keyboardType(.numberPad)
                        .accessibilityLabel("Duração em dias, número positivo")
                    Text("Informe a duração indicada na orientação recebida.")
                        .font(.footnote)
                        .foregroundStyle(AppStyle.mutedInk)
                }

                Section {
                    Text("Informe os dados conforme a orientação do profissional de saúde. O aplicativo não recomenda doses ou intervalos.")
                        .font(.footnote)
                        .foregroundStyle(AppStyle.mutedInk)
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
            .navigationTitle(medication == nil ? "Novo medicamento" : "Editar medicamento")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") { Task { await saveMedication() } }
                }
            }
            .task(perform: loadMedication)
        }
        .tint(AppStyle.rose)
    }

    private func loadMedication() {
        guard let medication else { return }
        name = medication.name
        firstDoseAt = medication.firstDoseAt
        intervalText = String(medication.intervalHours)
        durationText = String(medication.durationDays)
    }

    private func saveMedication() async {
        guard let interval = parsedInterval, interval > 0 else {
            errorMessage = "Informe um intervalo inteiro maior que zero."
            return
        }
        guard let duration = parsedDuration, duration > 0 else {
            errorMessage = "Informe uma duração em dias maior que zero."
            return
        }
        let cleanedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanedName.isEmpty else {
            errorMessage = "Digite o nome do medicamento."
            return
        }

        do {
            if let medication {
                for dose in medication.doses {
                    await DoseAlarmService.cancelAlarms(for: dose)
                }
                try TreatmentService.updateMedication(
                    medication,
                    name: cleanedName,
                    firstDoseAt: firstDoseAt,
                    intervalHours: interval,
                    durationDays: duration,
                    in: modelContext
                )
            } else {
                try TreatmentService.createMedication(
                    name: cleanedName,
                    firstDoseAt: firstDoseAt,
                    intervalHours: interval,
                    durationDays: duration,
                    in: modelContext
                )
            }
            await DoseAlarmService.reconcile(medications)
            dismiss()
        } catch {
            errorMessage = saveErrorMessage(for: error)
            await DoseAlarmService.reconcile(medications)
        }
    }

    private func saveErrorMessage(for error: Error) -> String {
        if let validationError = error as? TreatmentValidationError, validationError == .emptyName {
            return "Digite o nome do medicamento."
        }
        guard let schedulingError = error as? DoseSchedulingError else {
            return "Não foi possível salvar agora. Tente novamente."
        }
        switch schedulingError {
        case .invalidInterval:
            return "Informe um intervalo inteiro maior que zero."
        case .invalidDuration:
            return "Informe uma duração em dias maior que zero."
        case .intervalOverflow:
            return "Esse intervalo não pode ser calculado. Confira o número informado."
        case .invalidEndDate:
            return "Não foi possível calcular o fim desse tratamento. Confira a duração."
        case .invalidDateSequence:
            return "Não foi possível criar o cronograma. Confira os dados e tente novamente."
        }
    }
}
