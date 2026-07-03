import AppKit

struct Icon {
    let name: String
    let symbol: String
}

let outputDirectory = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "Resources/Icons")
try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)

let icons = [
    Icon(name: "power", symbol: "power"),
    Icon(name: "mirror", symbol: "arrow.left.and.right.righttriangle.left.righttriangle.right"),
    Icon(name: "camera", symbol: "camera.fill"),
    Icon(name: "folder", symbol: "folder.fill")
]

let canvas = NSSize(width: 72, height: 72)
let symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 30, weight: .semibold)
let blackConfiguration = symbolConfiguration.applying(NSImage.SymbolConfiguration(hierarchicalColor: .black))
let whiteConfiguration = symbolConfiguration.applying(NSImage.SymbolConfiguration(hierarchicalColor: .white))

for icon in icons {
    guard
        let base = NSImage(systemSymbolName: icon.symbol, accessibilityDescription: icon.name),
        let black = base.withSymbolConfiguration(blackConfiguration),
        let white = base.withSymbolConfiguration(whiteConfiguration)
    else {
        fatalError("Could not load SF Symbol: \(icon.symbol)")
    }

    let image = NSImage(size: canvas)
    image.lockFocus()
    NSColor.clear.setFill()
    NSRect(origin: .zero, size: canvas).fill()

    let rect = NSRect(
        x: (canvas.width - white.size.width) / 2,
        y: (canvas.height - white.size.height) / 2,
        width: white.size.width,
        height: white.size.height
    )

    for dx in [-1.0, 0, 1.0] {
        for dy in [-1.0, 0, 1.0] where dx != 0 || dy != 0 {
            black.draw(in: rect.offsetBy(dx: dx, dy: dy))
        }
    }
    white.draw(in: rect)
    image.unlockFocus()

    guard
        let tiff = image.tiffRepresentation,
        let bitmap = NSBitmapImageRep(data: tiff),
        let png = bitmap.representation(using: .png, properties: [:])
    else {
        fatalError("Could not encode \(icon.name)")
    }

    try png.write(to: outputDirectory.appendingPathComponent("\(icon.name).png"))
}
