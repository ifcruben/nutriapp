import Foundation
import SwiftData

@Model
final class FoodEntry {
    var name: String
    var date: Date
    var kcal: Double
    var protein: Double
    var fat: Double
    var carbs: Double
    var note: String
    var source: String            // "manual", "codigo", "foto"
    var micros: [String: Double] = [:]   // vitaminas y minerales (mg/µg), claves de Micronutrients
    @Attribute(.externalStorage) var photo: Data?

    init(name: String, date: Date = .now, kcal: Double, protein: Double,
         fat: Double, carbs: Double, note: String = "", source: String = "manual",
         photo: Data? = nil, micros: [String: Double] = [:]) {
        self.name = name; self.date = date; self.kcal = kcal
        self.protein = protein; self.fat = fat; self.carbs = carbs
        self.note = note; self.source = source; self.photo = photo; self.micros = micros
    }
}

/// Productos que tú agregas cuando el código de barras no está en la base pública.
@Model
final class CustomProduct {
    @Attribute(.unique) var barcode: String
    var name: String
    var kcal100: Double
    var protein100: Double
    var fat100: Double
    var carbs100: Double

    init(barcode: String, name: String, kcal100: Double,
         protein100: Double, fat100: Double, carbs100: Double) {
        self.barcode = barcode; self.name = name; self.kcal100 = kcal100
        self.protein100 = protein100; self.fat100 = fat100; self.carbs100 = carbs100
    }
}
