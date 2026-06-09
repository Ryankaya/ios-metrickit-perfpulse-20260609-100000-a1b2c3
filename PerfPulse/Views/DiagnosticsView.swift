import SwiftUI

struct DiagnosticsView: View {
    @ObservedObject var vm: DiagnosticsViewModel
    @State private var selectedEntry: DiagnosticEntry? = nil
    @State private var filterKind: DiagnosticEntry.DiagnosticKind? = nil

    var filtered: [DiagnosticEntry] {
        guard let k = filterKind else { return vm.entries }
        return vm.entries.filter { $0.kind == k }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                filterBar
                List(filtered) { entry in
                    DiagnosticRow(entry: entry)
                        .onTapGesture { selectedEntry = entry }
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .listRowInsets(.init(top: 4, leading: 16, bottom: 4, trailing: 16))
                }
                .listStyle(.plain)
                .overlay {
                    if filtered.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "checkmark.shield")
                                .font(.system(size: 44))
                                .foregroundStyle(.secondary)
                            Text("No Diagnostics")
                                .font(.headline)
                            Text("Inject a simulated diagnostic or wait for real data.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding(32)
                    }
                }
            }
            .navigationTitle("Diagnostics")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button {
                        vm.injectSimulatedDiagnostic()
                    } label: {
                        Label("Inject", systemImage: "plus.circle.fill")
                    }
                    Button(role: .destructive) {
                        vm.clearAll()
                    } label: {
                        Label("Clear", systemImage: "trash")
                    }
                }
            }
            .sheet(item: $selectedEntry) { entry in
                DiagnosticDetailSheet(entry: entry)
            }
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(title: "All", isSelected: filterKind == nil) {
                    filterKind = nil
                }
                ForEach(DiagnosticEntry.DiagnosticKind.allCases, id: \.self) { kind in
                    FilterChip(title: kind.rawValue,
                               isSelected: filterKind == kind,
                               tint: kind.color) {
                        filterKind = filterKind == kind ? nil : kind
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
    }
}

// MARK: - Diagnostic Row

struct DiagnosticRow: View {
    let entry: DiagnosticEntry

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(entry.kind.color.opacity(0.15))
                    .frame(width: 44, height: 44)
                Image(systemName: entry.kind.icon)
                    .foregroundStyle(entry.kind.color)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(entry.kind.rawValue)
                    .font(.headline)
                if let ms = entry.durationMs {
                    Text(String(format: "Duration: %.0f ms", ms))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text(entry.capturedAt, style: .relative)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(12)
        .background(.background, in: RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.05), radius: 6, y: 3)
    }
}

// MARK: - Detail Sheet

struct DiagnosticDetailSheet: View {
    let entry: DiagnosticEntry
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Header badge
                    HStack {
                        Label(entry.kind.rawValue, systemImage: entry.kind.icon)
                            .font(.title3.bold())
                            .foregroundStyle(entry.kind.color)
                        Spacer()
                    }
                    .padding()
                    .background(entry.kind.color.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))

                    // Meta
                    VStack(alignment: .leading, spacing: 8) {
                        InfoRow(label: "Captured", value: entry.capturedAt.formatted(date: .abbreviated, time: .shortened))
                        if let ms = entry.durationMs {
                            InfoRow(label: "Duration", value: String(format: "%.0f ms", ms))
                        }
                        InfoRow(label: "ID", value: entry.id.uuidString.prefix(18).description + "…")
                    }
                    .padding()
                    .background(.background, in: RoundedRectangle(cornerRadius: 14))
                    .shadow(color: .black.opacity(0.05), radius: 6, y: 3)

                    // Call stack
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Call Stack")
                            .font(.headline)
                        ScrollView(.horizontal, showsIndicators: false) {
                            Text(entry.callStackSummary)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding()
                    .background(.background, in: RoundedRectangle(cornerRadius: 14))
                    .shadow(color: .black.opacity(0.05), radius: 6, y: 3)
                }
                .padding()
            }
            .navigationTitle("Diagnostic Detail")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Helpers

struct InfoRow: View {
    let label: String
    let value: String
    var body: some View {
        HStack {
            Text(label).foregroundStyle(.secondary).font(.subheadline)
            Spacer()
            Text(value).font(.subheadline.monospacedDigit()).fontWeight(.semibold)
        }
    }
}

struct FilterChip: View {
    let title: String
    let isSelected: Bool
    var tint: Color = .accentColor
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? tint : tint.opacity(0.1), in: Capsule())
                .foregroundStyle(isSelected ? .white : tint)
        }
    }
}

// MARK: - DiagnosticKind extensions

extension DiagnosticEntry.DiagnosticKind {
    var color: Color {
        switch self {
        case .crash:        return .red
        case .hang:         return .orange
        case .cpuException: return .yellow
        case .diskWrite:    return .brown
        case .appLaunch:    return .blue
        }
    }

    var icon: String {
        switch self {
        case .crash:        return "exclamationmark.triangle.fill"
        case .hang:         return "tortoise.fill"
        case .cpuException: return "cpu"
        case .diskWrite:    return "externaldrive.fill"
        case .appLaunch:    return "bolt.fill"
        }
    }
}
