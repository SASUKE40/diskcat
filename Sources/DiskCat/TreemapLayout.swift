import CoreGraphics
import Foundation

struct TreemapTile: Identifiable {
    let id = UUID()
    let item: DiskItem
    let rect: CGRect
    let depth: Int
}

enum TreemapLayout {
    static func tiles(for item: DiskItem, in bounds: CGRect, maxDepth: Int = 2) -> [TreemapTile] {
        guard item.size > 0, !item.children.isEmpty, bounds.width > 8, bounds.height > 8 else {
            return []
        }

        var result: [TreemapTile] = []
        layout(
            items: visibleChildren(of: item),
            in: bounds,
            depth: 0,
            maxDepth: maxDepth,
            result: &result
        )
        return result
    }

    private static func layout(
        items: [DiskItem],
        in rect: CGRect,
        depth: Int,
        maxDepth: Int,
        result: inout [TreemapTile]
    ) {
        guard !items.isEmpty, rect.width > 4, rect.height > 4 else { return }

        let total = items.reduce(Double(0)) { $0 + Double(max($1.size, 0)) }
        guard total > 0 else { return }

        let isHorizontal = rect.width >= rect.height
        var cursor = isHorizontal ? rect.minX : rect.minY
        var remaining = isHorizontal ? rect.width : rect.height

        for (index, item) in items.enumerated() {
            let share = Double(max(item.size, 0)) / total
            let length = index == items.count - 1 ? remaining : max(1, (isHorizontal ? rect.width : rect.height) * share)

            let tileRect: CGRect
            if isHorizontal {
                tileRect = CGRect(x: cursor, y: rect.minY, width: length, height: rect.height)
                cursor += length
            } else {
                tileRect = CGRect(x: rect.minX, y: cursor, width: rect.width, height: length)
                cursor += length
            }
            remaining -= length

            let inset = min(3, max(1, min(tileRect.width, tileRect.height) * 0.015))
            let drawnRect = tileRect.insetBy(dx: inset, dy: inset)
            guard drawnRect.width > 2, drawnRect.height > 2 else { continue }

            result.append(TreemapTile(item: item, rect: drawnRect, depth: depth))

            if depth < maxDepth, item.isDirectory, !item.children.isEmpty, drawnRect.width > 90, drawnRect.height > 64 {
                layout(
                    items: visibleChildren(of: item),
                    in: drawnRect.insetBy(dx: 8, dy: 24),
                    depth: depth + 1,
                    maxDepth: maxDepth,
                    result: &result
                )
            }
        }
    }

    private static func visibleChildren(of item: DiskItem) -> [DiskItem] {
        Array(item.children.prefix(80)).filter { $0.size > 0 }
    }
}
