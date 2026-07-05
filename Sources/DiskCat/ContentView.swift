import AppKit
import SwiftUI

struct ContentView: View {
    @State private var root: DiskItem = .empty
    @State private var focus: DiskItem = .empty
    @State private var path: [DiskItem] = []
    @State private var selection: DiskItem?
    @State private var isScanning = false
    @State private var skippedItems = 0
    @State private var scanTask: Task<Void, Never>?

    var body: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            mainPane
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    chooseFolder()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "folder.fill")
                        Text("Scan Folder")
                    }
                }

                Button {
                    startScan(URL(fileURLWithPath: "/"))
                } label: {
                    Label("Scan Drive", systemImage: "internaldrive")
                }

                if isScanning {
                    Button {
                        scanTask?.cancel()
                    } label: {
                        Label("Stop", systemImage: "xmark.circle")
                    }
                }
            }
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("DiskCat")
                    .font(.largeTitle.bold())
                Text("Storage as an explorable map.")
                    .foregroundStyle(.secondary)
            }

            Divider()

            if root.size > 0 {
                VStack(alignment: .leading, spacing: 8) {
                    Label(root.formattedSize, systemImage: "chart.pie.fill")
                        .font(.title3.weight(.semibold))
                    Text(root.url.path)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(4)
                        .textSelection(.enabled)
                }

                if skippedItems > 0 {
                    Label("\(skippedItems) items skipped", systemImage: "lock.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Divider()

                Text("Largest Items")
                    .font(.headline)

                List(root.children.prefix(30), id: \.id, selection: $selection) { item in
                    Button {
                        jump(to: item)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: item.isDirectory ? "folder.fill" : "doc.fill")
                                .foregroundStyle(item.isDirectory ? .blue : .secondary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name)
                                    .lineLimit(1)
                                Text(item.formattedSize)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
                .listStyle(.sidebar)
            } else {
                Spacer()
                EmptyStateView(
                    title: "Pick a folder to scan",
                    systemImage: "square.grid.3x3.fill",
                    message: "DiskCat will turn it into a clickable treemap."
                )
                Spacer()
            }
        }
        .padding()
        .navigationSplitViewColumnWidth(min: 260, ideal: 310)
    }

    private var mainPane: some View {
        VStack(spacing: 0) {
            header
            Divider()

            ZStack {
                if isScanning {
                    VStack(spacing: 12) {
                        ProgressView()
                            .controlSize(.large)
                        Text("Scanning disk usage...")
                            .font(.headline)
                        Text("Large folders can take a moment.")
                            .foregroundStyle(.secondary)
                    }
                } else if focus.size > 0 {
                    TreemapView(
                        focus: focus,
                        selection: $selection,
                        onOpen: jump(to:),
                        onReveal: reveal(_:),
                        onTrash: moveToTrash(_:)
                    )
                } else {
                    EmptyStateView(
                        title: "No scan yet",
                        systemImage: "magnifyingglass",
                        message: "Scan your drive or choose a folder to find what is using space."
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(nsColor: .windowBackgroundColor))

            if let selection {
                Divider()
                inspector(for: selection)
            }
        }
    }

    private var header: some View {
        HeaderView(
            focus: focus,
            path: path,
            canGoBack: path.count > 1,
            onBack: zoomOut,
            onJump: jump(to:)
        )
    }

    private func inspector(for item: DiskItem) -> some View {
        InspectorView(item: item, onReveal: reveal(_:), onTrash: moveToTrash(_:))
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Scan"

        if panel.runModal() == .OK, let url = panel.url {
            startScan(url)
        }
    }

    private func startScan(_ url: URL) {
        scanTask?.cancel()
        isScanning = true
        selection = nil
        skippedItems = 0

        let scanner = DiskScanner()
        scanTask = Task {
            do {
                let (item, summary) = try await scanner.scan(url: url)
                await MainActor.run {
                    root = item
                    focus = item
                    path = [item]
                    skippedItems = summary.skippedItems
                    isScanning = false
                }
            } catch {
                await MainActor.run {
                    isScanning = false
                }
            }
        }
    }

    private func jump(to item: DiskItem) {
        selection = item
        guard item.isDirectory, !item.children.isEmpty else { return }

        if let existingIndex = path.firstIndex(of: item) {
            path = Array(path.prefix(through: existingIndex))
        } else {
            path.append(item)
        }
        focus = item
    }

    private func zoomOut() {
        guard path.count > 1 else { return }
        path.removeLast()
        focus = path.last ?? root
        selection = focus
    }

    private func reveal(_ item: DiskItem) {
        NSWorkspace.shared.activateFileViewerSelecting([item.url])
    }

    private func moveToTrash(_ item: DiskItem) {
        let alert = NSAlert()
        alert.messageText = "Move \"\(item.name)\" to the Trash?"
        alert.informativeText = "\(item.formattedSize) will be removed from the map after the next scan."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Move to Trash")
        alert.addButton(withTitle: "Cancel")

        guard alert.runModal() == .alertFirstButtonReturn else { return }

        do {
            try FileManager.default.trashItem(at: item.url, resultingItemURL: nil)
            selection = nil
            startScan(focus.url)
        } catch {
            let errorAlert = NSAlert(error: error)
            errorAlert.runModal()
        }
    }
}

private struct EmptyStateView: View {
    let title: String
    let systemImage: String
    let message: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(.secondary)
            Text(title)
                .font(.title3.weight(.semibold))
            Text(message)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 300)
        }
        .padding(24)
    }
}

private struct HeaderView: View {
    let focus: DiskItem
    let path: [DiskItem]
    let canGoBack: Bool
    let onBack: () -> Void
    let onJump: (DiskItem) -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button {
                onBack()
            } label: {
                Label("Back", systemImage: "chevron.left")
            }
            .disabled(!canGoBack)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(path) { item in
                        Button {
                            onJump(item)
                        } label: {
                            Text(item.name)
                                .lineLimit(1)
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .padding(.vertical, 2)
            }

            Spacer()

            if focus.size > 0 {
                Text(focus.formattedSize)
                    .font(.headline)
                    .monospacedDigit()
            }
        }
        .padding(12)
    }
}

private struct InspectorView: View {
    let item: DiskItem
    let onReveal: (DiskItem) -> Void
    let onTrash: (DiskItem) -> Void

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: item.isDirectory ? "folder.fill" : "doc.fill")
                .font(.title2)
                .foregroundStyle(item.isDirectory ? .blue : .secondary)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.headline)
                    .lineLimit(1)
                Text("\(item.formattedSize) - \(item.url.path)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .textSelection(.enabled)
            }

            Spacer()

            Button {
                onReveal(item)
            } label: {
                Label("Reveal", systemImage: "finder")
            }

            Button(role: .destructive) {
                onTrash(item)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
        .padding(12)
        .background(.bar)
    }
}
