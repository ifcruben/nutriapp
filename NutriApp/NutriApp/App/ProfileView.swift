import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var profile: ProfileStore
    @EnvironmentObject private var health: HealthManager
    @State private var status: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Tus datos") {
                    Stepper("Edad: \(profile.age)", value: $profile.age, in: 14...100)
                    Picker("Sexo", selection: $profile.isMale) {
                        Text("Hombre").tag(true); Text("Mujer").tag(false)
                    }
                    HStack { Text("Peso (kg)")
                        TextField("kg", value: $profile.weight, format: .number)
                            .keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
                    HStack { Text("Estatura (cm)")
                        TextField("cm", value: $profile.height, format: .number)
                            .keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
                    Picker("Actividad", selection: $profile.activity) {
                        ForEach(Activity.allCases) { Text($0.label).tag($0.rawValue) }
                    }
                    Button {
                        Task { await importFromHealth() }
                    } label: { Label("Importar desde Apple Salud", systemImage: "heart.text.square") }
                    if let status { Text(status).font(.footnote).foregroundStyle(.secondary) }
                }

                Section("Ritmo de baja") {
                    Slider(value: $profile.weeklyLoss, in: 0.25...1.0, step: 0.25)
                    Text("\(profile.weeklyLoss.formatted()) kg por semana")
                    Text("Lo habitual y sostenible es 0,25–0,5 kg/semana.")
                        .font(.footnote).foregroundStyle(.secondary)
                }

                Section("Tus metas calculadas") {
                    let t = profile.targets
                    LabeledContent("IMC", value: String(format: "%.1f", t.bmi))
                    LabeledContent("Metabolismo basal", value: "\(Int(t.bmr)) kcal")
                    LabeledContent("Gasto total diario", value: "\(Int(t.tdee)) kcal")
                    LabeledContent("Meta diaria", value: "\(Int(t.kcal)) kcal").bold()
                    LabeledContent("Proteínas", value: "\(Int(t.protein)) g")
                    LabeledContent("Carbohidratos", value: "\(Int(t.carbs)) g")
                    LabeledContent("Grasas", value: "\(Int(t.fat)) g")
                }

                Section {
                    SecureField("Clave de API de Anthropic", text: $profile.apiKey)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                } header: { Text("Análisis de fotos con IA") }
                  footer: { Text("Solo para uso personal. Se guarda en este teléfono.") }

                Section {
                    Text("Las metas son estimaciones generales y no reemplazan a un nutricionista o médico, sobre todo si tienes alguna condición de salud.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Perfil")
        }
    }

    private func importFromHealth() async {
        guard await health.requestAccess() else { status = "No hay acceso a Apple Salud."; return }
        var got: [String] = []
        if let w = await health.latestWeightKg() { profile.weight = (w * 10).rounded() / 10; got.append("peso") }
        if let h = await health.latestHeightCm() { profile.height = h.rounded(); got.append("estatura") }
        let c = health.characteristics()
        if let a = c.age { profile.age = a; got.append("edad") }
        if let m = c.isMale { profile.isMale = m; got.append("sexo") }
        status = got.isEmpty ? "No encontré datos en Salud." : "Importado: " + got.joined(separator: ", ")
    }
}
