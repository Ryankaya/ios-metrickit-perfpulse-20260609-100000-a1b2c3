import SwiftUI
import Charts

struct HistoryView: View {
    @ObservedObject var vm: HistoryViewModel

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    metricPicker
                    summaryCards
                    trendChart
                    snapshotList
                }
                .padding()
            }
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    // MARK: - Metric Picker

    private var metricPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(HistoryViewModel.HistoryMetric.allCases) { metric in
                    FilterChip(
                        title: shortName(metric),
                        isSelected: vm.selectedMetric == metric,
                        tint: metric.color
                    ) {
                        vm.selectedMetric = metric
                    }
                }
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 4)
        }
    }

    private func shortName(_ m: HistoryViewModel.HistoryMetric) -> String {
        switch m {
        case .launchTime:  return "Launch"
        case .peakMemory:  return "Memory"
        case .cpuTime:     return "CPU"
        case .wifiDown:    return "WiFi ↓"
        case .foreground:  return "Foreground"
        case .diskWrites:  return "Disk"
        }
    }

    // MARK: - Summary Cards

    private var summaryCards: some View {
        let metric = vm.selectedMetric
        return HStack(spacing: 12) {
            StatMini(label: "Latest",  value: vm.latestValue, unit: unitString(metric), color: metric.color)
            StatMini(label: "Average", value: vm.average,     unit: unitString(metric), color: .secondary)
            StatMini(label: "Min",     value: vm.minValue,    unit: unitString(metric), color: .green)
            StatMini(label: "Max",     value: vm.maxValue,    unit: unitString(metric), color: .red)
        }
    }

    private func unitString(_ m: HistoryViewModel.HistoryMetric) -> String {
        switch m {
        case .launchTime:  return "ms"
        case .peakMemory:  return "MB"
        case .cpuTime:     return "s"
        case .wifiDown:    return "MB"
        case .foreground:  return "s"
        case .diskWrites:  return "MB"
        }
    }

    // MARK: - Trend Chart

    private var trendChart: some View {
        let points = vm.trendPoints
        let metric = vm.selectedMetric

        return VStack(alignment: .leading, spacing: 10) {
            Label(metric.rawValue, systemImage: "chart.xyaxis.line")
                .font(.headline)
                .foregroundStyle(metric.color)

            if points.isEmpty {
                Text("No data")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 180, alignment: .center)
            } else {
                Chart(points) { point in
                    AreaMark(
                        x: .value("Date", point.date),
                        y: .value("Value", point.value)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [metric.color.opacity(0.35), metric.color.opacity(0.05)],
                            startPoint: .top, endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.catmullRom)

                    LineMark(
                        x: .value("Date", point.date),
                        y: .value("Value", point.value)
                    )
                    .foregroundStyle(metric.color)
                    .lineStyle(StrokeStyle(lineWidth: 2))
                    .interpolationMethod(.catmullRom)

                    PointMark(
                        x: .value("Date", point.date),
                        y: .value("Value", point.value)
                    )
                    .foregroundStyle(metric.color)
                    .symbolSize(30)
                }
                .frame(height: 200)
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day, count: 3)) { val in
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading) { val in
                        AxisGridLine()
                        AxisValueLabel {
                            if let v = val.as(Double.self) {
                                Text(String(format: "%.0f", v)).font(.caption2)
                            }
                        }
                    }
                }
            }
        }
        .padding()
        .background(.background, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
    }

    // MARK: - Snapshot List

    private var snapshotList: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("All Snapshots (\(vm.metricsVM.snapshots.count))")
                .font(.headline)

            ForEach(vm.metricsVM.snapshots.reversed()) { snap in
                SnapshotRow(snap: snap, metric: vm.selectedMetric)
            }
        }
        .padding()
        .background(.background, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
    }
}

// MARK: - StatMini

struct StatMini: View {
    let label: String
    let value: Double?
    let unit: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
            if let v = value {
                Text(String(format: "%.1f", v))
                    .font(.subheadline.monospacedDigit().bold())
                    .foregroundStyle(color)
                Text(unit)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else {
                Text("—")
                    .font(.subheadline)
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(10)
        .background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
    }
}

// MARK: - SnapshotRow

struct SnapshotRow: View {
    let snap: MetricSnapshot
    let metric: HistoryViewModel.HistoryMetric

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(snap.capturedAt, style: .date)
                    .font(.subheadline.weight(.medium))
                Text(DateFormatter.shortDate.string(from: snap.timeStampBegin) + " → " +
                     DateFormatter.shortDate.string(from: snap.timeStampEnd))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if let v = snap[keyPath: metric.keyPath] {
                Text(String(format: "%.1f", v))
                    .font(.subheadline.monospacedDigit().bold())
                    .foregroundStyle(metric.color)
            } else {
                Text("—")
                    .foregroundStyle(.tertiary)
            }
        }
        Divider()
    }
}
