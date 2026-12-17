import SwiftData
import SwiftUI

struct NameSetupView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var preferredName = ""
    @State private var errorMessage: String?

    private var cleanedName: String {
        preferredName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 24) {
                Spacer()
                Text("Vamos começar com carinho 🌷")
                    .font(.largeTitle.weight(.semibold))
                    .foregroundStyle(AppStyle.ink)
                Text("Como você prefere ser chamada(o)?")
                    .font(.title3)
                    .foregroundStyle(AppStyle.mutedInk)
                TextField("Seu nome", text: $preferredName)
                    .textContentType(.givenName)
                    .textInputAutocapitalization(.words)
                    .padding(16)
                    .background(.white, in: RoundedRectangle(cornerRadius: 16))
                    .accessibilityLabel("Nome de preferência")
                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .accessibilityAddTraits(.updatesFrequently)
                }
                Button(action: saveName) {
                    Text("Continuar")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                }
                .buttonStyle(.borderedProminent)
                .tint(AppStyle.rose)
                .disabled(cleanedName.isEmpty)
                Spacer()
            }
            .padding(AppStyle.pagePadding)
            .appPageBackground()
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private func saveName() {
        guard !cleanedName.isEmpty else {
            errorMessage = "Digite como você prefere ser chamada(o)."
            return
        }
        modelContext.insert(UserPreferences(preferredName: cleanedName))
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            errorMessage = "Não foi possível salvar agora. Tente novamente."
        }
    }
}
