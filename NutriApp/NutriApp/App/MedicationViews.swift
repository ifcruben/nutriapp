import SwiftUI
import SwiftData

private func timeText(_ minutes: Int) -> String {
    String(format: "%02d:%02d", minutes / 60, minutes % 60)
}

/// Sección de la pantalla Hoy: cada horario es una fila con su casilla de "tomado".
struct MedicationSection: View {
    @Environment(\.modelContext) private var ctx
    @Query(sort: \Medication.name) private var meds: [Medication]
    @Binding var showAdd: Bool

    @State private var editing: Medication?
    @State private var pendingDelete: Medication?

    struct Slot: Identifiable {
        let med: Medication
        let minutes: Int
        var id: String { med.uid + "|\(minutes)" }
    }

    private var slots: [Slot] {
        meds.flatMap { m in m.times.map { Slot(med: m, minutes: $0) } }.sorted { $0.minutes < $1.minutes }
    }

    var body: some View {
        Section {
            if slots.isEmpty {
                Text("Aún no agregas medicamentos.").foregroundStyle(.secondary)
            }
            ForEach(slots) { s in
                HStack(spacing: 12) {
                    Button { s.med.toggle(s.minutes) } label: {
                        Image(systemName: s.med.isTaken(s.minutes) ? "checkmark.circle.fill" : "circle")
                            .font(.title2)
                            .foregroundStyle(s.med.isTaken(s.minutes) ? Color.green : Color.secondary)
                    }
                    .buttonStyle(.plain)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(s.med.name)
                        if !s.med.dose.isEmpty {
                            Text(s.med.dose).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    if s.med.isTaken(s.minutes) {
                        Text("Tomado").font(.caption.bold()).foregroundStyle(Color.green)
                    }
                    Text(timeText(s.minutes)).font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                }
                .listRowBackground(s.med.isTaken(s.minutes) ? Color.green.opacity(0.15) : nil)
                .swipeActions {
                    Button(role: .destructive) { pendingDelete = s.med } label: {
                        Label("Eliminar", systemImage: "trash")
                    }
                    Button { editing = s.med } label: { Label("Editar", systemImage: "pencil") }
                        .tint(.blue)
                }
            }
            Button { showAdd = true } label: {
                Label("Agregar medicamento", systemImage: "plus.circle")
            }
        } header: {
            Text("Medicamentos de hoy")
        } footer: {
            Text("Es solo un recordatorio. Sigue siempre la indicación de tu médico.")
        }
        .sheet(item: $editing) { m in MedicationEditView(existing: m) }
        .confirmationDialog("¿Eliminar este medicamento y sus recordatorios?",
                            isPresented: Binding(get: { pendingDelete != nil },
                                                 set: { if !$0 { pendingDelete = nil } }),
                            titleVisibility: .visible) {
            Button("Eliminar", role: .destructive) {
                if let m = pendingDelete {
                    let uid = m.uid
                    Task { await NotificationManager.shared.cancel(uid: uid) }
                    ctx.delete(m)
                }
                pendingDelete = nil
            }
        }
    }
}

struct MedicationEditView: View {
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss

    let existing: Medication?
    @State private var name: String
    @State private var dose: String
    @State private var times: [Date]

    init(existing: Medication?) {
        self.existing = existing
        _name = State(initialValue: existing?.name ?? "")
        _dose = State(initialValue: existing?.dose ?? "")
        let mins = (existing?.times.isEmpty == false) ? existing!.times : [8 * 60]
        _times = State(initialValue: mins.map { Self.date(fromMinutes: $0) })
    }

    private static func date(fromMinutes m: Int) -> Date {
        Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: .now) ?? .now
    }

    private static func minutes(from d: Date) -> Int {
        let c = Calendar.current.dateComponents([.hour, .minute], from: d)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Nombre del medicamento", text: $name)
                    TextField("Dosis (opcional, ej: 1 comprimido)", text: $dose)
                }
                Section {
                    ForEach(times.indices, id: \.self) { i in
                        DatePicker("Hora \(i + 1)", selection: $times[i], displayedComponents: .hourAndMinute)
                    }
                    .onDelete { if times.count > 1 { times.remove(atOffsets: $0) } }
                    Button { times.append(Self.date(fromMinutes: 20 * 60)) } label: {
                        Label("Agregar otro horario", systemImage: "plus.circle")
                    }
                } header: { Text("Horarios diarios") }
                  footer: { Text("Recibirás una notificación todos los días a cada hora. Desliza un horario para quitarlo.") }
            }
            .navigationTitle(existing == nil ? "Nuevo medicamento" : "Editar medicamento")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { save() }.disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func save() {
        let n = name.trimmingCharacters(in: .whitespaces)
        let d = dose.trimmingCharacters(in: .whitespaces)
        let mins = Array(Set(times.map(Self.minutes(from:)))).sorted()
        let med: Medication
        if let e = existing {
            med = e
            e.name = n; e.dose = d; e.times = mins
        } else {
            med = Medication(name: n, dose: d, times: mins)
            ctx.insert(med)
        }
        let uid = med.uid
        Task { await NotificationManager.shared.schedule(uid: uid, name: n, dose: d, times: mins) }
        dismiss()
    }
}
