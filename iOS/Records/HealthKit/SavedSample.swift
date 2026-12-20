import HealthKit

extension HealthKit {
    /// A sample created locally has no source revision even after it is saved
    /// Reading it back from HealthKit returns the stored copy with Glucosy as its source
    func savedSample(_ sample: HKQuantitySample) async -> HKQuantitySample {
        guard let store else {
            return sample
        }

        let descriptor = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: sample.quantityType, predicate: HKQuery.predicateForObject(with: sample.uuid))],
            sortDescriptors: [],
            limit: 1
        )

        return (try? await descriptor.result(for: store).first) ?? sample
    }
}
