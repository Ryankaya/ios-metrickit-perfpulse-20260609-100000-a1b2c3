import SwiftUI

@main
struct PerfPulseApp: App {

    @StateObject private var metricsVM      = MetricsViewModel()
    @StateObject private var diagnosticsVM  = DiagnosticsViewModel()
    @StateObject private var signpostVM     = SignpostViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(metricsVM)
                .environmentObject(diagnosticsVM)
                .environmentObject(signpostVM)
        }
    }
}
