import SwiftUI
import SwiftData

private func fmtKg(_ v: Double) -> String {
    v.formatted(.number.precision(.fractionLength(0...1)))
}

struct ExerciseView: View {
    @Environment(\.modelContext) private var ctx
    @Query(sort: \Routine.index) private var routines: [Routine]

    @State private var selected = 0
    @State private var showAdd = false
    @State private var editing: ExerciseItem?
    @State private var showRename = false
    @State private var newName = ""
    @State private var confirmDelete = false

    private var current: Routine? { routines.indices.contains(selected) ? routines[selected] : nil }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                chips
                if let r = current {
                    routineList(r)
                } else {
                    ContentUnavailableView {
                        Label("Sin rutinas", systemImage: "figure.strengthtraining.traditional")
                    } description: {
                        Text("Crea tu primera rutina (hasta 7).")
                    } actions: {
                        Button("Crear Rutina 1") { addRoutine() }.buttonStyle(.borderedProminent)
                    }
                }
            }
            .navigationTitle("Ejercicios")
            .onAppear { syncFromWidget(); syncToWidget() }
            .onChange(of: routines.count) { _, _ in syncToWidget() }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button("Renombrar rutina", systemImage: "pencil") {
                            newName = current?.name ?? ""; showRename = true
                        }
                        Button("Desmarcar todo", systemImage: "arrow.uturn.backward") {
                            current?.exercises.forEach { $0.doneDate = nil }
                            syncToWidget()
                        }
                        Button("Eliminar rutina", systemImage: "trash", role: .destructive) {
                            confirmDelete = true
                        }
                    } label: { Image(systemName: "ellipsis.circle") }
                    .disabled(current == nil)
                }
            }
            .alert("Renombrar rutina", isPresented: $showRename) {
                TextField("Nombre", text: $newName)
                Button("Guardar") {
                    let n = newName.trimmingCharacters(in: .whitespaces)
                    if !n.isEmpty { current?.name = n; syncToWidget() }
                }
                Button("Cancelar", role: .cancel) {}
            }
            .confirmationDialog("¿Eliminar esta rutina y sus ejercicios?", isPresented: $confirmDelete,
                                titleVisibility: .visible) {
                Button("Eliminar", role: .destructive) { deleteCurrentRoutine() }
            }
            .sheet(isPresented: $showAdd, onDismiss: { syncToWidget() }) {
                if let r = current { ExerciseEditView(routine: r, existing: nil) }
            }
            .sheet(item: $editing, onDismiss: { syncToWidget() }) { ex in
                if let r = ex.routine { ExerciseEditView(routine: r, existing: ex) }
            }
        }
    }

    // MARK: Sincronización con el Widget Grande

    private func syncFromWidget() {
        let pending = SharedStore.consumePendingToggles()
        guard !pending.isEmpty else { return }
        for r in routines {
            for ex in r.exercises {
                let id = "\(r.index)-\(ex.order)-\(ex.name)"
                if let done = pending[id] {
                    ex.doneDate = done ? .now : nil
                }
            }
        }
    }

    private func syncToWidget() {
        let stored = routines.sorted { $0.index < $1.index }.map { r in
            StoredRoutine(
                id: "routine-\(r.index)",
                index: r.index,
                name: r.name,
                exercises: r.sortedExercises.map { ex in
                    let detail: String
                    if ex.kind == ExerciseKind.cardio.rawValue {
                        detail = "\(fmtKg(ex.minutes)) min · \(fmtKg(ex.km)) km"
                    } else {
                        let gripPart = ex.grip.isEmpty ? "" : " · \(ex.grip)"
                        detail = "\(fmtKg(ex.weightKg)) kg · \(ex.sets)×\(ex.reps)\(gripPart)"
                    }
                    return WidgetExercise(
                        id: "\(r.index)-\(ex.order)-\(ex.name)",
                        name: ex.name,
                        detail: detail,
                        isDone: ex.isDoneToday
                    )
                }
            )
        }
        SharedStore.saveRoutines(stored)
    }

    // MARK: Rutinas (hasta 7)

    private var chips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(routines.enumerated()), id: \.element.persistentModelID) { i, r in
                    Button { selected = i } label: {
                        Text(r.name)
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .background(selected == i ? Color.accentColor : Color(.secondarySystemBackground))
                            .foregroundStyle(selected == i ? Color.white : Color.primary)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
                if routines.count < 7 {
                    Button { addRoutine() } label: {
                        Label("Rutina", systemImage: "plus")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal).padding(.vertical, 8)
        }
    }

    private func addRoutine() {
        guard routines.count < 7 else { return }
        let r = Routine(name: "Rutina \(routines.count + 1)", index: routines.count)
        ctx.insert(r)
        selected = routines.count
        syncToWidget()
    }

    private func deleteCurrentRoutine() {
        guard let r = current else { return }
        ctx.delete(r)
        for (i, x) in routines.filter({ $0 !== r }).enumerated() { x.index = i }
        selected = 0
        syncToWidget()
    }

    // MARK: Lista de ejercicios

    private func routineList(_ r: Routine) -> some View {
        let items = r.sortedExercises
        let done = items.filter(\.isDoneToday).count
        return List {
            Section {
                ProgressView(value: Double(done), total: Double(max(items.count, 1)))
                Text("\(done) de \(items.count) hechos hoy")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section("Ejercicios") {
                ForEach(items) { ex in
                    ExerciseRow(item: ex, onChange: { syncToWidget() }, onEdit: { editing = ex })
                        .listRowBackground(ex.isDoneToday ? Color.green.opacity(0.15) : nil)
                }
                .onDelete { idx in
                    for i in idx { ctx.delete(items[i]) }
                    syncToWidget()
                }
                Button { showAdd = true } label: {
                    Label("Agregar ejercicio", systemImage: "plus.circle")
                }
            }
        }
    }
}

struct ExerciseRow: View {
    @Bindable var item: ExerciseItem
    var onChange: () -> Void
    var onEdit: () -> Void

    @State private var isUnlocked = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Button {
                    item.doneDate = item.isDoneToday ? nil : .now
                    onChange()
                } label: {
                    Image(systemName: item.isDoneToday ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundStyle(item.isDoneToday ? Color.green : Color.secondary)
                }
                .buttonStyle(.plain)

                Text(item.name).font(.headline)
                Spacer()

                if item.isDoneToday {
                    Text("Hecho").font(.caption.bold()).foregroundStyle(Color.green)
                }

                // Botón para habilitar/bloquear modificación de peso, repeticiones y agarre
                Button {
                    withAnimation(.snappy) { isUnlocked.toggle() }
                    if !isUnlocked { onChange() }
                } label: {
                    Image(systemName: isUnlocked ? "lock.open.fill" : "slider.horizontal.3")
                        .font(.subheadline)
                        .padding(6)
                        .background(isUnlocked ? Color.accentColor.opacity(0.18) : Color(.tertiarySystemFill))
                        .foregroundStyle(isUnlocked ? Color.accentColor : Color.secondary)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isUnlocked ? "Bloquear modificación" : "Habilitar modificación")

                Button(action: onEdit) { Image(systemName: "pencil") }.buttonStyle(.plain)
                    .foregroundStyle(Color.accentColor)
            }

            if isUnlocked {
                if item.kind == ExerciseKind.cardio.rawValue { cardioControls } else { strengthControls }
            } else {
                summaryView
            }
        }
        .padding(.vertical, 4)
    }

    private var summaryView: some View {
        HStack(spacing: 12) {
            if item.kind == ExerciseKind.cardio.rawValue {
                Label("\(fmtKg(item.minutes)) min", systemImage: "clock")
                Label("\(fmtKg(item.km)) km", systemImage: "figure.run")
            } else {
                Text("\(fmtKg(item.weightKg)) kg").font(.subheadline.weight(.semibold))
                Text("·").foregroundStyle(.secondary)
                Text("\(item.sets) × \(item.reps)").font(.subheadline)
                if !item.grip.isEmpty {
                    Text("·").foregroundStyle(.secondary)
                    Text(item.grip).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
        .font(.subheadline)
        .foregroundStyle(.secondary)
    }

    private var strengthControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                roundButton("minus.circle.fill") { item.weightKg = max(0, item.weightKg - 2.5); onChange() }
                Text("\(fmtKg(item.weightKg)) kg")
                    .font(.system(.title3, design: .rounded).bold())
                    .frame(minWidth: 84)
                roundButton("plus.circle.fill") { item.weightKg += 2.5; onChange() }
            }
            HStack(spacing: 16) {
                counter("Series", $item.sets, 1...10)
                counter("Reps por serie", $item.reps, 1...60)
            }
            Text("Agarre").font(.caption).foregroundStyle(.secondary)
            GripPicker(selection: Binding(
                get: { item.grip },
                set: { item.grip = $0; onChange() }
            ))
        }
    }

    private var cardioControls: some View {
        HStack(spacing: 8) {
            Text("Tiempo").font(.caption).foregroundStyle(.secondary)
            TextField("0", value: $item.minutes, format: .number)
                .keyboardType(.decimalPad).textFieldStyle(.roundedBorder).frame(width: 60)
            Text("min").font(.caption)
            Spacer()
            Text("Distancia").font(.caption).foregroundStyle(.secondary)
            TextField("0", value: $item.km, format: .number)
                .keyboardType(.decimalPad).textFieldStyle(.roundedBorder).frame(width: 60)
            Text("km").font(.caption)
        }
    }

    private func roundButton(_ icon: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: icon).font(.title2) }
            .buttonStyle(.plain).foregroundStyle(Color.accentColor)
    }

    private func counter(_ title: String, _ value: Binding<Int>, _ range: ClosedRange<Int>) -> some View {
        HStack(spacing: 6) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            roundButton("minus.circle") { value.wrappedValue = max(range.lowerBound, value.wrappedValue - 1); onChange() }
            Text("\(value.wrappedValue)").font(.body.bold()).frame(minWidth: 22)
            roundButton("plus.circle") { value.wrappedValue = min(range.upperBound, value.wrappedValue + 1); onChange() }
        }
    }
}

