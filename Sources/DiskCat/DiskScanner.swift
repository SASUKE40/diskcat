import Foundation

actor DiskScanner {
    struct ScanSummary: Sendable {
        let skippedItems: Int
    }

    private(set) var skippedItems = 0

    func scan(url: URL) async throws -> (DiskItem, ScanSummary) {
        skippedItems = 0
        let item = try scanItem(at: url)
        return (item, ScanSummary(skippedItems: skippedItems))
    }

    private func scanItem(at url: URL) throws -> DiskItem {
        try Task.checkCancellation()

        let values = try url.resourceValues(forKeys: [
            .isDirectoryKey,
            .isRegularFileKey,
            .fileSizeKey,
            .fileAllocatedSizeKey,
            .totalFileAllocatedSizeKey,
            .isPackageKey,
            .isSymbolicLinkKey,
            .localizedNameKey
        ])

        let isDirectory = values.isDirectory == true
        let isPackage = values.isPackage == true
        let isSymlink = values.isSymbolicLink == true
        let displayName = values.localizedName ?? url.lastPathComponent.nonEmpty ?? url.path

        if isDirectory, !isPackage, !isSymlink {
            do {
                let children = try FileManager.default.contentsOfDirectory(
                    at: url,
                    includingPropertiesForKeys: [
                        .isDirectoryKey,
                        .isRegularFileKey,
                        .fileSizeKey,
                        .fileAllocatedSizeKey,
                        .totalFileAllocatedSizeKey,
                        .isPackageKey,
                        .isSymbolicLinkKey,
                        .localizedNameKey
                    ],
                    options: []
                )

                var scannedChildren: [DiskItem] = []
                scannedChildren.reserveCapacity(children.count)

                for childURL in children {
                    do {
                        scannedChildren.append(try scanItem(at: childURL))
                    } catch is CancellationError {
                        throw CancellationError()
                    } catch {
                        skippedItems += 1
                    }
                }

                let sortedChildren = scannedChildren.sorted { lhs, rhs in
                    if lhs.size == rhs.size {
                        return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
                    }
                    return lhs.size > rhs.size
                }

                let totalSize = sortedChildren.reduce(Int64(0)) { $0 + $1.size }
                return DiskItem(
                    url: url,
                    name: displayName,
                    size: totalSize,
                    isDirectory: true,
                    children: sortedChildren
                )
            } catch {
                skippedItems += 1
                return DiskItem(
                    url: url,
                    name: displayName,
                    size: allocatedSize(from: values),
                    isDirectory: true,
                    children: []
                )
            }
        }

        return DiskItem(
            url: url,
            name: displayName,
            size: allocatedSize(from: values),
            isDirectory: isDirectory,
            children: []
        )
    }

    private func allocatedSize(from values: URLResourceValues) -> Int64 {
        let allocated = values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? values.fileSize ?? 0
        return Int64(max(allocated, 0))
    }
}

private extension String {
    var nonEmpty: String? {
        isEmpty ? nil : self
    }
}
