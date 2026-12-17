import SwiftUI
import SwiftData

/// Flujo directo desde el botón de cámara:
/// cámara (foto o código) → descripción → revisar y guardar.
struct CaptureFlowView: View {
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var profile: ProfileStore
    @EnvironmentObject private var health: HealthManager

    enum Step { case camera, describe, review }
    @State private var step: Step = .camera
    @StateObject private var controller = ScannerController()

    @State private var image: UIImage?
    @State private var barcode: String?
    @State private var per100: Per100?
    @State private var desc = ""
    @State private var grams = 100.0

    @State private var name = ""
    @State private var kcal = 0.0
    @State private var protein = 0.0
    @State private var fat = 0.0
    @State private var carbs = 0.0
    @State private var saveProduct = false
    @State private var micros: [String: Double] = [:]

    @State private var busy = false
    @State private var message: String?

    var body: some View {
        switch step {
        case .camera:   cameraStep
        case .describe: describeStep
        case .review:   reviewStep
        }
    }

    // MARK: 1. Cámara

    private var cameraStep: some View {
        ZStack {
            if BarcodeScannerView.isReady {
                CaptureScannerView(controller: controller) { code in
                    Task { await handle(code: code) }
                }
                .ignoresSafeArea()
            } else {
                Color.black.ignoresSafeArea()
                Text("La cámara no está disponible.\nRevisa el permiso en Ajustes.")
                    .foregroundStyle(.white).multilineTextAlignment(.center)
            }
            VStack {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark.circle.fill").font(.title).foregroundStyle(.white)
                    }
                    Spacer()
                }
                Spacer()
                Text("Apunta a un plato o a un código de barras")
                    .font(.footnote).padding(.horizontal, 14).padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
                Button { Task { await shoot() } } label: {
                    Circle().fill(.white).frame(width: 68, height: 68)
                        .padding(5).overlay(Circle().stroke(.white, lineWidth: 4))
                }
                .padding(.bottom, 24)
                if busy { ProgressView().tint(.white) }
            }
            .padding()
        }
    }

    private func shoot() async {
        guard let img = await controller.capture() else { return }
        image = img; barcode = nil; per100 = nil; micros = [:]
        desc = ""; message = nil
        step = .describe
    }

    private func handle(code: String) async {
        busy = true
        defer { busy = false }
        let d = FetchDescriptor<CustomProduct>(predicate: #Predicate { $0.barcode == code })
        if let c = try? ctx.fetch(d).first {
            per100 = Per100(name: c.name, kcal: c.kcal100, protein: c.protein100,
                            fat: c.fat100, carbs: c.carbs100)
        } else {
            per100 = await ProductLookup.openFoodFacts(code)
        }
        barcode = code; image = nil; desc = ""; message = nil; micros = [:]
        step = .describe
    }

    // MARK: 2. Descripción

    private var describeStep: some View {
        NavigationStack {
            Form {
                Section {
                    if let image {
                        Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 220)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    } else if let code = barcode {
                        Label(per100?.name ?? "Código \(code): no está en la base",
                              systemImage: "barcode")
                        if let s = per100?.servingGrams {
                            Text("Una porción = \(Int(s)) g").font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                }
                Section {
                    TextField(barcode != nil ? "Ej: dos porciones de esto"
                                             : "Ej: 200 g de arroz y un tomate",
                              text: $desc, axis: .vertical)
                        .lineLimit(3...6)
                } header: { Text("Descripción") }
                  footer: {
                    Text(barcode != nil
                         ? "Dime cuánto comiste: porciones, unidades o gramos."
                         : "Cuenta qué hay en el plato y cuánto. Ayuda mucho a la estimación.")
                }
                if let message { Section { Text(message).font(.footnote).foregroundStyle(.secondary) } }
            }
            .navigationTitle(barcode != nil ? "Producto" : "Tu plato")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Repetir") { resetToCamera() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if busy { ProgressView() }
                    else { Button("Calcular") { Task { await calculate() } } }
                }
            }
        }
    }

    private func resetToCamera() {
        image = nil; barcode = nil; per100 = nil; message = nil
        step = .camera
    }

    private func calculate() async {
        message = nil
        if barcode != nil {
            if let p = per100 {
                let r = QuantityParser.grams(from: desc, serving: p.servingGrams)
                grams = r.grams; name = p.name; apply(p)
                if r.assumed { message = "No encontré el tamaño de la porción: asumí 100 g por porción. Ajusta los gramos si hace falta." }
            } else {
                name = ""; grams = 100; saveProduct = true
                message = "Producto no encontrado. Ingresa los valores (mira la etiqueta) y quedará guardado para la próxima."
            }
            step = .review
        } else if let image {
            guard !profile.apiKey.isEmpty else {
                message = "Falta la clave de API (pestaña Perfil)."; return
            }
            busy = true
            defer { busy = false }
            do {
                let g = try await PhotoAnalysisService.analyze(image: image, description: desc, apiKey: profile.apiKey)
                name = g.name; kcal = g.kcal.rounded(); protein = g.protein_g.rounded()
                fat = g.fat_g.rounded(); carbs = g.carbs_g.rounded(); micros = g.micros ?? [:]
                message = "Estimación aproximada de la IA: revisa y corrige antes de guardar."
                step = .review
            } catch {
                message = error.localizedDescription
            }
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

    // MARK: 3. Revisar y guardar

    private var reviewStep: some View {
        NavigationStack {
            Form {
                Section("Alimento") {
                    TextField("Nombre", text: $name)
                    if barcode != nil {
                        row("Gramos", $grams)
                    }
                    row("Calorías (kcal)", $kcal)
                    row("Proteínas (g)", $protein)
                    row("Carbohidratos (g)", $carbs)
                    row("Grasas (g)", $fat)
                    if barcode != nil && per100 == nil {
                        Toggle("Guardar este producto para la próxima vez", isOn: $saveProduct)
                    }
                }
                if let message { Section { Text(message).font(.footnote).foregroundStyle(.secondary) } }
            }
            .navigationTitle("Revisa y guarda")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Atrás") { step = .describe } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { Task { await save() } }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onChange(of: grams) { _, _ in if let p = per100 { apply(p) } }
        }
    }

    private func row(_ title: String, _ value: Binding<Double>) -> some View {
        HStack {
            Text(title)
            TextField("0", value: value, format: .number)
                .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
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
        let entry = FoodEntry(name: finalName, kcal: kcal, protein: protein, fat: fat, carbs: carbs,
                              note: desc, source: barcode != nil ? "codigo" : "foto",
                              photo: image?.resized(maxSide: 500).jpegData(compressionQuality: 0.6),
                              micros: micros)
        ctx.insert(entry)
        await health.save(entry)
        dismiss()
    }
}
