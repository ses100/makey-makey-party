// Cuts people out of photos (on this Mac, with Apple's Vision framework) and makes a cartoon-style copy.
// Usage: swift cutout.swift <input-folder> <output-folder>
// For every photo it writes <name>_cut.png (transparent background) and <name>_cartoon.png.
// If a photo has several people it also writes <name>_person1_cut.png, <name>_person2_cut.png … so you can pick one.
import Foundation
import Vision
import CoreImage
import CoreImage.CIFilterBuiltins
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard args.count >= 3 else { print("usage: swift cutout.swift <input-folder> <output-folder>"); exit(1) }
let inDir = URL(fileURLWithPath: args[1]), outDir = URL(fileURLWithPath: args[2])
try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
let ctx = CIContext()
let exts = ["jpg", "jpeg", "png", "heic", "heif", "tif", "tiff"]

func loadOriented(_ url: URL) -> CIImage? {
    guard let img = CIImage(contentsOf: url, options: [.applyOrientationProperty: true]) else { return nil }
    // downscale very large photos to keep things fast
    let maxSide: CGFloat = 2000, s = min(1, maxSide / max(img.extent.width, img.extent.height))
    return s < 1 ? img.transformed(by: CGAffineTransform(scaleX: s, y: s)) : img
}

func savePNG(_ img: CIImage, _ url: URL) {
    guard let cg = ctx.createCGImage(img, from: img.extent) else { return }
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else { return }
    CGImageDestinationAddImage(dest, cg, nil); CGImageDestinationFinalize(dest)
}

// bounding box of non-transparent pixels in a mask (in image coordinates), with a margin
func maskBounds(_ mask: CIImage) -> CGRect {
    guard let cg = ctx.createCGImage(mask, from: mask.extent) else { return mask.extent }
    let w = cg.width, h = cg.height
    var px = [UInt8](repeating: 0, count: w * h)
    let gray = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0)!
    gray.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
    var minX = w, minY = h, maxX = -1, maxY = -1
    for y in 0..<h { for x in 0..<w where px[y * w + x] > 40 { minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y) } }
    if maxX < 0 { return mask.extent }
    // px rows run top-down; CI coordinates run bottom-up
    let r = CGRect(x: minX, y: h - 1 - maxY, width: maxX - minX + 1, height: maxY - minY + 1)
    let m = max(r.width, r.height) * 0.04
    return r.insetBy(dx: -m, dy: -m).offsetBy(dx: mask.extent.minX, dy: mask.extent.minY).intersection(mask.extent)
}

func cutout(_ img: CIImage, mask: CIImage) -> CIImage {
    let f = CIFilter.blendWithMask()
    f.inputImage = img; f.backgroundImage = CIImage.empty(); f.maskImage = mask
    return f.outputImage!.cropped(to: maskBounds(mask))
}

