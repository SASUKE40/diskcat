import SwiftUI

struct TreemapView: View {
    let focus: DiskItem
    @Binding var selection: DiskItem?
    let onOpen: (DiskItem) -> Void
    let onReveal: (DiskItem) -> Void
    let onTrash: (DiskItem) -> Void

    var body: some View {
        GeometryReader { proxy in
            let rect = CGRect(origin: .zero, size: proxy.size).insetBy(dx: 14, dy: 14)
            let tiles = TreemapLayout.tiles(for: focus, in: rect)

            ZStack(alignment: .topLeading) {
                ForEach(tiles) { tile in
                    TileView(
                        tile: tile,
                        isSelected: selection?.id == tile.item.id,
                        color: color(for: tile.item, depth: tile.depth)
                    )
                    .frame(width: tile.rect.width, height: tile.rect.height)
                    .position(x: tile.rect.midX, y: tile.rect.midY)
                    .onTapGesture {
                        selection = tile.item
                    }
                    .onTapGesture(count: 2) {
                        onOpen(tile.item)
                    }
                    .pointerCursor()
                    .contextMenu {
                        Button("Zoom In") {
                            onOpen(tile.item)
                        }
                        .disabled(!tile.item.isDirectory || tile.item.children.isEmpty)

                        Button("Reveal in Finder") {
                            onReveal(tile.item)
                        }

                        Button("Move to Trash", role: .destructive) {
                            onTrash(tile.item)
                        }
                    }
                }
            }
        }
    }

    private func color(for item: DiskItem, depth: Int) -> Color {
        let seed = abs(item.url.path.hashValue)
        let hue = Double(seed % 360) / 360.0
        let saturation = max(0.46, 0.78 - Double(depth) * 0.12)
        let brightness = max(0.46, 0.86 - Double(depth) * 0.1)
        return Color(hue: hue, saturation: saturation, brightness: brightness)
    }
}

private struct TileView: View {
    let tile: TreemapTile
    let isSelected: Bool
    let color: Color

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(color.gradient)
                .overlay {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(isSelected ? Color.white : Color.black.opacity(0.18), lineWidth: isSelected ? 3 : 1)
                }

            if tile.rect.width > 78, tile.rect.height > 38 {
                VStack(alignment: .leading, spacing: 3) {
                    Text(tile.item.name)
                        .font(.system(size: labelSize, weight: .semibold))
                        .lineLimit(tile.rect.height > 72 ? 2 : 1)
                    Text(tile.item.formattedSize)
                        .font(.system(size: max(10, labelSize - 2), weight: .medium))
                        .opacity(0.86)
                }
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.35), radius: 1, x: 0, y: 1)
                .padding(8)
            }
        }
        .contentShape(Rectangle())
        .help("\(tile.item.name) - \(tile.item.formattedSize)")
    }

    private var labelSize: CGFloat {
        min(14, max(11, min(tile.rect.width, tile.rect.height) / 9))
    }
}
