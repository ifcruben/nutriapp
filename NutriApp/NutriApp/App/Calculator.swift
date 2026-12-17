import Foundation

struct Targets {
    var bmr: Double
    var tdee: Double
    var kcal: Double
    var protein: Double
    var fat: Double
    var carbs: Double
    var bmi: Double
}

enum Activity: Double, CaseIterable, Identifiable {
    case sedentary = 1.2, light = 1.375, moderate = 1.55, high = 1.725
    var id: Double { rawValue }
    var label: String {
        switch self {
        case .sedentary: return "Sedentario (poco o nada de ejercicio)"
        case .light:     return "Ligero (1–3 días/semana)"
        case .moderate:  return "Moderado (3–5 días/semana)"
        case .high:      return "Alto (6–7 días/semana)"
        }
    }
}

enum Calculator {
    /// Mifflin-St Jeor + déficit según ritmo semanal de baja (kg/semana).
    static func targets(age: Int, isMale: Bool, weight: Double, height: Double,
                        activity: Double, weeklyLoss: Double) -> Targets {
        let bmr = 10 * weight + 6.25 * height - 5 * Double(age) + (isMale ? 5 : -161)
        let tdee = bmr * activity
        let dailyDeficit = weeklyLoss * 7700 / 7
        let floorKcal: Double = isMale ? 1500 : 1200      // piso de seguridad
        let kcal = max(tdee - dailyDeficit, floorKcal)

        let protein = 1.8 * weight                         // g (alta para conservar músculo)
        let fat = 0.25 * kcal / 9
        let carbs = max(0, (kcal - protein * 4 - fat * 9) / 4)
        let m = height / 100
        let bmi = m > 0 ? weight / (m * m) : 0
        return Targets(bmr: bmr, tdee: tdee, kcal: kcal, protein: protein,
                       fat: fat, carbs: carbs, bmi: bmi)
    }
}

final class ProfileStore: ObservableObject {
    @AppStorage("age") var age: Int = 30
    @AppStorage("isMale") var isMale: Bool = true
    @AppStorage("weight") var weight: Double = 80
    @AppStorage("height") var height: Double = 170
    @AppStorage("activity") var activity: Double = 1.375
    @AppStorage("weeklyLoss") var weeklyLoss: Double = 0.5
    @AppStorage("apiKey") var apiKey: String = ""

    var targets: Targets {
        Calculator.targets(age: age, isMale: isMale, weight: weight, height: height,
                           activity: activity, weeklyLoss: weeklyLoss)
    }
}

import SwiftUI
