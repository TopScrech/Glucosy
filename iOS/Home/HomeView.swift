import ScrechKit
import SwiftData
import OSLog

#if canImport(LGAlert) && os(visionOS)
import LGAlert
#endif

struct HomeView: View {
    @Environment(HealthKit.self) private var vm
    @EnvironmentObject private var store: ValueStore
    
#if canImport(CoreNFC)
#if canImport(LGAlert) && os(visionOS)
    @Environment(\.showToast) private var showToast
#endif
    
    @State private var novoPenReader = PenReaderVM()
    @State private var novoPenWriteConfirmation = NovoPenWriteConfirmationVM()
    @Query(sort: \SavedPen.createdAt) private var savedPens: [SavedPen]
    
    @State private var scannedPenToSave: PenReading?
    @State private var novoPenScanErrorMessage: String?
    @State private var showsNovoPenScanError = false
    @State private var showsNovoPenWriteConfirmation = false
    @Environment(\.showNovoPenScanToast) private var showNovoPenScanToast
#endif
    
    let assistantRequest: Int
    let novoPenScanRequest: Int
    var showsCalories = false
    
    @State private var showsSettings = false
    @State private var sheetChat = false
    
    var body: some View {
        let glucoseUnit = store.glucoseUnit
        
        Group {
            if showsCalories {
                CaloriesContentView()
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        TodayMetricsSection(metricCards(glucoseUnit: glucoseUnit))
                        TodayQuickActions()
                        TodayRecentSection()
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
                .navigationTitle(Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day()).localizedCapitalized)
                .scrollIndicators(.hidden)
                .refreshable {
                    await vm.reloadAllRecords()
                }
            }
        }
        .sheet($sheetChat) {
            NavigationStack {
                if #available(iOS 26, *) {
                    ChatView()
                }
            }
        }
        .environment(vm)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Settings", systemImage: "gear") {
                    showsSettings = true
                }
            }
#if canImport(FoundationModels)
            if store.isAIAgentRegionAllowed {
                ToolbarItem(placement: .topBarTrailing) {
                    SFButton("siri") {
                        sheetChat = true
                    }
                    .symbolRenderingMode(.multicolor)
                    .keyboardShortcut("a")
                }
            }
#endif
#if !os(visionOS)
            if #available(iOS 26, *) {
                ToolbarSpacer(.fixed, placement: .topBarTrailing)
            }
#endif
#if canImport(CoreNFC)
            ToolbarItem(placement: .topBarTrailing) {
                if CoreNFCPenScanner.isReadingAvailable {
                    Button("Scan Pen", systemImage: "wave.3.right", action: startNovoPenScan)
                        .disabled(novoPenReader.isWorking)
                }
            }
#endif
        }
        .navigationDestination(isPresented: $showsSettings) {
            SettingsView()
        }
        .navigationDestination(for: TodayMetricDestination.self) {
            destinationView(for: $0)
        }
        .onChange(of: store.isAIAgentRegionAllowed) { _, isAllowed in
            if !isAllowed {
                sheetChat = false
            }
        }
        .onChange(of: assistantRequest) { oldValue, newValue in
            guard newValue > oldValue, store.isAIAgentRegionAllowed else {
                return
            }
            
            sheetChat = true
        }
#if canImport(CoreNFC)
        .sheet(isPresented: $showsNovoPenWriteConfirmation, onDismiss: novoPenWriteConfirmation.dismiss) {
            NavigationStack {
                NovoPenWriteConfirmationSheet(
                    vm: novoPenWriteConfirmation,
                    healthKit: vm
                )
            }
        }
        .sheet(item: $scannedPenToSave) { reading in
            NavigationStack {
                AddScannedPenSheet(
                    reading: reading,
                    onSaved: { savedPen, shouldPerformFullHistoryScan in
                        if shouldPerformFullHistoryScan {
                            startNovoPenScan(receivesFullHistory: true)
                            return
                        }
                        
                        presentNovoPenWriteConfirmation(for: savedPen)
                    }
                )
            }
        }
        .alert("NovoPen Scan Failed", isPresented: $showsNovoPenScanError) {
            Button("Try Again") {
                novoPenScanErrorMessage = nil
                startNovoPenScan(receivesFullHistory: novoPenReader.readerOptions.receivesFullHistory)
            }

            Button("OK", role: .cancel) {
                novoPenScanErrorMessage = nil
            }
        } message: {
            if let novoPenScanErrorMessage {
                Text(novoPenScanErrorMessage)
            }
        }
