import Foundation
import UIKit

struct NutritionGuess: Decodable {
    var name: String
    var kcal: Double
    var protein_g: Double
    var fat_g: Double
    var carbs_g: Double
    var micros: [String: Double]?
}

extension UIImage {
    func resized(maxSide: CGFloat) -> UIImage {
        let scale = min(1, maxSide / max(size.width, size.height))
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        return UIGraphicsImageRenderer(size: newSize).image { _ in draw(in: CGRect(origin: .zero, size: newSize)) }
    }
}

enum PhotoAnalysisError: LocalizedError {
    case http(Int, String), badResponse
    var errorDescription: String? {
        switch self {
        case .http(let c, let m): return "Error \(c) del servicio de IA: \(m)"
        case .badResponse: return "No pude interpretar la respuesta de la IA."
        }
    }
}

enum PhotoAnalysisService {
    /// Cambia el modelo aquí si quieres otro.
    static let model = "claude-sonnet-5-5"

    // AVISO: guardar la clave en el teléfono sirve para uso PERSONAL.
    // Si algún día publicas la app, mueve esta llamada a un servidor tuyo.
    static func analyze(image: UIImage, description: String, apiKey: String) async throws -> NutritionGuess {
        guard let jpeg = image.resized(maxSide: 1024).jpegData(compressionQuality: 0.7) else {
            throw PhotoAnalysisError.badResponse
        }
        let prompt = """
        Eres nutricionista. Estima el contenido nutricional del plato completo que aparece en la foto. \
        Considera preparaciones y porciones habituales de Chile. \
        Descripción del usuario (úsala para ajustar porciones e ingredientes): \(description.isEmpty ? "(sin descripción)" : description)
        Responde SOLO con JSON, sin texto extra ni markdown, con este formato exacto:
        {"name": "nombre corto del plato", "kcal": 0, "protein_g": 0, "fat_g": 0, "carbs_g": 0, "micros": {"vitA": 0, "vitC": 0, "vitD": 0, "vitE": 0, "vitK": 0, "b1": 0, "b2": 0, "b3": 0, "b6": 0, "b9": 0, "b12": 0, "calcium": 0, "iron": 0, "magnesium": 0, "zinc": 0, "potassium": 0, "sodium": 0, "iodine": 0, "selenium": 0, "omega3": 0}}
        En "micros" estima lo que aporta el plato completo, con estas unidades: vitA en µg RE; vitC, vitE, b1, b2, b3 (mg NE), b6 en mg; vitD, vitK, b12 en µg; b9 en µg DFE; calcium, iron, magnesium, zinc, potassium, sodium en mg; iodine y selenium en µg; omega3 = solo EPA + DHA, en mg.
        """
        let body: [String: Any] = [
            "model": model,
            "max_tokens": 800,
            "messages": [[
                "role": "user",
                "content": [
                    ["type": "image", "source": ["type": "base64", "media_type": "image/jpeg",
                                                 "data": jpeg.base64EncodedString()]],
                    ["type": "text", "text": prompt]
                ]
            ]]
        ]
        var req = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
        req.httpMethod = "POST"
        req.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        req.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        req.setValue("application/json", forHTTPHeaderField: "content-type")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, resp) = try await URLSession.shared.data(for: req)
        if let http = resp as? HTTPURLResponse, http.statusCode != 200 {
            throw PhotoAnalysisError.http(http.statusCode, String(data: data, encoding: .utf8) ?? "")
        }
        struct Resp: Decodable {
            struct Block: Decodable { let type: String; let text: String? }
            let content: [Block]
        }
        let r = try JSONDecoder().decode(Resp.self, from: data)
        guard var text = r.content.first(where: { $0.type == "text" })?.text,
              let a = text.firstIndex(of: "{"), let b = text.lastIndex(of: "}") else {
            throw PhotoAnalysisError.badResponse
        }
        text = String(text[a...b])
        return try JSONDecoder().decode(NutritionGuess.self, from: Data(text.utf8))
    }
}
