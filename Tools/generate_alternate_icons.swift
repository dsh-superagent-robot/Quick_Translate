import AppKit
import CoreImage
import ImageIO
import UniformTypeIdentifiers

struct Variant {
    let name: String
    let color: NSColor?
    let mode: String
}

let variants: [Variant] = [
    .init(name: "Amber", color: NSColor(srgbRed: 1.00, green: 0.75, blue: 0.00, alpha: 1), mode: "mono"),
    .init(name: "CoralPink", color: NSColor(srgbRed: 0.97, green: 0.51, blue: 0.47, alpha: 1), mode: "mono"),
    .init(name: "Cyan", color: NSColor(srgbRed: 0.00, green: 0.90, blue: 1.00, alpha: 1), mode: "mono"),
    .init(name: "DarkGray", color: NSColor(srgbRed: 0.29, green: 0.29, blue: 0.32, alpha: 1), mode: "mono"),
    .init(name: "Emerald", color: NSColor(srgbRed: 0.31, green: 0.78, blue: 0.47, alpha: 1), mode: "mono"),
    .init(name: "Gold", color: NSColor(srgbRed: 0.83, green: 0.69, blue: 0.22, alpha: 1), mode: "mono"),
    .init(name: "Indigo", color: NSColor(srgbRed: 0.29, green: 0.00, blue: 0.51, alpha: 1), mode: "mono"),
    .init(name: "Lavender", color: NSColor(srgbRed: 0.71, green: 0.49, blue: 0.86, alpha: 1), mode: "mono"),
    .init(name: "LightGreen", color: NSColor(srgbRed: 0.56, green: 0.93, blue: 0.56, alpha: 1), mode: "mono"),
    .init(name: "Lime", color: NSColor(srgbRed: 0.75, green: 1.00, blue: 0.00, alpha: 1), mode: "mono"),
    .init(name: "Midnight", color: NSColor(srgbRed: 0.10, green: 0.10, blue: 0.44, alpha: 1), mode: "mono"),
    .init(name: "Pink", color: NSColor(srgbRed: 1.00, green: 0.41, blue: 0.71, alpha: 1), mode: "mono"),
    .init(name: "Pride", color: nil, mode: "pride"),
    .init(name: "Purple", color: NSColor(srgbRed: 0.50, green: 0.00, blue: 0.50, alpha: 1), mode: "mono"),
    .init(name: "Ruby", color: NSColor(srgbRed: 0.88, green: 0.07, blue: 0.37, alpha: 1), mode: "mono"),
    .init(name: "Sunset", color: NSColor(srgbRed: 0.98, green: 0.40, blue: 0.18, alpha: 1), mode: "sunset"),
    .init(name: "Tangerine", color: NSColor(srgbRed: 0.95, green: 0.52, blue: 0.00, alpha: 1), mode: "mono"),
    .init(name: "Trans", color: NSColor(srgbRed: 0.36, green: 0.81, blue: 0.98, alpha: 1), mode: "trans"),
    .init(name: "Turquoise", color: NSColor(srgbRed: 0.25, green: 0.88, blue: 0.82, alpha: 1), mode: "mono")
]

let inputURL = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    .appendingPathComponent("AppIcon.jpg")
let outputDir = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    .appendingPathComponent("Sources/Resources/AlternateIcons", isDirectory: true)
try? FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

guard let source = CIImage(contentsOf: inputURL) else {
    fatalError("cannot read AppIcon.jpg")
}
let context = CIContext()

func gradientImage() -> CIImage {
    let gradient = CIFilter(name: "CILinearGradient")!
    gradient.setValue(CIVector(x: 0, y: 0), forKey: "inputPoint0")
    gradient.setValue(CIVector(x: source.extent.width, y: source.extent.height), forKey: "inputPoint1")
    gradient.setValue(CIColor(red: 0.95, green: 0.20, blue: 0.25), forKey: "inputColor0")
    gradient.setValue(CIColor(red: 0.20, green: 0.35, blue: 0.95), forKey: "inputColor1")
    return gradient.outputImage!.cropped(to: source.extent)
}

func render(_ image: CIImage, to url: URL) throws {
    guard let cg = context.createCGImage(image, from: source.extent) else {
        throw NSError(domain: "icon", code: 1)
    }
    guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw NSError(domain: "icon", code: 2)
    }
    CGImageDestinationAddImage(destination, cg, nil)
    guard CGImageDestinationFinalize(destination) else {
        throw NSError(domain: "icon", code: 3)
    }
}

for variant in variants {
    let baseName = "QTIcon\(variant.name)"
    var image = source
    switch variant.mode {
    case "pride":
        image = source.applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 2.2])
        let hue = source.applyingFilter("CIHueAdjust", parameters: [kCIInputAngleKey: 1.2])
        let blend = hue.applyingFilter("CISoftLightBlendMode", parameters: [kCIInputBackgroundImageKey: image])
        image = blend
    case "sunset":
        if let color = variant.color {
            image = source.applyingFilter("CIColorMonochrome", parameters: [
                kCIInputColorKey: CIColor(color: color)!,
                kCIInputIntensityKey: 0.75
            ])
        }
        let gradient = CIFilter(name: "CILinearGradient")!
        gradient.setValue(CIVector(x: 0, y: 0), forKey: "inputPoint0")
        gradient.setValue(CIVector(x: source.extent.width, y: 0), forKey: "inputPoint1")
        gradient.setValue(CIColor(red: 1.0, green: 0.75, blue: 0.2), forKey: "inputColor0")
        gradient.setValue(CIColor(red: 0.7, green: 0.1, blue: 0.45), forKey: "inputColor1")
        image = image.applyingFilter("CISoftLightBlendMode", parameters: [
            kCIInputBackgroundImageKey: gradient.outputImage!.cropped(to: source.extent)
        ])
    case "trans":
        if let color = variant.color {
            image = source.applyingFilter("CIColorMonochrome", parameters: [
                kCIInputColorKey: CIColor(color: color)!,
                kCIInputIntensityKey: 0.75
            ])
        }
        let gradient = CIFilter(name: "CILinearGradient")!
        gradient.setValue(CIVector(x: 0, y: 0), forKey: "inputPoint0")
        gradient.setValue(CIVector(x: source.extent.width, y: source.extent.height), forKey: "inputPoint1")
        gradient.setValue(CIColor(red: 0.98, green: 0.55, blue: 0.78), forKey: "inputColor0")
        gradient.setValue(CIColor(red: 0.40, green: 0.85, blue: 1.0), forKey: "inputColor1")
        image = image.applyingFilter("CISoftLightBlendMode", parameters: [
            kCIInputBackgroundImageKey: gradient.outputImage!.cropped(to: source.extent)
        ])
    default:
        if let color = variant.color {
            image = source.applyingFilter("CIColorMonochrome", parameters: [
                kCIInputColorKey: CIColor(color: color)!,
                kCIInputIntensityKey: 0.82
            ])
        }
    }
    let temp = outputDir.appendingPathComponent("\(baseName)-1024.png")
    try render(image, to: temp)
}

print("generated \(variants.count) icon masters")
