import SwiftUI
import SwiftData
import PhotosUI

struct AddFoodView: View {
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var profile: ProfileStore
    @EnvironmentObject private var health: HealthManager

    @State private var name = ""
    @State private var kcal = 0.0
    @State private var protein = 0.0
    @State private var fat = 0.0
    @State private var carbs = 0.0
    @State private var note = ""
    @State private var micros: [String: Double] = [:]

    // Código de barras
    @State private var showScanner = false
    @State private var barcode: String?
    @State private var per100: Per100?
    @State private var grams = 100.0
    @State private var saveProduct = false

    // Foto + IA
    @State private var photoItem: PhotosPickerItem?
    @State private var image: UIImage?
    @State private var analyzing = false

    @State private var message: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Agregar con") {
                    Button { 
                        if BarcodeScannerView.isReady { showScanner = true }
                        else { message = "El escáner no está disponible (revisa el permiso de cámara)." }
                    } label: { Label("Escanear código de barras", systemImage: "barcode.viewfinder") }

                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Label("Elegir foto de la comida", systemImage: "photo")
                    }
                    if let image {
                        Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 180)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        TextField("Descripción (ej: 2 empanadas de pino, porción grande)",
                                  text: $note, axis: .vertical)
                        Button {
                            Task { await analyze() }
                        } label: {
                            if analyzing { ProgressView() } else { Label("Analizar con IA", systemImage: "sparkles") }
                        }
                        .disabled(analyzing)
                    }
                }

                Section(barcode == nil ? "Alimento" : "Alimento (valores para \(Int(grams)) g)") {
                    TextField("Nombre", text: $name)
                    if barcode != nil {
                        HStack {
                            Text("Gramos")
                            TextField("g", value: $grams, format: .number)
                                .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                        }
                    }
                    numberRow("Calorías (kcal)", $kcal)
                    numberRow("Proteínas (g)", $protein)
                    numberRow("Carbohidratos (g)", $carbs)
                    numberRow("Grasas (g)", $fat)
                    if barcode != nil && per100 == nil {
                        Toggle("Guardar este producto para la próxima vez", isOn: $saveProduct)
                    }
                }

                if let message {
                    Section { Text(message).font(.footnote).foregroundStyle(.secondary) }
                }
            }
            .navigationTitle("Nueva comida")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { Task { await save() } }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .sheet(isPresented: $showScanner) {
                BarcodeScannerView { code in
                    showScanner = false
                    Task { await handle(code: code) }
                }
                .ignoresSafeArea()
            }
            .onChange(of: photoItem) { _, item in
                Task {
                    if let data = try? await item?.loadTransferable(type: Data.self),
                       let img = UIImage(data: data) { image = img }
                }
            }
            .onChange(of: grams) { _, _ in if let p = per100 { apply(p) } }
        }
    }

    private func numberRow(_ title: String, _ value: Binding<Double>) -> some View {
        HStack {
            Text(title)
            TextField("0", value: value, format: .number)
                .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
        }
    }

    private func apply(_ p: Per100) {
        let f = grams / 100
        kcal = (p.kcal * f).rounded()
        protein = (p.protein * f * 10).rounded() / 10
        fat = (p.fat * f * 10).rounded() / 10
        carbs = (p.carbs * f * 10).rounded() / 10
        micros = p.micros.mapValues { $0 * f }
    }

    private func handle(code: String) async {
        barcode = code
        message = nil
        micros = [:]
        let d = FetchDescriptor<CustomProduct>(predicate: #Predicate { $0.barcode == code })
        if let c = try? ctx.fetch(d).first {
            per100 = Per100(name: c.name, kcal: c.kcal100, protein: c.protein100,
                            fat: c.fat100, carbs: c.carbs100)
        } else {
            per100 = await ProductLookup.openFoodFacts(code)
        }
        grams = 100
        if let p = per100 {
            name = p.name
            apply(p)
        } else {
            saveProduct = true
            message = "Producto \(code) no encontrado. Ingresa los valores por 100 g (mira la etiqueta) y quedará guardado para la próxima."
        }
    }

    private func analyze() async {
        guard let image else { return }
        guard !profile.apiKey.isEmpty else {
            message = "Falta la clave de API (pestaña Perfil)."; return
        }
        analyzing = true; message = nil
        defer { analyzing = false }
        do {
            let g = try await PhotoAnalysisService.analyze(image: image, description: note, apiKey: profile.apiKey)
            name = g.name; kcal = g.kcal.rounded()
            protein = g.protein_g.rounded(); fat = g.fat_g.rounded(); carbs = g.carbs_g.rounded(); micros = g.micros ?? [:]
            message = "Estimación aproximada de la IA: revisa y corrige antes de guardar."
        } catch {
            message = error.localizedDescription
        }
    }

    private func save() async {
        var finalName = name.trimmingCharacters(in: .whitespaces)
        if barcode != nil { finalName += " (\(Int(grams)) g)" }

        if let code = barcode, per100 == nil, saveProduct, grams > 0 {
            let f = 100 / grams
            ctx.insert(CustomProduct(barcode: code, name: name, kcal100: kcal * f,
                                     protein100: protein * f, fat100: fat * f, carbs100: carbs * f))
        }
        let source = barcode != nil ? "codigo" : (image != nil ? "foto" : "manual")
        let entry = FoodEntry(name: finalName, kcal: kcal, protein: protein, fat: fat, carbs: carbs,
                              note: note, source: source,
                              photo: image?.resized(maxSide: 500).jpegData(compressionQuality: 0.6),
                              micros: micros)
        ctx.insert(entry)
        await health.save(entry)
        dismiss()
    }
}
