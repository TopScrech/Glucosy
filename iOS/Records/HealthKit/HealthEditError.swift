import Foundation

enum HealthEditError: LocalizedError {
    case unavailable, notOwned

    var errorDescription: String? {
        switch self {
        case .unavailable: String(localized: "HealthKit is not available")
        case .notOwned: String(localized: "Only records added by Glucosy can be edited")
        }
    }
}