func cartoon(_ cutIn: CIImage, mask maskIn: CIImage) -> CIImage {
    // work at ~700px so faces turn into smooth flat colours instead of noisy bands
    let k = min(1, 700 / max(cutIn.extent.width, cutIn.extent.height))
    let move = CGAffineTransform(translationX: -cutIn.extent.minX, y: -cutIn.extent.minY), scale = CGAffineTransform(scaleX: k, y: k)
    let base = cutIn.transformed(by: move).transformed(by: scale)
    let mask = maskIn.transformed(by: move).transformed(by: scale).cropped(to: base.extent)
    // smooth skin/clothes into flat areas
    var smooth = base
    for _ in 0..<5 { let m = CIFilter.median(); m.inputImage = smooth; smooth = m.outputImage!.cropped(to: base.extent) }
    let nr = CIFilter.noiseReduction(); nr.inputImage = smooth; nr.noiseLevel = 0.06; nr.sharpness = 0.2
    let poster = CIFilter.colorPosterize(); poster.inputImage = nr.outputImage!; poster.levels = 10
    let pop = CIFilter.colorControls(); pop.inputImage = poster.outputImage!; pop.saturation = 1.45; pop.contrast = 1.05; pop.brightness = 0.06
    // black ink outlines
    let lines = CIFilter.lineOverlay(); lines.inputImage = smooth
    lines.nrNoiseLevel = 0.08; lines.nrSharpness = 0.4; lines.edgeIntensity = 0.7; lines.threshold = 0.35; lines.contrast = 25
    let over = CIFilter.sourceOverCompositing(); over.inputImage = lines.outputImage!; over.backgroundImage = pop.outputImage!
    // keep the transparent background
    let keep = CIFilter.blendWithMask(); keep.inputImage = over.outputImage!; keep.backgroundImage = CIImage.empty(); keep.maskImage = mask
    let art = keep.outputImage!
    // white sticker outline around the silhouette
    let pad = max(base.extent.width, base.extent.height) * 0.025
    let grow = CIFilter.morphologyMaximum(); grow.inputImage = mask.clampedToExtent(); grow.radius = Float(pad)
    let white = CIImage(color: .white).cropped(to: base.extent.insetBy(dx: -pad, dy: -pad))
    let border = CIFilter.blendWithMask(); border.inputImage = white; border.backgroundImage = CIImage.empty(); border.maskImage = grow.outputImage!
    let sticker = CIFilter.sourceOverCompositing(); sticker.inputImage = art; sticker.backgroundImage = border.outputImage!
    return sticker.outputImage!.cropped(to: base.extent.insetBy(dx: -pad, dy: -pad))
}

let files = (try? FileManager.default.contentsOfDirectory(at: inDir, includingPropertiesForKeys: nil)) ?? []
var done = 0
for url in files.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) where exts.contains(url.pathExtension.lowercased()) {
    let name = url.deletingPathExtension().lastPathComponent
    guard let img = loadOriented(url), let cg = ctx.createCGImage(img, from: img.extent) else { print("✗ \(url.lastPathComponent): can't read"); continue }
    let req = VNGenerateForegroundInstanceMaskRequest()
    let handler = VNImageRequestHandler(cgImage: cg, options: [:])
    do { try handler.perform([req]) } catch { print("✗ \(url.lastPathComponent): \(error.localizedDescription)"); continue }
    guard let obs = req.results?.first, !obs.allInstances.isEmpty else { print("✗ \(url.lastPathComponent): no person/subject found"); continue }
    func maskFor(_ inst: IndexSet) -> CIImage? {
        guard let buf = try? obs.generateScaledMaskForImage(forInstances: inst, from: handler) else { return nil }
        return CIImage(cvPixelBuffer: buf).transformed(by: CGAffineTransform(translationX: img.extent.minX, y: img.extent.minY))
    }
    guard let all = maskFor(obs.allInstances) else { print("✗ \(url.lastPathComponent): mask failed"); continue }
    let base = CIImage(cgImage: cg)
    let cut = cutout(base, mask: all)
    savePNG(cut, outDir.appendingPathComponent("\(name)_cut.png"))
    savePNG(cartoon(cut, mask: all.cropped(to: cut.extent)), outDir.appendingPathComponent("\(name)_cartoon.png"))
    if obs.allInstances.count > 1 {
        for (i, inst) in obs.allInstances.enumerated() {
            if let m = maskFor(IndexSet(integer: inst)) {
                let c = cutout(base, mask: m)
                savePNG(c, outDir.appendingPathComponent("\(name)_person\(i + 1)_cut.png"))
                savePNG(cartoon(c, mask: m.cropped(to: c.extent)), outDir.appendingPathComponent("\(name)_person\(i + 1)_cartoon.png"))
            }
        }
    }
    print("✓ \(url.lastPathComponent): \(obs.allInstances.count) subject(s)")
    done += 1
}
print("Done: \(done) photo(s) → \(outDir.path)")
