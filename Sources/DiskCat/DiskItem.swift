import Foundation

struct DiskItem: Identifiable, Hashable {
    let id = UUID()
    let url: URL
    let name: String
    let size: Int64
    let isDirectory: Bool
    let children: [DiskItem]

    var childCount: Int {
        children.count
    }

    var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }
}

extension DiskItem {
    static let empty = DiskItem(
        url: URL(fileURLWithPath: "/"),
        name: "No folder selected",
        size: 0,
        isDirectory: true,
        children: []
    )
}
