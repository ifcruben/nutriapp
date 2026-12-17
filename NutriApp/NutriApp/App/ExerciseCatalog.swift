import Foundation

/// Lista de ejercicios para elegir (nombres en español), agrupada en:
/// Brazos, Pecho, Espalda y Piernas.
enum ExerciseCatalog {
    static let groups: [(name: String, exercises: [String])] = [
        (name: "Brazos", exercises: [
            // Hombros
            "Press militar",
            "Press de hombros con mancuernas",
            "Press de hombros en máquina",
            "Press Arnold",
            "Elevaciones laterales",
            "Elevaciones laterales en polea (a un brazo)",
            "Elevaciones frontales con mancuernas",
            "Elevaciones frontales en polea",
            "Pájaros (vuelos posteriores)",
            "Vuelos posteriores en máquina",
            "Jalón a la cara (face pull)",
            "Remo al mentón",
            // Bíceps
            "Curl martillo",
            "Curl concentrado con mancuerna",
            "Curl de bíceps con barra",
            "Curl con barra Z",
            "Curl con mancuernas",
            "Curl inclinado",
            "Curl predicador",
            "Curl en polea",
            "Curl araña",
            // Tríceps
            "Extensión de tríceps con barra (polea)",
            "Extensión de tríceps con cuerda (triángulo)",
            "Extensión de tríceps sobre la cabeza",
            "Extensión de tríceps sobre la cabeza en polea",
            "Patada de tríceps",
            "Jalón de tríceps invertido (agarre supino)",
            "Press francés",
            "Press cerrado",
            "Fondos en banco",
        ]),
        (name: "Pecho", exercises: [
            "Press de pecho sentado (máquina)",
            "Press banca con barra",
            "Press banca con mancuernas",
            "Press inclinado con barra",
            "Press inclinado con mancuernas",
            "Press inclinado en máquina",
            "Press declinado",
            "Aperturas con mancuernas",
            "Aperturas con máquina",
            "Cruces en polea",
            "Cruces en polea baja",
            "Fondos asistidos",
            "Fondos en paralelas",
            "Flexiones de brazos",
            "Pull-over con mancuerna",
        ]),
        (name: "Espalda", exercises: [
            "Jalón al pecho",
            "Jalón agarre cerrado",
            "Jalón agarre supino",
            "Dominadas",
            "Dominadas asistidas",
            "Remo en máquina",
            "Remo con mancuerna",
            "Remo con barra",
            "Remo en polea baja",
            "Remo con cable al pecho bajo (agarre ancho)",
            "Remo con apoyo al pecho (T-bar o máquina de remo)",
            "Remo en barra T",
            "Pull-over en polea alta",
            "Peso muerto",
            "Hiperextensiones",
            "Encogimientos de hombros (trapecio)",
            // Abdomen y core
            "Crunch de cable",
            "Crunch abdominal",
            "Elevación de piernas",
            "Plancha",
            "Rueda abdominal",
            "Giros rusos",
            "Rotación con polea (leñador)",
            "Abdominales en máquina",
        ]),
        (name: "Piernas", exercises: [
            "Prensa de piernas",
            "Sentadilla con barra",
            "Sentadilla en máquina Hack",
            "Sentadilla goblet",
            "Sentadilla búlgara",
            "Zancadas",
            "Extensión de cuádriceps",
            "Curl femoral",
            "Curl femoral sentado",
            "Peso muerto rumano",
            "Elevación de talones",
            "Elevación de talones sentado",
            "Aducción de cadera en máquina (aductores)",
            // Glúteos
            "Empuje de cadera (hip thrust)",
            "Puente de glúteos",
            "Patada de glúteo en polea",
            "Abducción de cadera en máquina (abductores)",
            "Abducción de cadera en polea",
        ]),
    ]

    static var all: [String] { groups.flatMap(\.exercises) }

    /// Si el nombre indica polea/cable, el ejercicio se clasifica como "Polea".
    static func isPulley(_ name: String) -> Bool {
        let l = name.lowercased()
        return l.contains("polea") || l.contains("cable") || l.contains("cuerda")
            || l.contains("jalón") || l.contains("face pull")
    }
}
