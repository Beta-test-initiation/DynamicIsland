import AppKit
import CoreImage

// A small desaturated noise tile, generated once, used as a film-grain overlay.
enum Grain {
    static let image: NSImage? = make()

    private static func make() -> NSImage? {
        let side = 220.0
        let rect = CGRect(x: 0, y: 0, width: side, height: side)
        guard let noise = CIFilter(name: "CIRandomGenerator")?.outputImage else { return nil }
        let mono = noise
            .cropped(to: rect)
            .applyingFilter("CIColorControls", parameters: [
                kCIInputSaturationKey: 0.0,
                kCIInputBrightnessKey: 0.0,
                kCIInputContrastKey: 1.1
            ])
        let ctx = CIContext(options: nil)
        guard let cg = ctx.createCGImage(mono, from: rect) else { return nil }
        return NSImage(cgImage: cg, size: NSSize(width: side, height: side))
    }
}