struct ExerciseEditView: View {
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss

    let routine: Routine
    let existing: ExerciseItem?

    @State private var kind: ExerciseKind
    @State private var name: String
    @State private var grip: String
    @State private var weight: Double
    @State private var sets: Int
    @State private var reps: Int
    @State private var cardio: CardioType
    @State private var minutes: Double
    @State private var km: Double
    @FocusState private var nameFocused: Bool

    init(routine: Routine, existing: ExerciseItem?) {
        self.routine = routine
        self.existing = existing
        let k = existing.flatMap { ExerciseKind(rawValue: $0.kind) } ?? .strength
        _kind = State(initialValue: k)
        _name = State(initialValue: k == .cardio ? "" : (existing?.name ?? ""))
        _grip = State(initialValue: existing?.grip ?? "")
        _weight = State(initialValue: existing?.weightKg ?? 20)
        _sets = State(initialValue: existing?.sets ?? 3)
        _reps = State(initialValue: existing?.reps ?? 12)
        _cardio = State(initialValue: existing.flatMap { CardioType(rawValue: $0.name) } ?? .treadmillWalk)
        _minutes = State(initialValue: existing?.minutes ?? 30)
        _km = State(initialValue: existing?.km ?? 0)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Tipo", selection: $kind) {
                        ForEach(ExerciseKind.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }

                if kind == .cardio {
                    Section("Cardio") {
                        Picker("Actividad", selection: $cardio) {
                            ForEach(CardioType.allCases) { Text($0.rawValue).tag($0) }
                        }
                        row("Tiempo (min)", $minutes)
                        row("Distancia (km)", $km)
                    }
                } else {
                    Section("Ejercicio") {
                        TextField("Nombre (ej: Press banca)", text: $name).focused($nameFocused)
                        NavigationLink {
                            ExercisePickerView(onPick: { picked in
                                name = picked
                                if kind != .cardio { kind = ExerciseCatalog.isPulley(picked) ? .pulley : .strength }
                            }, onCreate: { typed in
                                name = typed
                                Task {
                                    try? await Task.sleep(nanoseconds: 450_000_000)
                                    nameFocused = true
                                }
                            })
                        } label: {
                            Text("Elegir de la lista (\(ExerciseCatalog.all.count) ejercicios)")
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Agarre").font(.caption).foregroundStyle(.secondary)
                            GripPicker(selection: $grip)
                        }
                    }
                    Section("Carga") {
                        Stepper(value: $weight, in: 0...500, step: 2.5) {
                            Text("Peso: \(fmtKg(weight)) kg")
                        }
                        Stepper("Series: \(sets)", value: $sets, in: 1...10)
                        Stepper("Repeticiones por serie: \(reps)", value: $reps, in: 1...60)
                    }
                }
            }
            .navigationTitle(existing == nil ? "Nuevo ejercicio" : "Editar ejercicio")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { save() }.disabled(kind != .cardio && name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func row(_ title: String, _ value: Binding<Double>) -> some View {
        HStack {
            Text(title)
            TextField("0", value: value, format: .number)
                .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
        }
    }

    private func save() {
        let finalName = kind == .cardio ? cardio.rawValue : name.trimmingCharacters(in: .whitespaces)
        let item: ExerciseItem
        if let e = existing {
            item = e
        } else {
            let next = (routine.exercises.map(\.order).max() ?? -1) + 1
            item = ExerciseItem(name: finalName, kind: kind.rawValue, order: next)
            ctx.insert(item)
            item.routine = routine
        }
        item.name = finalName
        item.kind = kind.rawValue
        if kind == .cardio {
            item.minutes = minutes; item.km = km; item.grip = ""
        } else {
            item.grip = grip; item.weightKg = weight; item.sets = sets; item.reps = reps
        }
        dismiss()
    }
}

/// Lista completa con buscador y secciones por zona del cuerpo.
struct ExercisePickerView: View {
    @Environment(\.dismiss) private var dismiss
    let onPick: (String) -> Void
    let onCreate: (String) -> Void
    @State private var query = ""

