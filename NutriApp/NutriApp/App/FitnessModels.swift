import Foundation
import SwiftData

enum ExerciseKind: String, CaseIterable, Identifiable {
    case strength = "Fuerza"
    case pulley = "Polea"
    case cardio = "Cardio"
    var id: String { rawValue }
}

enum CardioType: String, CaseIterable, Identifiable {
    case stair = "Escaladora"
    case treadmillRun = "Trotadora"
    case treadmillWalk = "Caminadora"
    case elliptical = "Elíptica"
    case bike = "Bicicleta estática"
    case roadBike = "Ruta en bicicleta"
    case streetRun = "Trote en calle"
    var id: String { rawValue }
}

@Model
final class Routine {
    var name: String
    var index: Int
    @Relationship(deleteRule: .cascade, inverse: \ExerciseItem.routine)
    var exercises: [ExerciseItem] = []

    init(name: String, index: Int) {
        self.name = name
        self.index = index
    }

    var sortedExercises: [ExerciseItem] { exercises.sorted { $0.order < $1.order } }
}

@Model
final class ExerciseItem {
    var name: String
    var kind: String                 // ExerciseKind.rawValue
    var order: Int
    var weightKg: Double = 0
    var grip: String = ""
    var sets: Int = 3
    var reps: Int = 12               // repeticiones por serie
    var minutes: Double = 0          // cardio
    var km: Double = 0               // cardio
    var doneDate: Date?              // se considera "hecho" solo si es de hoy
    var routine: Routine?

    init(name: String, kind: String, order: Int) {
        self.name = name
        self.kind = kind
        self.order = order
    }

    var isDoneToday: Bool {
        if let d = doneDate { return Calendar.current.isDateInToday(d) }
        return false
    }
}

@Model
final class Medication {
    var uid: String = UUID().uuidString
    var name: String
    var dose: String = ""
    var times: [Int] = []            // minutos desde la medianoche (ej: 8:30 = 510)
    var takenKeys: [String] = []     // "aaaa-MM-dd|minutos" de las tomas marcadas

    init(name: String, dose: String, times: [Int]) {
        self.name = name
        self.dose = dose
        self.times = times
    }

    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func key(minutes: Int, on date: Date = .now) -> String {
        "\(dayFormatter.string(from: date))|\(minutes)"
    }

    func isTaken(_ minutes: Int) -> Bool { takenKeys.contains(Medication.key(minutes: minutes)) }

    func toggle(_ minutes: Int) {
        let k = Medication.key(minutes: minutes)
        if let i = takenKeys.firstIndex(of: k) { takenKeys.remove(at: i) } else { takenKeys.append(k) }
        if takenKeys.count > 300 { takenKeys.removeFirst(takenKeys.count - 300) }
    }
}

/// Los 3 tipos de agarre, cada uno con su dibujo (emoji).
enum Grip: String, CaseIterable, Identifiable {
    case pronado = "Pronado"
    case supino = "Supino"
    case neutro = "Neutro"

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .pronado: return "🫳"   // palma hacia abajo
        case .supino:  return "🫴"   // palma hacia arriba
        case .neutro:  return "🫱"   // palmas enfrentadas
        }
    }

    var detail: String {
        switch self {
        case .pronado: return "Palmas hacia abajo"
        case .supino:  return "Palmas hacia arriba"
        case .neutro:  return "Palmas enfrentadas"
        }
    }
}
