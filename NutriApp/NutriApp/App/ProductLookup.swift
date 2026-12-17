import Foundation

struct Per100 {
    var name: String
    var kcal: Double
    var protein: Double
    var fat: Double
    var carbs: Double
    var servingGrams: Double? = nil   // tamaño de una porción, si la base lo trae
    var micros: [String: Double] = [:]  // por 100 g, en mg/µg
}

enum ProductLookup {
    /// Open Food Facts (base abierta; incluye muchos productos chilenos).
    static func openFoodFacts(_ barcode: String) async -> Per100? {
        let urlStr = "https://world.openfoodfacts.org/api/v2/product/\(barcode).json?fields=product_name,brands,nutriments,serving_quantity"
        guard let url = URL(string: urlStr) else { return nil }
        var req = URLRequest(url: url)
        req.setValue("NutriApp/1.0 (uso personal)", forHTTPHeaderField: "User-Agent")
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              (json["status"] as? Int) == 1,
              let p = json["product"] as? [String: Any],
              let n = p["nutriments"] as? [String: Any] else { return nil }

        func num(_ k: String) -> Double? {
            if let d = n[k] as? Double { return d }
            if let s = n[k] as? String { return Double(s) }
            if let i = n[k] as? Int { return Double(i) }
            return nil
        }
        let kcal = num("energy-kcal_100g") ?? (num("energy_100g").map { $0 / 4.184 }) ?? 0
        var name = (p["product_name"] as? String) ?? "Producto \(barcode)"
        if let b = p["brands"] as? String, !b.isEmpty { name += " – \(b)" }
        var serving: Double?
        if let d = p["serving_quantity"] as? Double { serving = d }
        else if let i = p["serving_quantity"] as? Int { serving = Double(i) }
        else if let s = p["serving_quantity"] as? String { serving = Double(s) }
        if let sv = serving, sv <= 0 { serving = nil }
        // Open Food Facts guarda vitaminas y minerales en gramos por 100 g.
        let map: [(String, String, Double)] = [
            ("vitA", "vitamin-a", 1e6), ("vitC", "vitamin-c", 1e3), ("vitD", "vitamin-d", 1e6),
            ("vitE", "vitamin-e", 1e3), ("vitK", "vitamin-k", 1e6), ("b1", "vitamin-b1", 1e3),
            ("b2", "vitamin-b2", 1e3), ("b3", "vitamin-pp", 1e3), ("b6", "vitamin-b6", 1e3),
            ("b9", "vitamin-b9", 1e6), ("b12", "vitamin-b12", 1e6), ("calcium", "calcium", 1e3),
            ("iron", "iron", 1e3), ("magnesium", "magnesium", 1e3), ("zinc", "zinc", 1e3),
            ("potassium", "potassium", 1e3), ("sodium", "sodium", 1e3),
            ("iodine", "iodine", 1e6), ("selenium", "selenium", 1e6),
            // Omega-3 de cadena larga: se suman EPA y DHA (el "omega-3 total" incluye ALA y no sirve).
            ("omega3", "eicosapentaenoic-acid", 1e3), ("omega3", "docosahexaenoic-acid", 1e3)
        ]
        var micros: [String: Double] = [:]
        for (id, key, mult) in map {
            if let v = num(key + "_100g"), v > 0 { micros[id, default: 0] += v * mult }
        }
        return Per100(name: name, kcal: kcal,
                      protein: num("proteins_100g") ?? 0,
                      fat: num("fat_100g") ?? 0,
                      carbs: num("carbohydrates_100g") ?? 0,
                      servingGrams: serving, micros: micros)
    }
}
