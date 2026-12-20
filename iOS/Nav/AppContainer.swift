import SwiftUI
import SwiftData
import OSLog

#if canImport(LGAlert) && os(visionOS)
import LGAlert
#endif

#if canImport(Appearance)
import Appearance
#endif

struct AppContainer: View {
    @Environment(\.scenePhase) private var scenePhase
    private let router = AppRouter.shared
    @StateObject private var store = ValueStore()
    
#if !os(watchOS)
    @State private var healthKit = HealthKit()
#endif

    @State private var assistantRequest = 0
    @State private var novoPenScanRequest = 0
#if canImport(CoreNFC)
    @State private var novoPenScanToast: NovoPenScanToast?
    @State private var novoPenScanToastDismissTask: Task<Void, Never>?
#endif
    
    var body: some View {
        Group {
#if canImport(LGAlert) && os(visionOS)
            if #available(iOS 26, *) {
                NavigationStack {
#if os(watchOS)
                    HomeView()
#else
                    HomeView(
                        assistantRequest: assistantRequest,
                        novoPenScanRequest: novoPenScanRequest
                    )
#endif
                }
                .toastRoot()
            } else {
                NavigationStack {
#if os(watchOS)
                    HomeView()
#else
                    HomeView(
                        assistantRequest: assistantRequest,
                        novoPenScanRequest: novoPenScanRequest
                    )
#endif
                }
            }
#elseif os(iOS)
            MainTabView(
                assistantRequest: assistantRequest,
                novoPenScanRequest: novoPenScanRequest
            )
#else
            NavigationStack {
#if os(watchOS)
                HomeView()
#else
                HomeView(
                    assistantRequest: assistantRequest,
                    novoPenScanRequest: novoPenScanRequest
                )
#endif
            }
#endif
        }
#if !os(watchOS)
        .environment(healthKit)
        .task {
            do {
                try await healthKit.requestAuthorization()
                healthKit.isReady = true
                await healthKit.reloadAllRecords()
            } catch {
                Logger().error("HealthKit authorization error: \(error)")
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, healthKit.isReady {
                Task {
                    await healthKit.reloadAllRecords()
                }
            }
        }
#endif
        .environment(router)
#if canImport(CoreNFC)
        .modelContainer(for: [SavedPen.self])
#endif
#if os(iOS)
        .statusBarHidden(store.debugHideStatusBar)
#endif
        .environmentObject(store)
        .task {
            await store.observeStorefront()
        }
#if os(iOS)
        .onChange(of: store.isAIAgentRegionAllowed, initial: true) { _, isAllowed in
            // The assistant quick action is registered dynamically so it can be hidden where the assistant is unavailable
            UIApplication.shared.shortcutItems = isAllowed ? [
                UIApplicationShortcutItem(
                    type: HomeAction.openAssistantType,
                    localizedTitle: String(localized: "Assistant"),
                    localizedSubtitle: nil,
                    icon: UIApplicationShortcutIcon(systemImageName: "siri")
                )
            ] : []
        }
#endif
#if canImport(Appearance)
        .preferredColorScheme(store.appearance.scheme)
#endif
#if canImport(CoreNFC)
        .overlay(alignment: .top) {
            if let novoPenScanToast {
                NovoPenScanToastView(
                    title: novoPenScanToast.title,
                    showsViewAll: novoPenScanToast.showsViewAll,
                    viewAll: {
                        dismissNovoPenScanToast()
                        novoPenScanToast.viewAll()
                    },
                    dismiss: dismissNovoPenScanToast
                )
                .padding(.horizontal)
                .padding(.top)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .environment(\.showNovoPenScanToast, showNovoPenScanToast)
        .task {
            deleteSavedReaderLogIfNeeded()
        }
        .onChange(of: store.debugMode) { _, _ in
            deleteSavedReaderLogIfNeeded()
        }
#endif
        .onOpenURL { url in
            guard let action = HomeAction(url: url) else {
                return
            }
            
            router.request(action)
        }
#if !os(watchOS)
        .task(id: router.actionRequest) {
            guard
                router.actionRequest > 0,
                let action = router.consumePendingAction()
            else {
                return
            }
            
            switch action {
            case .openAssistant:
                guard store.isAIAgentRegionAllowed else {
                    return
                }
                
                assistantRequest += 1
                
            case .startNovoPenScan:
                novoPenScanRequest += 1
            }
        }
#endif
    }
    
#if canImport(CoreNFC)
    private func showNovoPenScanToast(_ toast: NovoPenScanToast) {
        withAnimation(.interpolatingSpring(duration: 0.35, bounce: 0)) {
            novoPenScanToast = toast
        }
        
        novoPenScanToastDismissTask?.cancel()
        novoPenScanToastDismissTask = Task {
            do {
                try await Task.sleep(for: .seconds(5))
                
                guard novoPenScanToast?.title == toast.title else {
                    return
                }
                
                dismissNovoPenScanToast()
            } catch {
                
            }
        }
    }
    
    private func dismissNovoPenScanToast() {
        withAnimation(.interpolatingSpring(duration: 0.35, bounce: 0)) {
            novoPenScanToast = nil
        }
        
        novoPenScanToastDismissTask?.cancel()
        novoPenScanToastDismissTask = nil
    }
    
    private func deleteSavedReaderLogIfNeeded() {
        guard !store.debugMode else {
            return
        }
        
        ReaderLogStore().delete()
    }
#endif
}
