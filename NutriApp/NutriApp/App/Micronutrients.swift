import SwiftUI

enum MicroKind { case vitamin, mineral, fat }

struct MicroDef: Identifiable {
    let id: String
    let name: String
    let unit: String
    let kind: MicroKind
    var isLimit = false      // true = tope máximo (sodio), no una meta que alcanzar
}

enum Micronutrients {
    static let all: [MicroDef] = [
        MicroDef(id: "vitA", name: "Vitamina A", unit: "µg", kind: .vitamin),
        MicroDef(id: "vitC", name: "Vitamina C", unit: "mg", kind: .vitamin),
        MicroDef(id: "vitD", name: "Vitamina D", unit: "µg", kind: .vitamin),
        MicroDef(id: "vitE", name: "Vitamina E", unit: "mg", kind: .vitamin),
        MicroDef(id: "vitK", name: "Vitamina K", unit: "µg", kind: .vitamin),
        MicroDef(id: "b1", name: "B1 (tiamina)", unit: "mg", kind: .vitamin),
        MicroDef(id: "b2", name: "B2 (riboflavina)", unit: "mg", kind: .vitamin),
        MicroDef(id: "b3", name: "B3 (niacina)", unit: "mg", kind: .vitamin),
        MicroDef(id: "b6", name: "B6", unit: "mg", kind: .vitamin),
        MicroDef(id: "b9", name: "B9 (folato)", unit: "µg", kind: .vitamin),
        MicroDef(id: "b12", name: "B12", unit: "µg", kind: .vitamin),
        MicroDef(id: "calcium", name: "Calcio", unit: "mg", kind: .mineral),
        MicroDef(id: "iron", name: "Hierro", unit: "mg", kind: .mineral),
        MicroDef(id: "magnesium", name: "Magnesio", unit: "mg", kind: .mineral),
        MicroDef(id: "zinc", name: "Zinc", unit: "mg", kind: .mineral),
        MicroDef(id: "potassium", name: "Potasio", unit: "mg", kind: .mineral),
        MicroDef(id: "iodine", name: "Yodo", unit: "µg", kind: .mineral),
        MicroDef(id: "selenium", name: "Selenio", unit: "µg", kind: .mineral),
        MicroDef(id: "sodium", name: "Sodio (máximo)", unit: "mg", kind: .mineral, isLimit: true),
        MicroDef(id: "omega3", name: "Omega-3 (EPA + DHA)", unit: "mg", kind: .fat),
    ]

    /// Ingestas recomendadas (RNI) FAO/WHO "Vitamin and mineral requirements in human nutrition"
    /// para adultos, ajustadas por sexo y edad. Hierro: absorción 12 % (dieta mixta).
    /// Potasio (≥3.510 mg) y sodio (<2.000 mg): guías OMS 2012. Yodo: 150 µg (OMS).
    /// Omega-3 (EPA+DHA): 250 mg/día, mínimo del rango adulto FAO/WHO 2010 (250 mg–2 g).
    static func goal(_ id: String, age: Int, isMale m: Bool) -> Double {
        let o = age > 50, e = age > 65
        switch id {
        case "vitA": return m ? 600 : (e ? 600 : 500)
        case "vitC": return 45
        case "vitD": return e ? 15 : (o ? 10 : 5)
        case "vitE": return m ? 10 : 7.5
        case "vitK": return m ? 65 : 55
        case "b1": return m ? 1.2 : 1.1
        case "b2": return m ? 1.3 : 1.1
        case "b3": return m ? 16 : 14
        case "b6": return m ? (o ? 1.7 : 1.3) : (o ? 1.5 : 1.3)
        case "b9": return 400
        case "b12": return 2.4
        case "calcium": return m ? (e ? 1300 : 1000) : (o ? 1300 : 1000)
        case "iron": return m ? 11 : (o ? 9 : 24)
        case "magnesium": return m ? (e ? 230 : 260) : (e ? 190 : 220)
        case "zinc": return m ? 7.0 : 4.9
        case "potassium": return 3510
        case "sodium": return 2000
        case "iodine": return 150
        case "selenium": return m ? 34 : 26
        case "omega3": return 250      // FAO/WHO 2010: mínimo de EPA+DHA para adultos
        default: return 0
        }
    }
}

private func fmt(_ x: Double) -> String {
    x.formatted(.number.precision(.fractionLength(0...1)))
}

struct MicroRow: View {
    let def: MicroDef
    let value: Double
    let goal: Double

    private var fraction: Double { min(value / max(goal, 0.0001), 1) }

    private var color: Color {
        if def.isLimit { return value > goal ? .red : (value > goal * 0.8 ? .orange : .teal) }
        return value >= goal ? .green : .blue
    }

    private var status: String {
        if def.isLimit {
            return value <= goal ? "quedan \(fmt(goal - value)) \(def.unit)"
                                 : "te pasaste por \(fmt(value - goal)) \(def.unit)"
        }
        return value >= goal ? "✓ meta cumplida" : "faltan \(fmt(goal - value)) \(def.unit)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(def.name).font(.subheadline)
                Spacer()
                Text(status).font(.caption).foregroundStyle(color)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(color.opacity(0.2))
                    Capsule().fill(color).frame(width: g.size.width * fraction)
                }
            }
            .frame(height: 6)
            Text("\(fmt(value)) / \(fmt(goal)) \(def.unit)")
                .font(.caption2).foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

/// Sección que solo se muestra en la pantalla principal (Hoy).
struct MicronutrientsSection: View {
    let totals: [String: Double]
    let age: Int
    let isMale: Bool
    @State private var vitOpen = true
    @State private var minOpen = true
    @State private var fatOpen = true

    private func defs(_ k: MicroKind) -> [MicroDef] { Micronutrients.all.filter { $0.kind == k } }

    private func summary(_ k: MicroKind) -> String {
        let goals = defs(k).filter { !$0.isLimit }
        let done = goals.filter { (totals[$0.id] ?? 0) >= Micronutrients.goal($0.id, age: age, isMale: isMale) }
        return "\(done.count) de \(goals.count) completas"
    }

    private func rows(_ k: MicroKind) -> some View {
        ForEach(defs(k)) { d in
            MicroRow(def: d, value: totals[d.id] ?? 0,
                     goal: Micronutrients.goal(d.id, age: age, isMale: isMale))
        }
    }

    var body: some View {
        Section {
            DisclosureGroup(isExpanded: $vitOpen) { rows(.vitamin) }
                label: { Text("Vitaminas · \(summary(.vitamin))").font(.subheadline.bold()) }
            DisclosureGroup(isExpanded: $minOpen) { rows(.mineral) }
                label: { Text("Minerales · \(summary(.mineral))").font(.subheadline.bold()) }
            DisclosureGroup(isExpanded: $fatOpen) { rows(.fat) }
                label: { Text("Omega-3 · \(summary(.fat))").font(.subheadline.bold()) }
        } header: {
            Text("Vitaminas, minerales y omega-3 de hoy")
        } footer: {
            Text("Metas según valores de referencia OMS/FAO para adultos, ajustados a tu edad y sexo (hierro asumiendo absorción de 12 %; potasio y sodio según guías OMS; omega-3 = EPA + DHA, 250 mg al día según FAO/WHO). Solo suma alimentos que traen datos: productos con código y fotos analizadas por la IA (son estimaciones). No incluye suplementos ni comidas ingresadas a mano.")
        }
    }
}
