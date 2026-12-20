import HealthKit
import OSLog

extension HealthKit {
    func writeGlucose(value: Double, date: Date = .now) {
        let sample = HKQuantitySample(
            type: glucoseType,
            quantity: .init(unit: glucoseUnit, doubleValue: value),
            start: date,
            end: date,
            metadata: nil
        )
        
        store?.save(sample) { [weak self] success, error in
            if let error {
                Logger().error("HealthKit: error while saving glucose: \(error)")
                return
            }
            
            guard success else {
                Logger().warning("HealthKit: glucose save returned false")
                return
            }
            
            Task { @MainActor in
                guard let self else { return }
                let sample = await self.savedSample(sample)
                self.glucoseRecords.insert(Glucose(sample: sample), at: 0)
                await self.persistCurrentRecords()
                self.reloadWidgets()
            }
        }
    }
    
    func writeGlucose(_ data: [Glucose]) {
        let samples = data.map {
            HKQuantitySample(
                type: glucoseType,
                quantity: .init(unit: glucoseUnit, doubleValue: $0.value),
                start: $0.date,
                end: $0.date,
                metadata: nil
            )
        }
        
        store?.save(samples) { _, error in
            if let error {
                Logger().error("HealthKit: error while saving glucose: \(error)")
                return
            }
            
            Task { @MainActor in
                self.reloadWidgets()
            }
        }
    }
}
