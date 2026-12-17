import Foundation

/// Interpreta frases como "dos porciones de esto", "150 g" o "1,5 porciones".
enum QuantityParser {
    private static let words: [String: Double] = [
        "un": 1, "uno": 1, "una": 1, "dos": 2, "tres": 3, "cuatro": 4,
        "cinco": 5, "seis": 6, "medio": 0.5, "media": 0.5
    ]

    /// Devuelve los gramos totales y si hubo que asumir el tamaño de la porción.
    static func grams(from text: String, serving: Double?) -> (grams: Double, assumed: Bool) {
        let t = text.lowercased().replacingOccurrences(of: ",", with: ".")
        let tokens = t.split(whereSeparator: { !$0.isLetter && !$0.isNumber && $0 != "." }).map(String.init)
        let portion = serving ?? 100
        let assumed = serving == nil

        var firstNumber: Double?
        for i in tokens.indices {
            guard let n = Double(tokens[i]) ?? words[tokens[i]] else { continue }
            if firstNumber == nil { firstNumber = n }
            let next = i + 1 < tokens.count ? tokens[i + 1] : ""
            if ["g", "gr", "grs", "gramo", "gramos", "ml", "cc"].contains(next) { return (n, false) }
            if ["kg", "kilo", "kilos", "l", "litro", "litros"].contains(next) { return (n * 1000, false) }
            if next.hasPrefix("porci") || next.hasPrefix("unidad") || next.hasPrefix("paquete")
                || next.hasPrefix("envase") || next.hasPrefix("lata") || next.hasPrefix("botella") {
                return (n * portion, assumed)
            }
        }
        // "2" o "dos" sin unidad: se toma como porciones
        return ((firstNumber ?? 1) * portion, assumed)
    }
}
