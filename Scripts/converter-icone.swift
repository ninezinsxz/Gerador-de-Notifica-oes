import AppKit
import Foundation

guard CommandLine.arguments.count == 3 else {
    fputs("uso: converter-icone.swift entrada saida\n", stderr)
    exit(2)
}

let inputURL = URL(fileURLWithPath: CommandLine.arguments[1])
let outputURL = URL(fileURLWithPath: CommandLine.arguments[2])

guard let image = NSImage(contentsOf: inputURL) else {
    fputs("Não foi possível ler \(inputURL.path)\n", stderr)
    exit(1)
}

let sourceSize = image.size
guard sourceSize.width > 0, sourceSize.height > 0 else {
    fputs("Imagem inválida: \(inputURL.path)\n", stderr)
    exit(1)
}

let side = min(sourceSize.width, sourceSize.height)
let crop = NSRect(
    x: (sourceSize.width - side) / 2,
    y: (sourceSize.height - side) / 2,
    width: side,
    height: side
)

guard let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: 1024,
    pixelsHigh: 1024,
    bitsPerSample: 8,
    samplesPerPixel: 3,
    hasAlpha: false,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
) else {
    fputs("Não foi possível criar o bitmap do ícone\n", stderr)
    exit(1)
}

bitmap.size = NSSize(width: 1024, height: 1024)
NSGraphicsContext.saveGraphicsState()
guard let context = NSGraphicsContext(bitmapImageRep: bitmap) else {
    fputs("Não foi possível criar o contexto gráfico\n", stderr)
    exit(1)
}
NSGraphicsContext.current = context
NSColor.white.setFill()
NSBezierPath(rect: NSRect(x: 0, y: 0, width: 1024, height: 1024)).fill()
image.draw(
    in: NSRect(x: 0, y: 0, width: 1024, height: 1024),
    from: crop,
    operation: .copy,
    fraction: 1
)
NSGraphicsContext.restoreGraphicsState()

guard let png = bitmap.representation(using: .png, properties: [:]) else {
    fputs("Não foi possível gerar o PNG\n", stderr)
    exit(1)
}

do {
    try png.write(to: outputURL, options: .atomic)
} catch {
    fputs("Não foi possível gravar \(outputURL.path): \(error)\n", stderr)
    exit(1)
}
