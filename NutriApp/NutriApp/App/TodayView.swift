import SwiftUI
import SwiftData

struct TodayView: View {
    @Environment(\.modelContext) private var ctx
    @EnvironmentObject private var profile: ProfileStore
    @EnvironmentObject private var health: HealthManager
    @Query(sort: \FoodEntry.date, order: .reverse) private var all: [FoodEntry]

    @State private var showAdd = false
    @State private var showAddMed = false
    @State private var activeKcal: Double = 0

    private var today: [FoodEntry] { all.filter { Calendar.current.isDateInToday($0.date) } }
    private var kcal: Double { today.reduce(0) { $0 + $1.kcal } }
    private var protein: Double { today.reduce(0) { $0 + $1.protein } }
    private var carbs: Double { today.reduce(0) { $0 + $1.carbs } }
    private var fat: Double { today.reduce(0) { $0 + $1.fat } }
    private var microTotals: [String: Double] {
        today.reduce(into: [:]) { acc, e in
            for (k, v) in e.micros { acc[k, default: 0] += v }
        }
    }
    private var t: Targets { profile.targets }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(alignment: .top) {
                        RingView(title: "Kcal", value: kcal, goal: t.kcal, unit: "", color: .orange)
                        Spacer()
                        RingView(title: "Prot", value: protein, goal: t.protein, unit: "g", color: .red)
                        Spacer()
                        RingView(title: "Carb", value: carbs, goal: t.carbs, unit: "g", color: .blue)
                        Spacer()
                        RingView(title: "Grasa", value: fat, goal: t.fat, unit: "g", color: .yellow)
                    }
                    .padding(.vertical, 6)
                }

                Section("Resumen") {
                    LabeledContent("Te quedan", value: "\(Int(max(t.kcal - kcal, 0))) kcal")
                    if activeKcal > 0 {
                        LabeledContent("Quemadas hoy (Salud)", value: "\(Int(activeKcal)) kcal")
                    }
                }

                Section("Comidas de hoy") {
                    if today.isEmpty {
                        Text("Aún no registras nada hoy.").foregroundStyle(.secondary)
                    }
                    ForEach(today) { e in
                        HStack(spacing: 12) {
                            if let d = e.photo, let img = UIImage(data: d) {
                                Image(uiImage: img).resizable().scaledToFill()
                                    .frame(width: 44, height: 44).clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(e.name).font(.body)
                                Text("P \(Int(e.protein)) · C \(Int(e.carbs)) · G \(Int(e.fat))")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(Int(e.kcal)) kcal").font(.subheadline.bold())
                        }
                    }
                    .onDelete { idx in
                        let items = today
                        for i in idx { ctx.delete(items[i]) }
                    }
                }

                MedicationSection(showAdd: $showAddMed)
                MicronutrientsSection(totals: microTotals, age: profile.age, isMale: profile.isMale)
            }
            .navigationTitle("Hoy")
            .toolbar {
                Menu {
                    Button("Agregar comida", systemImage: "fork.knife") { showAdd = true }
                    Button("Agregar medicamento", systemImage: "pills") { showAddMed = true }
                } label: { Image(systemName: "plus.circle.fill") }
            }
            .sheet(isPresented: $showAdd) { AddFoodView() }
            .sheet(isPresented: $showAddMed) { MedicationEditView(existing: nil) }
            .task {
                _ = await health.requestAccess()
                activeKcal = await health.activeEnergyToday()
            }
            .onAppear(perform: updateSnapshot)
            .onChange(of: all.count) { _, _ in updateSnapshot() }
            .onChange(of: t.kcal) { _, _ in updateSnapshot() }
        }
    }

    private func updateSnapshot() {
        SharedStore.save(DaySnapshot(
            date: .now, kcal: kcal, protein: protein, carbs: carbs, fat: fat,
            kcalGoal: t.kcal, proteinGoal: t.protein, carbsGoal: t.carbs, fatGoal: t.fat))
    }
}
