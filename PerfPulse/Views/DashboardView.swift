import SwiftUI
import Charts

struct DashboardView: View {
    @ObservedObject var vm: MetricsViewModel

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    statusBanner
                    if let snap = vm.latestSnapshot {
                        launchSection(snap)
                        memorySection(snap)
                        cpuSection(snap)
                        networkSection(snap)
                        runTimeSection(snap)
                    } else {
                        emptyState
                    }
                }
                .padding()
            }
            .navigationTitle("Dashboard")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button {
                        vm.injectSimulatedPayload()
                    } label: {
                        Label("Simulate", systemImage: "plus.circle.fill")
                    }
                    Button(role: .destructive) {
                        vm.clearHistory()
                    } label: {
                        Label("Clear", systemImage: "trash")
                    }
                }
            }
        }
    }

    // MARK: - Subviews

    private var statusBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: vm.isReceivingLive ? "antenna.radiowaves.left.and.right" : "antenna.radiowaves.left.and.right.slash")
                .foregroundStyle(vm.isReceivingLive ? .green : .red)
                .opacity(vm.isReceivingLive ? 1 : 0.4)
            Text(vm.statusMessage)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(12)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "waveform.path.ecg")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("No Metric Data Yet")
                .font(.headline)
            Text("Tap **+** to inject a simulated payload, or wait for MetricKit to deliver real data (~24 h).")
                .font(.caption)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
        .padding(40)
    }

    // MARK: - Metric Sections

    private func launchSection(_ snap: MetricSnapshot) -> some View {
        MetricCard(title: "App Launch", systemImage: "bolt.fill", tint: .orange) {
            MetricRow("Time to First Draw", value: snap.timeToFirstDrawAvg, unit: "ms", format: "%.0f")
            MetricRow("Resume Time", value: snap.applicationResumeAvg, unit: "ms", format: "%.0f")
        }
    }

    private func memorySection(_ snap: MetricSnapshot) -> some View {
        MetricCard(title: "Memory", systemImage: "memorychip", tint: .purple) {
            MetricRow("Peak Usage", value: snap.peakMemoryMB, unit: "MB", format: "%.1f")
            MetricRow("Avg Suspended", value: snap.avgSuspendedMemoryMB, unit: "MB", format: "%.1f")
        }
    }

    private func cpuSection(_ snap: MetricSnapshot) -> some View {
        MetricCard(title: "CPU", systemImage: "cpu", tint: .red) {
            MetricRow("Cumulative CPU", value: snap.cumulativeCPUSec, unit: "s", format: "%.1f")
            MetricRow("Instructions", value: snap.cumulativeCPUInstructionsKilo, unit: "Ki", format: "%.0f")
        }
    }

    private func networkSection(_ snap: MetricSnapshot) -> some View {
        MetricCard(title: "Network", systemImage: "network", tint: .blue) {
            MetricRow("WiFi ↓", value: snap.cumulativeWifiDownloadMB, unit: "MB", format: "%.1f")
            MetricRow("WiFi ↑", value: snap.cumulativeWifiUploadMB, unit: "MB", format: "%.1f")
            MetricRow("Cellular ↓", value: snap.cumulativeCellDownloadMB, unit: "MB", format: "%.1f")
            MetricRow("Cellular ↑", value: snap.cumulativeCellUploadMB, unit: "MB", format: "%.1f")
        }
    }

    private func runTimeSection(_ snap: MetricSnapshot) -> some View {
        MetricCard(title: "App Run Time", systemImage: "timer", tint: .green) {
            MetricRow("Foreground", value: snap.cumulativeForegroundSec.map { $0 / 60 }, unit: "min", format: "%.1f")
            MetricRow("Background", value: snap.cumulativeBackgroundSec.map { $0 / 60 }, unit: "min", format: "%.1f")
            MetricRow("Disk Writes", value: snap.cumulativeLogicalWritesMB, unit: "MB", format: "%.1f")
        }
    }
}

// MARK: - Reusable Components

struct MetricCard<Content: View>: View {
    let title: String
    let systemImage: String
    let tint: Color
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(title, systemImage: systemImage)
                    .font(.headline)
                    .foregroundStyle(tint)
                Spacer()
            }
            Divider()
            content
        }
        .padding()
        .background(.background, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
    }
}

struct MetricRow: View {
    let label: String
    let displayValue: String

    init(_ label: String, value: Double?, unit: String, format: String) {
        self.label = label
        if let v = value {
            self.displayValue = String(format: format, v) + " " + unit
        } else {
            self.displayValue = "—"
        }
    }

    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(displayValue)
                .font(.subheadline.monospacedDigit())
                .fontWeight(.semibold)
        }
    }
}
