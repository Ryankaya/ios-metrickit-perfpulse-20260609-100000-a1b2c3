import SwiftUI
import Charts

struct SignpostLabView: View {
    @ObservedObject var vm: SignpostViewModel

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    workloadPicker
                    runButton
                    if let ms = vm.lastDurationMs {
                        lastResultCard(ms)
                    }
                    if !vm.measurements.isEmpty {
                        chartSection
                        statsSection
                        historySection
                    }
                }
                .padding()
            }
            .navigationTitle("Signpost Lab")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(role: .destructive) { vm.clearAll() } label: {
                        Label("Clear", systemImage: "trash")
                    }
                    .disabled(vm.measurements.isEmpty)
                }
            }
        }
    }

    // MARK: - Subviews

    private var workloadPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Select Workload")
                .font(.headline)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(Array(SignpostMeasurement.WorkloadKind.allCases), id: \.self) { kind in
                    WorkloadTile(
                        kind: kind,
                        isSelected: vm.selectedWorkload == kind,
                        avg: vm.averageDuration(for: kind)
                    ) {
                        vm.selectedWorkload = kind
                    }
                }
            }
        }
        .padding()
        .background(.background, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
    }

    private var runButton: some View {
        Button {
            vm.runWorkload()
        } label: {
            HStack {
                if vm.isRunning {
                    ProgressView()
                        .tint(.white)
                        .scaleEffect(0.8)
                } else {
                    Image(systemName: "play.fill")
                }
                Text(vm.isRunning ? "Running…" : "Run \(vm.selectedWorkload.rawValue)")
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(vm.isRunning ? Color.gray : Color.accentColor, in: RoundedRectangle(cornerRadius: 14))
            .foregroundStyle(.white)
        }
        .disabled(vm.isRunning)
        .animation(.easeInOut(duration: 0.2), value: vm.isRunning)
    }

    private func lastResultCard(_ ms: Double) -> some View {
        HStack(spacing: 16) {
            ZStack {
                Circle().fill(Color.accentColor.opacity(0.15)).frame(width: 52, height: 52)
                Image(systemName: "clock.fill")
                    .font(.title3)
                    .foregroundStyle(Color.accentColor)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Last Measurement")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(String(format: "%.2f ms", ms))
                    .font(.title2.monospacedDigit().bold())
            }
            Spacer()
            speedBadge(ms)
        }
        .padding()
        .background(.background, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
    }

    private func speedBadge(_ ms: Double) -> some View {
        let (label, color) = speedRating(ms)
        return Text(label)
            .font(.caption.bold())
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.15), in: Capsule())
            .foregroundStyle(color)
    }

    private func speedRating(_ ms: Double) -> (String, Color) {
        switch ms {
        case ..<50:    return ("Fast", .green)
        case ..<200:   return ("Normal", .orange)
        default:       return ("Slow", .red)
        }
    }

    private var chartSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Duration History")
                .font(.headline)
            Chart(vm.measurements.prefix(20).reversed()) { meas in
                BarMark(
                    x: .value("Run", meas.measuredAt, unit: .second),
                    y: .value("ms", meas.durationMs)
                )
                .foregroundStyle(by: .value("Workload", meas.workloadKind.rawValue))
                .cornerRadius(4)
            }
            .frame(height: 180)
            .chartYAxis {
                AxisMarks(position: .leading) { val in
                    AxisGridLine()
                    AxisValueLabel {
                        if let v = val.as(Double.self) {
                            Text(String(format: "%.0f", v))
                                .font(.caption2)
                        }
                    }
                }
            }
            .chartXAxis(.hidden)
        }
        .padding()
        .background(.background, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
    }

    private var statsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Statistics by Workload")
                .font(.headline)
            ForEach(Array(SignpostMeasurement.WorkloadKind.allCases), id: \.self) { kind in
                if let avg = vm.averageDuration(for: kind),
                   let mn = vm.minDuration(for: kind),
                   let mx = vm.maxDuration(for: kind) {
                    HStack {
                        Image(systemName: kind.icon)
                            .foregroundStyle(Color.accentColor)
                            .frame(width: 20)
                        Text(kind.rawValue)
                            .font(.subheadline)
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(String(format: "avg %.1f ms", avg))
                                .font(.caption.monospacedDigit())
                                .fontWeight(.semibold)
                            Text(String(format: "%.0f – %.0f ms", mn, mx))
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    Divider()
                }
            }
        }
        .padding()
        .background(.background, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Recent Runs")
                .font(.headline)
            ForEach(vm.measurements.prefix(10)) { meas in
                HStack {
                    Image(systemName: meas.workloadKind.icon)
                        .foregroundStyle(.secondary)
                        .frame(width: 20)
                    Text(meas.name)
                        .font(.subheadline)
                    Spacer()
                    Text(String(format: "%.2f ms", meas.durationMs))
                        .font(.subheadline.monospacedDigit())
                        .fontWeight(.semibold)
                    Text(meas.measuredAt, style: .relative)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .frame(width: 60, alignment: .trailing)
                }
                Divider()
            }
        }
        .padding()
        .background(.background, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
    }
}

// MARK: - WorkloadTile

struct WorkloadTile: View {
    let kind: SignpostMeasurement.WorkloadKind
    let isSelected: Bool
    let avg: Double?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: kind.icon)
                    .font(.title2)
                    .foregroundStyle(isSelected ? .white : .accentColor)
                Text(kind.rawValue)
                    .font(.caption.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(isSelected ? .white : .primary)
                if let avg {
                    Text(String(format: "%.0f ms avg", avg))
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(isSelected ? .white.opacity(0.8) : .secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                isSelected ? Color.accentColor : Color.accentColor.opacity(0.08),
                in: RoundedRectangle(cornerRadius: 12)
            )
        }
    }
}
