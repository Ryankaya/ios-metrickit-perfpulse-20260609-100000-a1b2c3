import Foundation
import os.signpost
import MetricKit
import CryptoKit

@MainActor
final class SignpostViewModel: ObservableObject {

    @Published var measurements: [SignpostMeasurement] = []
    @Published var isRunning: Bool = false
    @Published var lastDurationMs: Double? = nil
    @Published var selectedWorkload: SignpostMeasurement.WorkloadKind = .jsonParsing

    private let storageKey = "perfpulse.signposts"

    // MetricKit signpost log (picked up by MXMetricManager automatically)
    private let signpostLog = MXMetricManager.makeLogHandle(category: "PerfPulseWorkloads")

    init() {
        loadPersisted()
    }

    // MARK: - Run

    func runWorkload() {
        guard !isRunning else { return }
        isRunning = true

        let kind = selectedWorkload
        let log  = signpostLog

        Task.detached(priority: .userInitiated) {
            let spid = OSSignpostID(log: log)
            os_signpost(.begin, log: log, name: "Workload", signpostID: spid,
                        "Starting %{public}s", kind.rawValue)

            let start = DispatchTime.now()
            await Self.execute(kind)
            let end   = DispatchTime.now()

            os_signpost(.end, log: log, name: "Workload", signpostID: spid,
                        "Finished %{public}s", kind.rawValue)

            let nanos = Double(end.uptimeNanoseconds - start.uptimeNanoseconds)
            let ms    = nanos / 1_000_000

            await MainActor.run {
                let meas = SignpostMeasurement(
                    id: UUID(),
                    name: "\(kind.rawValue) #\(self.measurements.filter { $0.workloadKind == kind }.count + 1)",
                    workloadKind: kind,
                    durationMs: ms,
                    measuredAt: Date()
                )
                self.measurements.insert(meas, at: 0)
                if self.measurements.count > 50 { self.measurements.removeLast() }
                self.lastDurationMs = ms
                self.isRunning = false
                self.persist()
            }
        }
    }

    // MARK: - Workload Implementations

    private static func execute(_ kind: SignpostMeasurement.WorkloadKind) async {
        switch kind {
        case .jsonParsing:  await jsonParsingWorkload()
        case .imageDecode:  await imageDecodeWorkload()
        case .sorting:      await sortingWorkload()
        case .hashing:      await hashingWorkload()
        case .matrixMul:    await matrixMultiplyWorkload()
        }
    }

    private static func jsonParsingWorkload() async {
        let count = 10_000
        struct Item: Codable { let id: Int; let name: String; let value: Double }
        let items = (0..<count).map { Item(id: $0, name: "item_\($0)", value: Double($0) * 3.14) }
        if let data = try? JSONEncoder().encode(items) {
            _ = try? JSONDecoder().decode([Item].self, from: data)
        }
    }

    private static func imageDecodeWorkload() async {
        // Build a 512×512 ARGB bitmap in memory
        let side = 512
        var pixels = [UInt32](repeating: 0xFF_FF_FF_FF, count: side * side)
        for y in 0..<side {
            for x in 0..<side {
                let r = UInt32((x * 255) / side)
                let g = UInt32((y * 255) / side)
                let b = UInt32(128)
                pixels[y * side + x] = 0xFF_00_00_00 | (r << 16) | (g << 8) | b
            }
        }
        // Simulate encoding overhead
        _ = pixels.withUnsafeBytes { Data($0) }
    }

    private static func sortingWorkload() async {
        var arr = (0..<200_000).map { _ in Int.random(in: 0..<1_000_000) }
        arr.sort()
        _ = arr.first
    }

    private static func hashingWorkload() async {
        let data = Data(repeating: 0xAB, count: 1_024 * 1_024) // 1 MB
        for _ in 0..<20 {
            _ = SHA256.hash(data: data)
        }
    }

    private static func matrixMultiplyWorkload() async {
        let n = 200
        var a = [[Double]](repeating: [Double](repeating: 1.0, count: n), count: n)
        var b = [[Double]](repeating: [Double](repeating: 1.0, count: n), count: n)
        var c = [[Double]](repeating: [Double](repeating: 0.0, count: n), count: n)
        for i in 0..<n {
            for k in 0..<n {
                for j in 0..<n {
                    c[i][j] += a[i][k] * b[k][j]
                }
            }
        }
        _ = c[0][0]
    }

    // MARK: - Persistence

    private func persist() {
        if let data = try? JSONEncoder().encode(measurements) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func loadPersisted() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let saved = try? JSONDecoder().decode([SignpostMeasurement].self, from: data) else { return }
        measurements = saved
    }

    func clearAll() {
        measurements = []
        persist()
    }

    // MARK: - Stats

    func averageDuration(for kind: SignpostMeasurement.WorkloadKind) -> Double? {
        let subset = measurements.filter { $0.workloadKind == kind }
        guard !subset.isEmpty else { return nil }
        return subset.map(\.durationMs).reduce(0, +) / Double(subset.count)
    }

    func minDuration(for kind: SignpostMeasurement.WorkloadKind) -> Double? {
        measurements.filter { $0.workloadKind == kind }.map(\.durationMs).min()
    }

    func maxDuration(for kind: SignpostMeasurement.WorkloadKind) -> Double? {
        measurements.filter { $0.workloadKind == kind }.map(\.durationMs).max()
    }
}
