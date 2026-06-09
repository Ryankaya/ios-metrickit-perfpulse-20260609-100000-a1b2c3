import Foundation
import MetricKit
import Combine
import os.signpost

// MARK: - MetricsViewModel

@MainActor
final class MetricsViewModel: NSObject, ObservableObject {

    // Published state
    @Published var snapshots: [MetricSnapshot] = []
    @Published var latestSnapshot: MetricSnapshot?
    @Published var isReceivingLive: Bool = false
    @Published var statusMessage: String = "Waiting for MetricKit payload…"

    // Persistence key
    private let storageKey = "perfpulse.metricSnapshots"

    override init() {
        super.init()
        loadPersisted()
        subscribe()
    }

    // MARK: - Subscribe

    private func subscribe() {
        MXMetricManager.shared.add(self)
        isReceivingLive = true
        statusMessage = "Subscribed to MetricKit. Payloads delivered ~24 h after first launch."
    }

    deinit {
        MXMetricManager.shared.remove(self)
    }

    // MARK: - Persistence

    func persist() {
        if let data = try? JSONEncoder().encode(snapshots) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func loadPersisted() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let saved = try? JSONDecoder().decode([MetricSnapshot].self, from: data) else {
            // Seed with simulated data so the UI has something to show
            snapshots = MetricsViewModel.simulatedHistory()
            latestSnapshot = snapshots.last
            return
        }
        snapshots = saved
        latestSnapshot = saved.last
    }

    // MARK: - Simulate (inject test data)

    func injectSimulatedPayload() {
        let now = Date()
        let snap = MetricSnapshot(
            capturedAt: now,
            begin: now.addingTimeInterval(-86_400),
            end: now,
            launchMs:      Double.random(in: 180...420),
            resumeMs:      Double.random(in: 40...120),
            peakMB:        Double.random(in: 48...128),
            cpuSec:        Double.random(in: 12...60),
            wifiDownMB:    Double.random(in: 5...80),
            wifiUpMB:      Double.random(in: 1...20),
            cellDownMB:    Double.random(in: 2...30),
            cellUpMB:      Double.random(in: 0.5...8),
            foregroundSec: Double.random(in: 300...3600),
            backgroundSec: Double.random(in: 30...600),
            diskWritesMB:  Double.random(in: 2...40),
            frameRate:     Double.random(in: 55...60)
        )
        snapshots.append(snap)
        if snapshots.count > 30 { snapshots.removeFirst() }
        latestSnapshot = snap
        statusMessage  = "Simulated payload injected at \(DateFormatter.shortTime.string(from: now))"
        persist()
    }

    func clearHistory() {
        snapshots = []
        latestSnapshot = nil
        statusMessage = "History cleared."
        persist()
    }

    // MARK: - Trend Data

    func trend(for keyPath: KeyPath<MetricSnapshot, Double?>, label: String) -> [TrendPoint] {
        snapshots.compactMap { snap in
            guard let v = snap[keyPath: keyPath] else { return nil }
            return TrendPoint(id: snap.id, date: snap.capturedAt, value: v, label: label)
        }
    }

    // MARK: - Simulated Seed History

    static func simulatedHistory() -> [MetricSnapshot] {
        var result: [MetricSnapshot] = []
        let now = Date()
        for i in stride(from: 13, through: 0, by: -1) {
            let base = now.addingTimeInterval(Double(-i) * 86_400)
            result.append(MetricSnapshot(
                capturedAt: base,
                begin:      base.addingTimeInterval(-86_400),
                end:        base,
                launchMs:      Double.random(in: 200...500),
                resumeMs:      Double.random(in: 50...130),
                peakMB:        Double.random(in: 55...110),
                cpuSec:        Double.random(in: 15...55),
                wifiDownMB:    Double.random(in: 4...90),
                wifiUpMB:      Double.random(in: 1...18),
                cellDownMB:    Double.random(in: 1...25),
                cellUpMB:      Double.random(in: 0.3...6),
                foregroundSec: Double.random(in: 240...4000),
                backgroundSec: Double.random(in: 20...700),
                diskWritesMB:  Double.random(in: 1...35),
                frameRate:     Double.random(in: 54...60)
            ))
        }
        return result
    }
}

// MARK: - MXMetricManagerSubscriber

extension MetricsViewModel: MXMetricManagerSubscriber {

    nonisolated func didReceive(_ payloads: [MXMetricPayload]) {
        let new = payloads.map { MetricSnapshot(capturedAt: Date(), payload: $0) }
        Task { @MainActor in
            self.snapshots.append(contentsOf: new)
            if self.snapshots.count > 30 { self.snapshots.removeFirst(self.snapshots.count - 30) }
            self.latestSnapshot = self.snapshots.last
            self.statusMessage  = "Received \(new.count) payload(s) from MetricKit"
            self.persist()
        }
    }

    nonisolated func didReceive(_ payloads: [MXDiagnosticPayload]) {
        // Handled by DiagnosticsViewModel
    }
}

// MARK: - DateFormatter helper

extension DateFormatter {
    static let shortTime: DateFormatter = {
        let f = DateFormatter()
        f.timeStyle = .medium
        f.dateStyle = .none
        return f
    }()
    static let shortDate: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .short
        f.timeStyle = .none
        return f
    }()
}
