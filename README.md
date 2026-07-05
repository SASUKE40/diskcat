# DiskCat

DiskCat turns your Mac's storage into an interactive map you can explore.

Point it at your whole drive or a single folder and it renders disk usage as a colorful treemap. Bigger blocks use more space, so large downloads, bloated caches, forgotten VMs, and heavy media folders are easy to spot.

![DiskCat app screenshot](docs/images/diskcat-screenshot.png)

## Features

- Visual treemap of files and folders sized by actual disk usage
- Click a block to inspect it
- Double-click folders to zoom in and drill through nested folders
- Breadcrumb navigation for moving back up the folder tree
- Largest-items sidebar for quick scanning
- Reveal selected items in Finder
- Move selected items to the Trash from the map
- Native SwiftUI macOS app

## Requirements

- macOS 13 or newer
- Swift 5.9 or newer

## Run

From the project folder:

```sh
swift run DiskCat
```

## Build

```sh
swift build
```

## Full Disk Access

macOS protects some system and user folders. If DiskCat skips protected items during a whole-drive scan, give your terminal app Full Disk Access:

1. Open System Settings.
2. Go to Privacy & Security.
3. Open Full Disk Access.
4. Enable access for the terminal app you use to run DiskCat.

## Safety

Deleting from DiskCat moves items to the Trash after confirmation. It does not permanently erase files directly.
