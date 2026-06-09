# PerfPulse — MetricKit Performance Dashboard

A production-quality iOS app that demonstrates **MetricKit** — Apple's framework for collecting on-device app performance and diagnostic data. PerfPulse monitors itself: it subscribes to MetricKit payloads, visualises real (or simulated) data, measures custom workloads using `mxSignpost`, and surfaces diagnostic events such as crashes, hangs, and CPU exceptions.

## Features

### 📊 Dashboard Tab
- Subscribes to `MXMetricManager` via `MXMetricManagerSubscriber`
- Parses `MXMetricPayload` on receipt: app launch time, memory, CPU, network, disk I/O, foreground/background run time
- Simulated-payload injection for instant demo without waiting 24 h

### 🛡 Diagnostics Tab
- Receives `MXDiagnosticPayload` callbacks: crashes (`MXCrashDiagnostic`), hangs (`MXHangDiagnostic`), CPU exceptions, disk-write exceptions
- Displays call-stack summaries and hang durations
- Filter bar by diagnostic kind; detail sheet with full call stack

### ⏱ Signpost Lab Tab
- Uses `MXMetricManager.makeLogHandle(category:)` + `os_signpost(.begin/.end)` to instrument real workloads
- Five measurable workloads: JSON parsing (10 k items), pixel-buffer image decode, 200 k element sort, 20× SHA-256 hash, 200×200 matrix multiply
- Per-workload average / min / max statistics
- Bar chart of recent run durations via **Swift Charts**

### 📈 History Tab
- Trend line (AreaMark + LineMark, `.catmullRom`) of any metric over time
- 6 selectable metrics: launch time, peak memory, CPU time, WiFi download, foreground time, disk writes
- Summary stats: latest / average / min / max
- Full snapshot list

## Architecture

Strict **MVVM** with `@MainActor` ViewModels:

| Layer | Files |
|-------|-------|
| Models | `MetricSnapshot`, `DiagnosticEntry`, `SignpostMeasurement`, `TrendPoint` |
| ViewModels | `MetricsViewModel`, `DiagnosticsViewModel`, `SignpostViewModel`, `HistoryViewModel` |
| Views | `DashboardView`, `DiagnosticsView`, `SignpostLabView`, `HistoryView`, `ContentView` |

## MetricKit APIs Used

- `MXMetricManager.shared.add(_:)` — register subscriber
- `MXMetricManager.makeLogHandle(category:)` — custom signpost log
- `MXMetricManagerSubscriber.didReceive(_:MXMetricPayload)` — metric callbacks
- `MXMetricManagerSubscriber.didReceive(_:MXDiagnosticPayload)` — diagnostic callbacks
- `MXAppLaunchMetric` — histogrammed time-to-first-draw / resume
- `MXMemoryMetric` — peak + suspended memory
- `MXCPUMetric` — cumulative CPU time + instructions
- `MXNetworkTransferMetric` — WiFi + cellular upload/download
- `MXDiskIOMetric` — logical writes
- `MXAppRunTimeMetric` — foreground + background time
- `MXDisplayMetric` — pixel luminance
- `MXCrashDiagnostic`, `MXHangDiagnostic`, `MXCPUExceptionDiagnostic`, `MXDiskWriteExceptionDiagnostic`
- `MXCallStackTree` — call stack data
- `os_signpost(.begin / .end)` with `MXMetricManager` log handle

## Apple Documentation

- **MetricKit Overview** — https://developer.apple.com/documentation/metrickit
- **MXMetricManager** — https://developer.apple.com/documentation/metrickit/mxmetricmanager
- **MXMetricManagerSubscriber** — https://developer.apple.com/documentation/metrickit/mxmetricmanagersubscriber
- **MXDiagnosticPayload** — https://developer.apple.com/documentation/metrickit/mxdiagnosticpayload
- **Improving Your App's Performance** (WWDC20) — https://developer.apple.com/videos/play/wwdc2020/10077/
- **Identify Trends with the Power and Performance API** (WWDC21) — https://developer.apple.com/videos/play/wwdc2021/10230/

## Requirements

- iOS 16.2+
- Xcode 15+
- Swift 5.9

> **Note:** MetricKit payloads are delivered by the OS approximately once every 24 hours (or immediately in TestFlight). Use the **Simulate** button in the Dashboard tab to inject realistic test data instantly.
