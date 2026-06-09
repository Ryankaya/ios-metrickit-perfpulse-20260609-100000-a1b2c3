import Foundation
import MetricKit

// MARK: - Metric Snapshot (serialisable snapshot of an MXMetricPayload)

struct MetricSnapshot: Identifiable, Codable {
    let id: UUID
    let capturedAt: Date
    let timeStampBegin: Date
    let timeStampEnd: Date

    // Launch
    let timeToFirstDrawAvg: Double?       // ms
    let timeToFirstDrawMedian: Double?
    let applicationResumeAvg: Double?
    let applicationResumeMedian: Double?

    // Memory
    let peakMemoryMB: Double?
    let avgSuspendedMemoryMB: Double?

    // CPU
    let cumulativeCPUSec: Double?
    let cumulativeCPUInstructionsKilo: Double?

    // Network
    let cumulativeWifiUploadMB: Double?
    let cumulativeWifiDownloadMB: Double?
    let cumulativeCellUploadMB: Double?
    let cumulativeCellDownloadMB: Double?

    // Disk
    let cumulativeLogicalWritesMB: Double?

    // App run time
    let cumulativeForegroundSec: Double?
    let cumulativeBackgroundSec: Double?

    // Display
    let avgFrameRate: Double?

    init(id: UUID = UUID(),
         capturedAt: Date = Date(),
         payload: MXMetricPayload) {
        self.id = id
        self.capturedAt = capturedAt
        self.timeStampBegin = payload.timeStampBegin
        self.timeStampEnd = payload.timeStampEnd

        // Launch — extract first histogram bucket start time
        let launch = payload.applicationLaunchMetrics
        if let firstBucket = launch?.histogrammedTimeToFirstDraw.bucketEnumerator
            .allObjects.first as? MXHistogramBucket<UnitDuration> {
            timeToFirstDrawAvg    = firstBucket.bucketStart.converted(to: .milliseconds).value
            timeToFirstDrawMedian = timeToFirstDrawAvg
        } else {
            timeToFirstDrawAvg    = nil
            timeToFirstDrawMedian = nil
        }
        if let firstBucket = launch?.histogrammedApplicationResumeTime.bucketEnumerator
            .allObjects.first as? MXHistogramBucket<UnitDuration> {
            applicationResumeAvg    = firstBucket.bucketStart.converted(to: .milliseconds).value
            applicationResumeMedian = applicationResumeAvg
        } else {
            applicationResumeAvg    = nil
            applicationResumeMedian = nil
        }

        // Memory
        peakMemoryMB         = payload.memoryMetrics?.peakMemoryUsage.converted(to: .megabytes).value
        avgSuspendedMemoryMB = payload.memoryMetrics?.averageSuspendedMemory
            .averageMeasurement.converted(to: .megabytes).value

        // CPU — cumulativeCPUTime is Measurement<UnitDuration>; instructions use raw value
        cumulativeCPUSec              = payload.cpuMetrics?.cumulativeCPUTime.converted(to: .seconds).value
        cumulativeCPUInstructionsKilo = payload.cpuMetrics?.cumulativeCPUInstructions.value

        // Network
        cumulativeWifiUploadMB   = payload.networkTransferMetrics?.cumulativeWifiUpload.converted(to: .megabytes).value
        cumulativeWifiDownloadMB = payload.networkTransferMetrics?.cumulativeWifiDownload.converted(to: .megabytes).value
        cumulativeCellUploadMB   = payload.networkTransferMetrics?.cumulativeCellularUpload.converted(to: .megabytes).value
        cumulativeCellDownloadMB = payload.networkTransferMetrics?.cumulativeCellularDownload.converted(to: .megabytes).value

        // Disk
        cumulativeLogicalWritesMB = payload.diskIOMetrics?.cumulativeLogicalWrites.converted(to: .megabytes).value

        // App run time
        let runTime = payload.applicationTimeMetrics
        cumulativeForegroundSec = runTime?.cumulativeForegroundTime.converted(to: .seconds).value
        cumulativeBackgroundSec = runTime?.cumulativeBackgroundTime.converted(to: .seconds).value

        // Display — averagePixelLuminance is optional
        avgFrameRate = payload.displayMetrics?.averagePixelLuminance?.averageMeasurement.value
    }

    // Failable init for previews / simulated data
    init(id: UUID = UUID(),
         capturedAt: Date,
         begin: Date,
         end: Date,
         launchMs: Double?,
         resumeMs: Double?,
         peakMB: Double?,
         cpuSec: Double?,
         wifiDownMB: Double?,
         wifiUpMB: Double?,
         cellDownMB: Double?,
         cellUpMB: Double?,
         foregroundSec: Double?,
         backgroundSec: Double?,
         diskWritesMB: Double?,
         frameRate: Double?) {
        self.id = id
        self.capturedAt = capturedAt
        self.timeStampBegin = begin
        self.timeStampEnd = end
        self.timeToFirstDrawAvg = launchMs
        self.timeToFirstDrawMedian = launchMs
        self.applicationResumeAvg = resumeMs
        self.applicationResumeMedian = resumeMs
        self.peakMemoryMB = peakMB
        self.avgSuspendedMemoryMB = peakMB.map { $0 * 0.4 }
        self.cumulativeCPUSec = cpuSec
        self.cumulativeCPUInstructionsKilo = cpuSec.map { $0 * 1_200 }
        self.cumulativeWifiDownloadMB = wifiDownMB
        self.cumulativeWifiUploadMB = wifiUpMB
        self.cumulativeCellDownloadMB = cellDownMB
        self.cumulativeCellUploadMB = cellUpMB
        self.cumulativeForegroundSec = foregroundSec
        self.cumulativeBackgroundSec = backgroundSec
        self.cumulativeLogicalWritesMB = diskWritesMB
        self.avgFrameRate = frameRate
    }
}

// MARK: - Diagnostic Entry

struct DiagnosticEntry: Identifiable, Codable {
    let id: UUID
    let capturedAt: Date
    let kind: DiagnosticKind
    let callStackSummary: String
    let durationMs: Double?

    enum DiagnosticKind: String, Codable, CaseIterable {
        case crash       = "Crash"
        case hang        = "Hang"
        case cpuException = "CPU Exception"
        case diskWrite   = "Disk Write Exception"
        case appLaunch   = "App Launch Diagnostic"
    }
}

// MARK: - Signpost Measurement

struct SignpostMeasurement: Identifiable, Codable {
    let id: UUID
    let name: String
    let workloadKind: WorkloadKind
    let durationMs: Double
    let measuredAt: Date

    enum WorkloadKind: String, Codable, CaseIterable {
        case jsonParsing   = "JSON Parsing"
        case imageDecode   = "Image Decode"
        case sorting       = "Array Sort"
        case hashing       = "SHA-256 Hashing"
        case matrixMul     = "Matrix Multiply"

        var icon: String {
            switch self {
            case .jsonParsing:  return "doc.text"
            case .imageDecode:  return "photo"
            case .sorting:      return "arrow.up.arrow.down"
            case .hashing:      return "lock.shield"
            case .matrixMul:    return "grid"
            }
        }
    }
}

// MARK: - Trend Point (for Swift Charts)

struct TrendPoint: Identifiable {
    let id: UUID
    let date: Date
    let value: Double
    let label: String
}
