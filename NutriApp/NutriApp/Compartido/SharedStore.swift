import Foundation
import WidgetKit

// Este archivo debe pertenecer a los targets de la app Y del widget.

struct DaySnapshot: Codable {
    var date: Date
    var kcal: Double, protein: Double, carbs: Double, fat: Double
    var kcalGoal: Double, proteinGoal: Double, carbsGoal: Double, fatGoal: Double

    static let empty = DaySnapshot(date: .now, kcal: 0, protein: 0, carbs: 0, fat: 0,
                                   kcalGoal: 2000, proteinGoal: 120, carbsGoal: 200, fatGoal: 60)
}

struct WidgetExercise: Codable, Identifiable {
    var id: String
    var name: String
    var detail: String
    var isDone: Bool
}

struct RoutineSnapshot: Codable {
    var date: Date
    var activeIndex: Int
    var routineName: String
    var totalRoutines: Int
    var exercises: [WidgetExercise]

    static let empty = RoutineSnapshot(
        date: .now,
        activeIndex: 0,
        routineName: "Sin rutinas",
        totalRoutines: 0,
        exercises: []
    )
}

struct StoredRoutine: Codable, Identifiable {
    var id: String
    var index: Int
    var name: String
    var exercises: [WidgetExercise]
}

enum SharedStore {
    // CAMBIA esto por tu App Group real (ver README).
    static let groupID = "group.com.tuusuario.nutri"
    private static let key = "daySnapshot"
    private static let routinesKey = "storedRoutines"
    private static let activeRoutineKey = "activeRoutineState"
    private static let pendingTogglesKey = "pendingWidgetToggles"

    static var defaults: UserDefaults { UserDefaults(suiteName: groupID) ?? .standard }

    static func save(_ s: DaySnapshot) {
        if let d = try? JSONEncoder().encode(s) { defaults.set(d, forKey: key) }
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func load() -> DaySnapshot {
        guard let d = defaults.data(forKey: key),
              let s = try? JSONDecoder().decode(DaySnapshot.self, from: d) else { return .empty }
        if Calendar.current.isDateInToday(s.date) { return s }
        var z = s            // día nuevo: mantiene metas, consumo en cero
        z.kcal = 0; z.protein = 0; z.carbs = 0; z.fat = 0
        return z
    }

    // MARK: - Rutinas para el Widget Grande

    private struct ActiveState: Codable {
        var index: Int
        var lastDate: Date
        var completedToday: Bool
    }

    static func saveRoutines(_ list: [StoredRoutine]) {
        let sorted = list.sorted { $0.index < $1.index }
        if let d = try? JSONEncoder().encode(sorted) {
            defaults.set(d, forKey: routinesKey)
        }
        // Actualizar estado si aún no existe o si el índice se salió de rango
        var state = loadActiveState()
        if sorted.isEmpty {
            state = ActiveState(index: 0, lastDate: .now, completedToday: false)
        } else {
            if state.index >= sorted.count { state.index = 0 }
            let current = sorted[state.index]
            let allDone = !current.exercises.isEmpty && current.exercises.allSatisfy(\.isDone)
            if allDone && Calendar.current.isDateInToday(state.lastDate) {
                state.completedToday = true
            }
        }
        saveActiveState(state)
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func loadRoutines() -> [StoredRoutine] {
        guard let d = defaults.data(forKey: routinesKey),
              let list = try? JSONDecoder().decode([StoredRoutine].self, from: d) else { return [] }
        return list.sorted { $0.index < $1.index }
    }

    private static func loadActiveState() -> ActiveState {
        guard let d = defaults.data(forKey: activeRoutineKey),
              let s = try? JSONDecoder().decode(ActiveState.self, from: d) else {
            return ActiveState(index: 0, lastDate: .now, completedToday: false)
        }
        return s
    }

    private static func saveActiveState(_ s: ActiveState) {
        if let d = try? JSONEncoder().encode(s) {
            defaults.set(d, forKey: activeRoutineKey)
        }
    }

    /// Devuelve la rutina que corresponde mostrar hoy.
    /// Si la rutina de ayer se completó (o si ya pasó a un día nuevo habiéndose completado),
    /// avanza automáticamente a la siguiente rutina y desmarca los ejercicios.
    static func currentRoutineSnapshot() -> RoutineSnapshot {
        var list = loadRoutines()
        guard !list.isEmpty else { return .empty }

        var state = loadActiveState()
        let isToday = Calendar.current.isDateInToday(state.lastDate)

        if !isToday {
            let current = list[min(state.index, list.count - 1)]
            let wasCompleted = state.completedToday || (!current.exercises.isEmpty && current.exercises.allSatisfy(\.isDone))
            if wasCompleted {
                state.index = (state.index + 1) % list.count
            }
            // Al cambiar de día, limpiamos los checks en la vista del widget para el nuevo día
            for i in list.indices {
                for j in list[i].exercises.indices {
                    list[i].exercises[j].isDone = false
                }
            }
            state.lastDate = .now
            state.completedToday = false
            if let d = try? JSONEncoder().encode(list) {
                defaults.set(d, forKey: routinesKey)
            }
            saveActiveState(state)
        }

        let safeIdx = min(state.index, list.count - 1)
        let r = list[safeIdx]
        return RoutineSnapshot(
            date: .now,
            activeIndex: safeIdx,
            routineName: r.name,
            totalRoutines: list.count,
            exercises: r.exercises
        )
    }

    /// Marca o desmarca un ejercicio directamente desde el widget interactivo.
    static func toggleExerciseFromWidget(exerciseID: String) {
        var list = loadRoutines()
        guard !list.isEmpty else { return }

        var state = loadActiveState()
        let safeIdx = min(state.index, list.count - 1)
        guard let exIdx = list[safeIdx].exercises.firstIndex(where: { $0.id == exerciseID }) else { return }

        let newValue = !list[safeIdx].exercises[exIdx].isDone
        list[safeIdx].exercises[exIdx].isDone = newValue

        let allDone = !list[safeIdx].exercises.isEmpty && list[safeIdx].exercises.allSatisfy(\.isDone)
        state.lastDate = .now
        state.completedToday = allDone

        if let d = try? JSONEncoder().encode(list) {
            defaults.set(d, forKey: routinesKey)
        }
        saveActiveState(state)

        // Registrar cambio pendiente para sincronizar con SwiftData cuando se abra la app
        var pending = (defaults.dictionary(forKey: pendingTogglesKey) as? [String: Bool]) ?? [:]
        pending[exerciseID] = newValue
        defaults.set(pending, forKey: pendingTogglesKey)

        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Consume los cambios hechos desde el widget para aplicarlos en SwiftData.
    static func consumePendingToggles() -> [String: Bool] {
        guard let pending = defaults.dictionary(forKey: pendingTogglesKey) as? [String: Bool], !pending.isEmpty else {
            return [:]
        }
        defaults.removeObject(forKey: pendingTogglesKey)
        return pending
    }
}
