import Foundation
import MetricKit

@MainActor
final class DiagnosticsViewModel: NSObject, ObservableObject {

    @Published var entries: [DiagnosticEntry] = []
    @Published var statusMessage: String = "No diagnostics received yet."

    private let storageKey = "perfpulse.diagnostics"

    override init() {
        super.init()
        loadPersisted()
        MXMetricManager.shared.add(self)
    }

    deinit {
        MXMetricManager.shared.remove(self)
    }

    // MARK: - Persistence

    private func persist() {
        if let data = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func loadPersisted() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let saved = try? JSONDecoder().decode([DiagnosticEntry].self, from: data) else {
            entries = Self.simulatedDiagnostics()
            return
        }
        entries = saved
    }

    // MARK: - Simulate

    func injectSimulatedDiagnostic() {
        let kinds = DiagnosticEntry.DiagnosticKind.allCases
        let kind = kinds.randomElement()!
        let entry = DiagnosticEntry(
            id: UUID(),
            capturedAt: Date(),
            kind: kind,
            callStackSummary: Self.fakStack(for: kind),
            durationMs: kind == .hang ? Double.random(in: 500...5000) : nil
        )
        entries.insert(entry, at: 0)
        statusMessage = "Injected simulated \(kind.rawValue) diagnostic"
        persist()
    }

    func clearAll() {
        entries = []
        statusMessage = "Diagnostics cleared."
        persist()
    }

    // MARK: - Helpers

    private static func fakStack(for kind: DiagnosticEntry.DiagnosticKind) -> String {
        switch kind {
        case .crash:
            return """
            0 libswiftCore.dylib        0x1a2b + 42
            1 PerfPulse                 ContentView.body.getter + 128
            2 SwiftUI                   AttributeGraph._update() + 64
            3 libdispatch.dylib         _dispatch_main_queue_callback_4CF + 18
            """
        case .hang:
            return """
            0 libsystem_kernel.dylib    mach_msg_trap + 8
            1 CoreFoundation            CFRunLoopRunSpecific + 600
            2 PerfPulse                 MetricsViewModel.heavySync() + 312
            """
        case .cpuException:
            return """
            0 PerfPulse                 SignpostViewModel.matrixMultiply() + 88
            1 PerfPulse                 WorkloadRunner.run(_:) + 44
            2 libdispatch.dylib         _dispatch_call_block_and_release + 12
            """
        case .diskWrite:
            return """
            0 libsystem_kernel.dylib    write + 8
            1 Foundation                NSData.write(to:atomically:) + 64
            2 PerfPulse                 MetricsViewModel.persist() + 96
            """
        case .appLaunch:
            return """
            0 PerfPulse                 AppDelegate.application(_:didFinishLaunchingWithOptions:) + 200
            1 UIKitCore                 UIApplication.callInitialReachabilityCheck + 88
            """
        }
    }

    private static func simulatedDiagnostics() -> [DiagnosticEntry] {
        let kinds: [DiagnosticEntry.DiagnosticKind] = [.hang, .cpuException, .crash, .diskWrite, .appLaunch]
        return kinds.enumerated().map { idx, kind in
            DiagnosticEntry(
                id: UUID(),
                capturedAt: Date().addingTimeInterval(Double(-(idx + 1)) * 86_400),
                kind: kind,
                callStackSummary: fakStack(for: kind),
                durationMs: kind == .hang ? Double.random(in: 600...4000) : nil
            )
        }
    }
}

// MARK: - MXMetricManagerSubscriber

extension DiagnosticsViewModel: MXMetricManagerSubscriber {

    nonisolated func didReceive(_ payloads: [MXMetricPayload]) { }

    nonisolated func didReceive(_ payloads: [MXDiagnosticPayload]) {
        var parsed: [DiagnosticEntry] = []

        for payload in payloads {
            // Crashes
            for diag in payload.crashDiagnostics ?? [] {
                parsed.append(DiagnosticEntry(
                    id: UUID(),
                    capturedAt: Date(),
                    kind: .crash,
                    callStackSummary: diag.callStackTree.jsonRepresentation().prefix(400).description,
                    durationMs: nil
                ))
            }
            // Hangs
            for diag in payload.hangDiagnostics ?? [] {
                parsed.append(DiagnosticEntry(
                    id: UUID(),
                    capturedAt: Date(),
                    kind: .hang,
                    callStackSummary: diag.callStackTree.jsonRepresentation().prefix(400).description,
                    durationMs: diag.hangDuration.converted(to: .milliseconds).value
                ))
            }
            // CPU Exception
            for diag in payload.cpuExceptionDiagnostics ?? [] {
                parsed.append(DiagnosticEntry(
                    id: UUID(),
                    capturedAt: Date(),
                    kind: .cpuException,
                    callStackSummary: diag.callStackTree.jsonRepresentation().prefix(400).description,
                    durationMs: diag.totalCPUTime.converted(to: .milliseconds).value
                ))
            }
            // Disk Write Exception
            for diag in payload.diskWriteExceptionDiagnostics ?? [] {
                parsed.append(DiagnosticEntry(
                    id: UUID(),
                    capturedAt: Date(),
                    kind: .diskWrite,
                    callStackSummary: diag.callStackTree.jsonRepresentation().prefix(400).description,
                    durationMs: nil
                ))
            }
        }

        guard !parsed.isEmpty else { return }
        Task { @MainActor in
            self.entries.insert(contentsOf: parsed, at: 0)
            self.statusMessage = "Received \(parsed.count) diagnostic(s) from MetricKit"
            if let data = try? JSONEncoder().encode(self.entries) {
                UserDefaults.standard.set(data, forKey: self.storageKey)
            }
        }
    }
}
