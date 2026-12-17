import Foundation
import HealthKit

@MainActor
final class HealthManager: ObservableObject {
    private let store = HKHealthStore()
    var available: Bool { HKHealthStore.isHealthDataAvailable() }

    func requestAccess() async -> Bool {
        guard available else { return false }
        let read: Set<HKObjectType> = [
            HKQuantityType(.bodyMass), HKQuantityType(.height),
            HKQuantityType(.activeEnergyBurned),
            HKCharacteristicType(.dateOfBirth), HKCharacteristicType(.biologicalSex)
        ]
        let write: Set<HKSampleType> = [
            HKQuantityType(.dietaryEnergyConsumed), HKQuantityType(.dietaryProtein),
            HKQuantityType(.dietaryCarbohydrates), HKQuantityType(.dietaryFatTotal)
        ]
        do {
            try await store.requestAuthorization(toShare: write, read: read)
            return true
        } catch { return false }
    }

    func latest(_ id: HKQuantityTypeIdentifier, unit: HKUnit) async -> Double? {
        await withCheckedContinuation { cont in
            let q = HKSampleQuery(
                sampleType: HKQuantityType(id), predicate: nil, limit: 1,
                sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)]
            ) { _, samples, _ in
                let v = (samples?.first as? HKQuantitySample)?.quantity.doubleValue(for: unit)
                cont.resume(returning: v)
            }
            store.execute(q)
        }
    }

    func latestWeightKg() async -> Double? { await latest(.bodyMass, unit: .gramUnit(with: .kilo)) }
    func latestHeightCm() async -> Double? { await latest(.height, unit: .meterUnit(with: .centi)) }

    func characteristics() -> (age: Int?, isMale: Bool?) {
        var age: Int?
        if let comps = try? store.dateOfBirthComponents(),
           let dob = Calendar.current.date(from: comps) {
            age = Calendar.current.dateComponents([.year], from: dob, to: .now).year
        }
        var male: Bool?
        if let sex = try? store.biologicalSex().biologicalSex {
            if sex == .male { male = true } else if sex == .female { male = false }
        }
        return (age, male)
    }

    func activeEnergyToday() async -> Double {
        await withCheckedContinuation { cont in
            let start = Calendar.current.startOfDay(for: .now)
            let pred = HKQuery.predicateForSamples(withStart: start, end: .now)
            let q = HKStatisticsQuery(
                quantityType: HKQuantityType(.activeEnergyBurned),
                quantitySamplePredicate: pred, options: .cumulativeSum
            ) { _, stats, _ in
                cont.resume(returning: stats?.sumQuantity()?.doubleValue(for: .kilocalorie()) ?? 0)
            }
            store.execute(q)
        }
    }

    /// Escribe la comida en Apple Salud.
    func save(_ e: FoodEntry) async {
        guard available else { return }
        func sample(_ id: HKQuantityTypeIdentifier, _ unit: HKUnit, _ v: Double) -> HKQuantitySample {
            HKQuantitySample(type: HKQuantityType(id),
                             quantity: HKQuantity(unit: unit, doubleValue: v),
                             start: e.date, end: e.date)
        }
        let samples = [
            sample(.dietaryEnergyConsumed, .kilocalorie(), e.kcal),
            sample(.dietaryProtein, .gram(), e.protein),
            sample(.dietaryCarbohydrates, .gram(), e.carbs),
            sample(.dietaryFatTotal, .gram(), e.fat)
        ]
        try? await store.save(samples)
    }
}
