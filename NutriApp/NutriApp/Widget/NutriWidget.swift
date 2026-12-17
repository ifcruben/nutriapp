import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Intent interactivo para marcar/desmarcar ejercicios desde el widget

struct ToggleExerciseIntent: AppIntent {
    static var title: LocalizedStringResource = "Marcar ejercicio"
    static var description = IntentDescription("Marca o desmarca un ejercicio de la rutina del día.")

    @Parameter(title: "ID del ejercicio")
    var exerciseID: String

    init() {}
    init(exerciseID: String) {
        self.exerciseID = exerciseID
    }

    func perform() async throws -> some IntentResult {
        SharedStore.toggleExerciseFromWidget(exerciseID: exerciseID)
        return .result()
    }
}

// MARK: - Widget pequeño: Macros (el original)

struct MacroEntry: TimelineEntry {
    let date: Date
    let snap: DaySnapshot
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> MacroEntry { MacroEntry(date: .now, snap: .empty) }
    func getSnapshot(in context: Context, completion: @escaping (MacroEntry) -> Void) {
        completion(MacroEntry(date: .now, snap: SharedStore.load()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<MacroEntry>) -> Void) {
        let e = MacroEntry(date: .now, snap: SharedStore.load())
        completion(Timeline(entries: [e], policy: .after(.now.addingTimeInterval(30 * 60))))
    }
}

/// Una fila: título + valor/meta arriba, barra horizontal abajo.
struct BarRow: View {
    let title: String
    let value: Double
    let goal: Double
    let unit: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title).font(.system(size: 11, weight: .semibold))
                Spacer()
                Text("\(Int(value))/\(Int(goal))\(unit)")
                    .font(.system(size: 10, design: .rounded))
                    .foregroundStyle(.secondary)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(color.opacity(0.2))
                    Capsule().fill(color)
                        .frame(width: g.size.width * min(value / max(goal, 1), 1))
                }
            }
            .frame(height: 6)
        }
    }
}

struct NutriWidgetView: View {
    let entry: MacroEntry

    var body: some View {
        let s = entry.snap
        VStack(spacing: 7) {
            BarRow(title: "Kcal", value: s.kcal, goal: s.kcalGoal, unit: "", color: .orange)
            BarRow(title: "Prot", value: s.protein, goal: s.proteinGoal, unit: "g", color: .red)
            BarRow(title: "Carb", value: s.carbs, goal: s.carbsGoal, unit: "g", color: .blue)
            BarRow(title: "Grasa", value: s.fat, goal: s.fatGoal, unit: "g", color: .yellow)
        }
    }
}

struct NutriWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NutriWidget", provider: Provider()) { entry in
            NutriWidgetView(entry: entry)
                .widgetURL(URL(string: "nutriapp://camara"))   // al tocarlo abre la cámara
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Mis macros")
        .description("Calorías, proteínas, carbohidratos y grasas de hoy.")
        .supportedFamilies([.systemSmall])
    }
}

// MARK: - Widget grande: Rutina del día con checklist interactivo

struct RoutineEntry: TimelineEntry {
    let date: Date
    let snap: RoutineSnapshot
}

struct RoutineProvider: TimelineProvider {
    func placeholder(in context: Context) -> RoutineEntry {
        RoutineEntry(
            date: .now,
            snap: RoutineSnapshot(
                date: .now,
                activeIndex: 0,
                routineName: "Rutina 1",
                totalRoutines: 3,
                exercises: [
                    WidgetExercise(id: "1", name: "Press banca", detail: "60 kg · 3×10", isDone: true),
                    WidgetExercise(id: "2", name: "Remo en polea", detail: "50 kg · 3×12 · Neutro", isDone: false),
                    WidgetExercise(id: "3", name: "Sentadilla búlgara", detail: "20 kg · 3×10", isDone: false)
                ]
            )
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (RoutineEntry) -> Void) {
        completion(RoutineEntry(date: .now, snap: SharedStore.currentRoutineSnapshot()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<RoutineEntry>) -> Void) {
        let now = Date.now
        let snap = SharedStore.currentRoutineSnapshot()
        let entry = RoutineEntry(date: now, snap: snap)
        // Recargar al inicio del próximo día para rotar automáticamente a la siguiente rutina
        let tomorrow = Calendar.current.startOfDay(for: Calendar.current.date(byAdding: .day, value: 1, to: now) ?? now.addingTimeInterval(3600))
        completion(Timeline(entries: [entry], policy: .after(tomorrow)))
    }
}

struct RoutineWidgetView: View {
    let entry: RoutineEntry

    var body: some View {
        let s = entry.snap
        let done = s.exercises.filter(\.isDone).count
        let total = s.exercises.count
        let allDone = total > 0 && done == total

        VStack(alignment: .leading, spacing: 8) {
            // Encabezado
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(s.routineName)
                        .font(.headline.bold())
                        .lineLimit(1)
                    if total > 0 {
                        Text(allDone ? "¡Completada! Mañana toca la siguiente" : "\(done) de \(total) ejercicios hechos")
                            .font(.caption2)
                            .foregroundStyle(allDone ? Color.green : Color.secondary)
                    }
                }
                Spacer()
                if total > 0 {
                    Text("\(done)/\(total)")
                        .font(.caption.monospacedDigit().bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(allDone ? Color.green.opacity(0.2) : Color.accentColor.opacity(0.15))
                        .foregroundStyle(allDone ? Color.green : Color.accentColor)
                        .clipShape(Capsule())
                }
            }

            if total > 0 {
                ProgressView(value: Double(done), total: Double(max(total, 1)))
                    .tint(allDone ? .green : .accentColor)
            }

            if s.exercises.isEmpty {
                Spacer()
                HStack {
                    Spacer()
                    VStack(spacing: 6) {
                        Image(systemName: "figure.strengthtraining.traditional")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text("Abre NutriApp para crear tus rutinas")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    Spacer()
                }
                Spacer()
            } else {
                // Mostrar hasta 7 ejercicios cómodamente en el widget grande
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(s.exercises.prefix(7)) { ex in
                        Button(intent: ToggleExerciseIntent(exerciseID: ex.id)) {
                            HStack(spacing: 8) {
                                Image(systemName: ex.isDone ? "checkmark.circle.fill" : "circle")
                                    .font(.body)
                                    .foregroundStyle(ex.isDone ? Color.green : Color.secondary)
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(ex.name)
                                        .font(.subheadline.weight(.medium))
                                        .strikethrough(ex.isDone)
                                        .foregroundStyle(ex.isDone ? Color.secondary : Color.primary)
                                        .lineLimit(1)
                                    if !ex.detail.isEmpty {
                                        Text(ex.detail)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                }
                                Spacer()
                            }
                            .padding(.vertical, 3)
                            .padding(.horizontal, 6)
                            .background(ex.isDone ? Color.green.opacity(0.12) : Color.secondary.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                    }
                }
                if total > 7 {
                    Text("+ \(total - 7) ejercicios más en la app")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
        }
        .padding(.vertical, 2)
    }
}

struct RoutineWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RoutineWidget", provider: RoutineProvider()) { entry in
            RoutineWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Rutina del día")
        .description("Lista de ejercicios por hacer hoy. Márcalos y al día siguiente avanzará a la siguiente rutina.")
        .supportedFamilies([.systemLarge])
    }
}

// MARK: - Bundle con ambos widgets

@main
struct NutriWidgetBundle: WidgetBundle {
    var body: some Widget {
        NutriWidget()
        RoutineWidget()
    }
}
