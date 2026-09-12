import AppKit
import CoreGraphics

guard CommandLine.arguments.count == 2 else {
    fatalError("Usage: test-page output.pdf")
}
let url = URL(fileURLWithPath: CommandLine.arguments[1])
var page = CGRect(x: 0, y: 0, width: 595.276, height: 841.89)
guard let context = CGContext(url as CFURL, mediaBox: &page, nil) else {
    fatalError("Cannot create PDF")
}
context.beginPDFPage(nil)
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
func text(_ value: String, _ x: CGFloat, _ y: CGFloat, size: CGFloat = 12, bold: Bool = false) {
    let font = bold ? NSFont.boldSystemFont(ofSize: size) : NSFont.systemFont(ofSize: size)
    (value as NSString).draw(at: NSPoint(x: x, y: y), withAttributes: [
        .font: font, .foregroundColor: NSColor.black
    ])
}
text("Brother HL-1210W", 42, 760, size: 26, bold: true)
text("Native macOS driver test", 42, 731, size: 17)
text("Apple silicon · brlaser 6.2.8 · USB · A4 · 600 dpi", 42, 700)
text("Text, grayscale and line quality", 42, 655, size: 15, bold: true)
text("The quick brown fox jumps over the lazy dog. 0123456789", 42, 623)
text("Small type: abcdefghijklmnopqrstuvwxyz 0123456789", 42, 602, size: 8)
text("Symbols: € £ ¥ — é à ñ ö / ( ) [ ] + = %", 42, 575)
for i in 0..<10 {
    let gray = CGFloat(i) / 9
    context.setFillColor(gray: gray, alpha: 1)
    context.fill(CGRect(x: 42 + CGFloat(i) * 51, y: 477, width: 51, height: 65))
}
context.setStrokeColor(gray: 0, alpha: 1)
context.setLineWidth(0.5)
context.stroke(CGRect(x: 42, y: 477, width: 510, height: 65))
text("Black → white: all ten steps should be distinguishable.", 42, 452, size: 10)
for (i, width) in [0.25, 0.5, 1.0, 2.0].enumerated() {
    let y = CGFloat(410 - i * 24)
    text("\(width) pt", 42, y - 4, size: 10)
    context.setLineWidth(width)
    context.move(to: CGPoint(x: 108, y: y))
    context.addLine(to: CGPoint(x: 552, y: y))
    context.strokePath()
}
text("Alignment", 42, 270, size: 15, bold: true)
text("The box below should be square, with clean edges.", 42, 247, size: 10)
context.setLineWidth(0.5)
context.stroke(CGRect(x: 42, y: 123, width: 100, height: 100))
context.move(to: CGPoint(x: 42, y: 123))
context.addLine(to: CGPoint(x: 142, y: 223))
context.move(to: CGPoint(x: 42, y: 223))
context.addLine(to: CGPoint(x: 142, y: 123))
context.strokePath()
text("Printed through the standard macOS print queue.", 42, 68, size: 10)
NSGraphicsContext.restoreGraphicsState()
context.endPDFPage()
context.closePDF()
print(url.path)
