// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import HealthKit
import ScaleCore

/// Scrittura idempotente in Apple Salute: ogni campione ha un identificatore stabile,
/// quindi riprovare o aggiornare una pesata non crea doppioni.
final class HealthStore {
    enum HealthError: LocalizedError {
        case unavailable, denied
        var errorDescription: String? {
            switch self {
            case .unavailable: String(localized: "Apple Salute non è disponibile su questo dispositivo.")
            case .denied: String(localized: "Pesata non può scrivere il peso in Apple Salute. Attivalo nell'app Salute › Profilo › App › Pesata.")
            }
        }
    }

    private let store = HKHealthStore()

    private static let weight = HKQuantityType(.bodyMass)
    private static let bmi = HKQuantityType(.bodyMassIndex)
    private static let fat = HKQuantityType(.bodyFatPercentage)
    private static let lean = HKQuantityType(.leanBodyMass)
    private static let height = HKQuantityType(.height)
    private static let written = [weight, bmi, fat, lean]

    func requestWriteAccess() async throws {
        guard HKHealthStore.isHealthDataAvailable() else { throw HealthError.unavailable }
        try await store.requestAuthorization(toShare: Set(Self.written), read: [])
        guard canWriteWeight else { throw HealthError.denied }
    }

    var canWriteWeight: Bool {
        HKHealthStore.isHealthDataAvailable() && store.authorizationStatus(for: Self.weight) == .sharingAuthorized
    }

    func save(_ w: Weighing) async throws {
        guard HKHealthStore.isHealthDataAvailable() else { throw HealthError.unavailable }
        guard canWriteWeight else { throw HealthError.denied }

        var values: [(HKQuantityType, HKUnit, Double)] = [
            (Self.weight, .gramUnit(with: .kilo), w.weightKg),
            (Self.bmi, .count(), w.bmi),
        ]
        if let m = w.metrics, let lean = w.leanMassKg {
            values.append((Self.fat, .percent(), m.bodyFatPct / 100))
            values.append((Self.lean, .gramUnit(with: .kilo), lean))
        }
        let samples = values
            .filter { store.authorizationStatus(for: $0.0) == .sharingAuthorized }
            .map { type, unit, value in
                HKQuantitySample(
                    type: type, quantity: .init(unit: unit, doubleValue: value),
                    start: w.date, end: w.date,
                    device: HKDevice(name: String(localized: "Bilancia Bluetooth"), manufacturer: nil, model: nil, hardwareVersion: nil,
                                     firmwareVersion: nil, softwareVersion: nil, localIdentifier: nil,
                                     udiDeviceIdentifier: nil),
                    metadata: [HKMetadataKeySyncIdentifier: Self.syncID(w.id, type),
                               HKMetadataKeySyncVersion: w.revision])
            }
        try await store.save(samples)
    }

    func delete(_ id: UUID) async throws {
        for type in Self.written where store.authorizationStatus(for: type) == .sharingAuthorized {
            let predicate = HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeySyncIdentifier,
                                                        allowedValues: [Self.syncID(id, type)])
            do {
                _ = try await store.deleteObjects(of: type, predicate: predicate)
            } catch let error as HKError where error.code == .errorNoData {
                continue
            }
        }
    }

    private static func syncID(_ id: UUID, _ type: HKQuantityType) -> String {
        "\(id.uuidString)-\(type.identifier)"
    }

    /// Valori già presenti in Salute per precompilare il profilo; ciò che manca resta `nil`.
    func readProfile() async throws -> (sex: Sex?, birthDate: Date?, heightCm: Double?) {
        guard HKHealthStore.isHealthDataAvailable() else { throw HealthError.unavailable }
        try await store.requestAuthorization(toShare: [], read: [
            HKCharacteristicType(.biologicalSex), HKCharacteristicType(.dateOfBirth), Self.height,
        ])
        let sex: Sex? = switch try? store.biologicalSex().biologicalSex {
        case .male: .male
        case .female: .female
        default: nil
        }
        let birth = (try? store.dateOfBirthComponents()).flatMap { Calendar.current.date(from: $0) }
        let query = HKSampleQueryDescriptor(predicates: [.quantitySample(type: Self.height)],
                                            sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)], limit: 1)
        let height = try? await query.result(for: store).first?.quantity.doubleValue(for: .meterUnit(with: .centi))
        return (sex, birth, height)
    }
}
