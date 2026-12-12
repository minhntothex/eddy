// Generate the standard macOS icon set from the same artwork used in the README.
import AppKit

func render(_ image: NSImage, points: Int, to output: URL, name: String) throws {
    for scale in [1, 2] {
        let pixels = points * scale
        let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        )!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        NSGraphicsContext.current?.imageInterpolation = .high
        image.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
        NSGraphicsContext.restoreGraphicsState()

        let suffix = scale == 2 ? "@2x" : ""
        let file = output.appendingPathComponent("\(name)\(suffix).png")
        try bitmap.representation(using: .png, properties: [:])!.write(to: file)
    }
}

let iconset = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let resources = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
guard let icon = NSImage(contentsOfFile: "Support/Eddy.png"),
      let menuIcon = NSImage(contentsOfFile: "Support/EddyTemplate.svg") else {
    fatalError("Cannot load the Eddy artwork from Support")
}
for points in [16, 32, 128, 256, 512] {
    try render(icon, points: points, to: iconset, name: "icon_\(points)x\(points)")
}
try render(menuIcon, points: 18, to: resources, name: "EddyTemplate")
