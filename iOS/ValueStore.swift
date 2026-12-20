import SwiftUI
import Combine
import StoreKit

#if canImport(Appearance)
import Appearance
#endif

final class ValueStore: ObservableObject {
#if canImport(Appearance)
    @AppStorage("appearance") var appearance: Appearance = .system
#endif
    
    @AppStorage("airshot_filter") var airshotFilterRawValue = "disabled"
    @AppStorage("debug_mode") var debugMode = false
    @AppStorage("debug_hide_status_bar") var debugHideStatusBar = false
    @AppStorage("glucose_unit") var glucoseUnitRawValue = "mmolL"
    @AppStorage("storefront_country_code") var storefrontCountryCode: String?
}

extension ValueStore {
#if canImport(CoreNFC)
    var airshotFilter: AirshotFilter {
        get { AirshotFilter(rawValue: airshotFilterRawValue) ?? .disabled }
        set { airshotFilterRawValue = newValue.rawValue }
    }
#endif

    var glucoseUnit: GlucoseUnit {
        get { GlucoseUnit(rawValue: glucoseUnitRawValue) ?? .mmolL }
        set { glucoseUnitRawValue = newValue.rawValue }
    }
}

// MARK: - AI agent availability
extension ValueStore {
    /// AIGC services in China mainland require a CAC filing, so the assistant stays hidden on the Chinese storefront
    /// Hidden until the storefront is resolved; an empty code means there is no App Store account and the assistant is allowed
    var isAIAgentRegionAllowed: Bool {
        guard let storefrontCountryCode else {
            return false
        }
        
        return storefrontCountryCode != "CHN"
    }
    
    func observeStorefront() async {
        storefrontCountryCode = await Storefront.current?.countryCode ?? ""
        
        for await storefront in Storefront.updates {
            storefrontCountryCode = storefront.countryCode
        }
    }
}
