import HealthKit
import OSLog

/// HealthKit samples are immutable, so editing a record saves a replacement sample and deletes the original
/// Only samples written by Glucosy can be deleted, so only those can be edited
extension HealthKit {
    func updateGlucose(_ record: Glucose, value: Double, date: Date) async throws {
        let sample = try await replace(
            record.sample,
            quantity: .init(unit: glucoseUnit, doubleValue: value),
            date: date
        )

        replaceRecord(record.id, with: Glucose(sample: sample), in: \.glucoseRecords)
        await finishEdit()
    }

    func updateInsulin(_ record: Insulin, value: Double, type: InsulinType, date: Date) async throws {
        var metadata = record.sample.metadata ?? [:]
        metadata[HKMetadataKeyInsulinDeliveryReason] = type.healthKitValue

        let sample = try await replace(
            record.sample,
            quantity: .init(unit: .internationalUnit(), doubleValue: value),
            date: date,
            metadata: metadata
        )

        replaceRecord(record.id, with: Insulin(value: value, type: type, sample: sample), in: \.insulinRecords)
        await finishEdit()
    }

    func updateCarbs(_ record: Carbs, value: Double, date: Date) async throws {
        let sample = try await replace(
            record.sample,
            quantity: .init(unit: .gram(), doubleValue: value),
            date: date
        )

        replaceRecord(record.id, with: Carbs(value: value, sample: sample), in: \.carbsRecords)
        await finishEdit()
    }

    func updateWeight(_ record: Weight, value: Double, date: Date) async throws {
        let sample = try await replace(
            record.sample,
            quantity: .init(unit: weightUnit, doubleValue: value),
            date: date
        )

        replaceRecord(record.id, with: Weight(value: value, sample: sample), in: \.weightRecords)
        await finishEdit()
    }

    func updateBMI(_ record: BMI, value: Double, date: Date) async throws {
        let sample = try await replace(
            record.sample,
            quantity: .init(unit: bmiUnit, doubleValue: value),
            date: date
        )

        replaceRecord(record.id, with: BMI(value: value, sample: sample), in: \.bmiRecords)
        await finishEdit()
    }

    /// Saves the replacement first so a failure never loses the original value
    /// If deleting the original fails, the replacement is rolled back
    private func replace(
        _ original: HKQuantitySample,
        quantity: HKQuantity,
        date: Date,
        metadata: [String: Any]? = nil
    ) async throws -> HKQuantitySample {
        guard let store else {
            throw HealthEditError.unavailable
        }

        guard original.sourceRevision.source == HKSource.default() else {
            throw HealthEditError.notOwned
        }

        let replacement = HKQuantitySample(
            type: original.quantityType,
            quantity: quantity,
            start: date,
            end: date,
            metadata: metadata ?? original.metadata
        )

        try await store.save(replacement)

        do {
            try await store.delete(original)
        } catch {
            Logger().error("HealthKit: error while deleting edited sample: \(error)")
            try? await store.delete(replacement)
            throw error
        }

        return await savedSample(replacement)
    }

    private func replaceRecord<Record: HealthRecord>(
        _ id: UUID,
        with record: Record,
        in keyPath: ReferenceWritableKeyPath<HealthKit, [Record]>
    ) {
        var records = self[keyPath: keyPath]
        records.removeAll { $0.id == id }
        records.append(record)
        records.sort { $0.date > $1.date }
        self[keyPath: keyPath] = records
    }

    private func finishEdit() async {
        await persistCurrentRecords()
        reloadWidgets()
    }
}