#endif
#if canImport(CoreNFC)
        .onChange(of: novoPenScanRequest) { oldValue, newValue in
            guard newValue > oldValue else {
                return
            }
            
            startNovoPenScan()
        }
        .onChange(of: novoPenReader.status) { oldValue, newValue in
            guard oldValue != newValue else {
                return
            }
            
            handleNovoPenStatusChange(newValue)
        }
#endif

    }
    
    private var latestGlucoseToday: Glucose? {
        glucoseToday.first
    }
    
    private var glucoseToday: [Glucose] {
        vm.glucoseRecords.filter { Calendar.current.isDateInToday($0.date) }
    }
    
    private func formattedGlucose(_ record: Glucose?, in glucoseUnit: GlucoseUnit) -> String {
        guard let record else { return "-" }
        
        return record.formattedValue(in: glucoseUnit)
    }
    
    private var carbsToday: [Carbs] {
        vm.carbsRecords.filter { Calendar.current.isDateInToday($0.date) }
    }
    
    private var carbsTotal: Double? {
        sumValue(carbsToday.map(\.value))
    }
    
    private func formattedNumber(_ value: Double?) -> String {
        guard let value else { return "-" }
        
        return Utils.formatNumber(value)
    }
    
    private var insulinToday: [Insulin] {
        vm.insulinRecords.filter { Calendar.current.isDateInToday($0.date) }
    }
    
    private var insulinTotal: Double? {
        sumValue(insulinToday.map(\.value))
    }
    
    private func sumValue(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        
        return values.reduce(0, +)
    }
    
    private func metricCards(glucoseUnit: GlucoseUnit) -> [TodayMetricData] {[
        TodayMetricData(
            destination: .glucose,
            title: String(localized: "Glucose"),
            value: formattedGlucose(latestGlucoseToday, in: glucoseUnit),
            unit: glucoseUnit.title,
            icon: "drop",
            color: .red
        ),
        TodayMetricData(
            destination: .carbs,
            title: String(localized: "Carbs"),
            value: carbsTotal?.formatted(.number.precision(.fractionLength(0))) ?? "-",
            unit: String(localized: "g"),
            icon: "fork.knife",
            color: .orange
        ),
        TodayMetricData(
            destination: .insulin,
            title: String(localized: "Insulin"),
            value: formattedNumber(insulinTotal),
            unit: String(localized: "U"),
            icon: "syringe",
            color: .yellow
        ),
        TodayMetricData(
            destination: .weight,
            title: String(localized: "Weight"),
            value: Utils.formatTenths(vm.savedWeight?.value),
            unit: String(localized: "kg"),
            icon: "scalemass",
            color: .blue
        ),
        TodayMetricData(
            destination: .bmi,
            title: String(localized: "BMI"),
            value: Utils.formatTenths(vm.savedBMI?.value),
            unit: nil,
            icon: "figure",
            color: .mint
        )
    ] + vm.energyMetricCards}
    
    @ViewBuilder
    private func destinationView(for destination: TodayMetricDestination) -> some View {
        switch destination {
        case .glucose:
            GlucoseRecordList()
                .environment(vm)
            
        case .carbs:
            CarbsRecordList()
                .environment(vm)
            
        case .insulin:
#if canImport(CoreNFC)
            InsulinRecordList(onScanPen: startNovoPenScan)
                .environment(vm)
#else
            InsulinRecordList(onScanPen: nil)
                .environment(vm)
#endif
            
        case .weight:
            WeightRecordList()
                .environment(vm)
            
        case .activeEnergy:
            EnergyHistoryView(kind: .active)
                .environment(vm)
        case .dietaryEnergy:
            EnergyHistoryView(kind: .dietary)
                .environment(vm)
        case .bmi:
            BMIRecordList()
                .environment(vm)
        }
    }
    