    init(onPick: @escaping (String) -> Void, onCreate: @escaping (String) -> Void) {
        self.onPick = onPick
        self.onCreate = onCreate
    }

    var body: some View {
        List {
            Section {
                Button {
                    onCreate(query.trimmingCharacters(in: .whitespaces))
                    dismiss()
                } label: {
                    Label(query.trimmingCharacters(in: .whitespaces).isEmpty
                          ? "Crear ejercicio nuevo"
                          : "Crear «\(query.trimmingCharacters(in: .whitespaces))»",
                          systemImage: "plus.circle.fill")
                        .font(.headline)
                }
            } footer: {
                Text("Escribe tu propio nombre, agarre, kilos, series y repeticiones.")
            }
            ForEach(ExerciseCatalog.groups, id: \.name) { g in
                let items = g.exercises.filter { query.isEmpty || $0.localizedStandardContains(query) }
                if !items.isEmpty {
                    Section(g.name) {
                        ForEach(items, id: \.self) { n in
                            Button(n) { onPick(n); dismiss() }.foregroundStyle(.primary)
                        }
                    }
                }
            }
        }
        .searchable(text: $query, prompt: "Buscar ejercicio")
        .navigationTitle("Ejercicios")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Selector de agarre con dibujo: toca uno para elegirlo; tócalo otra vez para quitarlo.
struct GripPicker: View {
    @Binding var selection: String

    var body: some View {
        HStack(spacing: 10) {
            ForEach(Grip.allCases) { g in
                let on = selection == g.rawValue
                Button { selection = on ? "" : g.rawValue } label: {
                    VStack(spacing: 2) {
                        Text(g.emoji).font(.title2)
                        Text(g.rawValue).font(.caption2.weight(on ? .bold : .regular))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(on ? Color.accentColor.opacity(0.2) : Color(.tertiarySystemFill))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10)
                        .stroke(on ? Color.accentColor : Color.clear, lineWidth: 2))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(g.rawValue): \(g.detail)")
            }
        }
    }
}
