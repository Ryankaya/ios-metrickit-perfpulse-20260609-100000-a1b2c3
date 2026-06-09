import SwiftUI

struct ContentView: View {
    @EnvironmentObject var metricsVM:     MetricsViewModel
    @EnvironmentObject var diagnosticsVM: DiagnosticsViewModel
    @EnvironmentObject var signpostVM:    SignpostViewModel

    var body: some View {
        TabView {
            DashboardView(vm: metricsVM)
                .tabItem {
                    Label("Dashboard", systemImage: "waveform.path.ecg.rectangle")
                }

            DiagnosticsView(vm: diagnosticsVM)
                .tabItem {
                    Label("Diagnostics", systemImage: "exclamationmark.shield")
                }
                .badge(diagnosticsVM.entries.filter { $0.kind == .crash }.count > 0 ? "!" : nil)

            SignpostLabView(vm: signpostVM)
                .tabItem {
                    Label("Signpost Lab", systemImage: "stopwatch")
                }

            HistoryView(vm: HistoryViewModel(metricsVM: metricsVM))
                .tabItem {
                    Label("History", systemImage: "chart.xyaxis.line")
                }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(MetricsViewModel())
        .environmentObject(DiagnosticsViewModel())
        .environmentObject(SignpostViewModel())
}