#if canImport(CoreNFC)
    private func startNovoPenScan() {
        startNovoPenScan(receivesFullHistory: false)
    }
    
    private func startNovoPenScan(receivesFullHistory: Bool) {
        novoPenReader.setPersistentLoggingEnabled(store.debugMode)
        novoPenReader.readerOptions.receivesFullHistory = receivesFullHistory
        
        Task {
            await novoPenReader.startScan()
        }
    }
    
    private func handleNovoPenStatusChange(_ status: ReaderStatus) {
        switch status {
        case .finished:
            guard let reading = novoPenReader.reading else {
                return
            }
            
            if let savedPen = savedPens.first(where: { $0.matches(reading) }) {
                presentNovoPenWriteConfirmation(for: savedPen)
            } else {
                scannedPenToSave = reading
            }
            
        case .failed:
            novoPenScanErrorMessage = novoPenReader.errorMessage ?? String(localized: "An unknown error occurred")
            showsNovoPenScanError = true
            
        case .idle, .scanning, .loadingSample:
            break
        }
    }
    
    private func presentNovoPenWriteConfirmation(for savedPen: SavedPen) {
        let airshotFilter = store.airshotFilter
        
        Task {
            let insulinRecords = (try? await vm.reloadInsulinRecords()) ?? vm.insulinRecords
            
            let missingDoses = novoPenReader.missingDoses(
                using: insulinRecords,
                airshotFilter: airshotFilter
            )
            
            do {
                try await novoPenWriteConfirmation.save(
                    doses: missingDoses,
                    insulinType: savedPen.insulinType,
                    penTitle: savedPen.title,
                    using: vm
                )
            } catch {
                novoPenScanErrorMessage = error.localizedDescription
                showsNovoPenScanError = true
                return
            }
            
            showNovoPenWriteConfirmationNotice(missingDoseCount: missingDoses.count)
        }
    }
    
    private func showNovoPenWriteConfirmationNotice(missingDoseCount: Int) {
#if canImport(LGAlert) && os(visionOS)
        if #available(iOS 26, *) {
            showToast(.init(
                title: novoPenScanToastTitle(missingDoseCount: missingDoseCount),
                duration: 5,
                placement: .top,
                symbol: "wave.3.right",
                actionTitle: missingDoseCount > 0 ? String(localized: "View All") : nil
            ) {
                showsNovoPenWriteConfirmation = true
                return true
            })
        } else {
            showsNovoPenWriteConfirmation = true
        }
#else
        if #available(iOS 26, *) {
            showNovoPenScanToast(NovoPenScanToast(
                title: novoPenScanToastTitle(missingDoseCount: missingDoseCount),
                showsViewAll: missingDoseCount > 0,
                viewAll: showNovoPenWriteConfirmationSheet
            ))
        } else {
            showsNovoPenWriteConfirmation = true
        }
#endif
    }
    
    private func showNovoPenWriteConfirmationSheet() {
        showsNovoPenWriteConfirmation = true
    }
    
    private func novoPenScanToastTitle(missingDoseCount: Int) -> String {
        if missingDoseCount > 0 {
            String(localized: "\(missingDoseCount) doses saved")
        } else {
            String(localized: "No new doses")
        }
    }
#endif
}

#Preview {
    NavigationStack {
        HomeView(
            assistantRequest: 0,
            novoPenScanRequest: 0
        )
    }
    .darkSchemePreferred()
    .environmentObject(ValueStore())
    .environment(HealthKit())
    
#if canImport(CoreNFC)
    .modelContainer(for: [SavedPen.self], inMemory: true)
#endif
}
