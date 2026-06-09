import Foundation
import SwiftUI

@MainActor
final class HistoryViewModel: ObservableObject {

    // Backed by MetricsViewModel snapshots — injected via initialiser
    let metricsVM: MetricsViewModel

    @Published var selectedMetric: HistoryMetric = .launchTime

    init(metricsVM: MetricsViewModel) {
        self.metricsVM = metricsVM
    }

    enum HistoryMetric: String, CaseIterable, Identifiable {
        case launchTime   = "Launch Time (ms)"
        case peakMemory   = "Peak Memory (MB)"
        case cpuTime      = "CPU Time (s)"
        case wifiDown     = "WiFi Download (MB)"
        case foreground   = "Foreground Time (s)"
        case diskWrites   = "Disk Writes (MB)"

        var id: String { rawValue }

        var color: Color {
            switch self {
            case .launchTime:  return .orange
            case .peakMemory:  return .purple
            case .cpuTime:     return .red
            case .wifiDown:    return .blue
            case .foreground:  return .green
            case .diskWrites:  return .brown
            }
        }

        var keyPath: KeyPath<MetricSnapshot, Double?> {
            switch self {
            case .launchTime:  return \.timeToFirstDrawAvg
            case .peakMemory:  return \.peakMemoryMB
            case .cpuTime:     return \.cumulativeCPUSec
            case .wifiDown:    return \.cumulativeWifiDownloadMB
            case .foreground:  return \.cumulativeForegroundSec
            case .diskWrites:  return \.cumulativeLogicalWritesMB
            }
        }
    }

    var trendPoints: [TrendPoint] {
        metricsVM.snapshots.compactMap { snap in
            guard let v = snap[keyPath: selectedMetric.keyPath] else { return nil }
            return TrendPoint(id: snap.id, date: snap.capturedAt, value: v, label: selectedMetric.rawValue)
        }
    }

    var latestValue: Double? {
        metricsVM.snapshots.last?[keyPath: selectedMetric.keyPath]
    }

    var average: Double? {
        let vals = metricsVM.snapshots.compactMap { $0[keyPath: selectedMetric.keyPath] }
        guard !vals.isEmpty else { return nil }
        return vals.reduce(0, +) / Double(vals.count)
    }

    var minValue: Double? {
        metricsVM.snapshots.compactMap { $0[keyPath: selectedMetric.keyPath] }.min()
    }

    var maxValue: Double? {
        metricsVM.snapshots.compactMap { $0[keyPath: selectedMetric.keyPath] }.max()
    }
}
