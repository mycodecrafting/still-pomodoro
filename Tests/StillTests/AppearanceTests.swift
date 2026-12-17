import SwiftUI
import XCTest

@testable import Still

final class AppearanceTests: XCTestCase {
    @MainActor func testWidgetRenders() throws {
        let model = AppModel()
        let originalEdge = model.edge
        defer { model.edge = originalEdge }
        // Render idle and mid-session (tide, breathing ring, receded pause control) states.
        var running = model.timer
        running.toggle(now: Date(timeIntervalSince1970: 0))
        running.tick(now: Date(timeIntervalSince1970: 9 * 60))
        for edge in ["Top", "Bottom", "Left", "Right"] {
            model.edge = edge
            if let directory = ProcessInfo.processInfo.environment["STILL_SNAPSHOTS"] {
                let size = Attachment.frame(
                    edge: edge, screen: NSRect(x: 0, y: 0, width: 1440, height: 900), offset: 0.75
                ).size
                let idle = model.timer
                model.timer = running
                let renderer = ImageRenderer(
                    content: WidgetView(model: model).frame(width: size.width, height: size.height))
                renderer.scale = 3
                let image = try XCTUnwrap(renderer.nsImage)
                let bitmap = try XCTUnwrap(NSBitmapImageRep(data: XCTUnwrap(image.tiffRepresentation)))
                try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
                    .write(to: URL(fileURLWithPath: directory).appendingPathComponent("\(edge)-running.png"))
                model.folded = true
                let tab = ImageRenderer(content: WidgetView(model: model).frame(width: size.width, height: size.height))
                tab.scale = 3
                let tabBitmap = try XCTUnwrap(
                    NSBitmapImageRep(data: XCTUnwrap(XCTUnwrap(tab.nsImage).tiffRepresentation)))
                try XCTUnwrap(tabBitmap.representation(using: .png, properties: [:]))
                    .write(to: URL(fileURLWithPath: directory).appendingPathComponent("\(edge)-folded.png"))
                model.folded = false
                model.timer = idle
            }
            let size = Attachment.frame(edge: edge, screen: NSRect(x: 0, y: 0, width: 1440, height: 900), offset: 0.75)
                .size
            let renderer = ImageRenderer(
                content: WidgetView(model: model).frame(width: size.width, height: size.height))
            renderer.scale = 3
            let image = try XCTUnwrap(renderer.nsImage)
            XCTAssertEqual(image.size, size)
            if let directory = ProcessInfo.processInfo.environment["STILL_SNAPSHOTS"] {
                let bitmap = try XCTUnwrap(NSBitmapImageRep(data: XCTUnwrap(image.tiffRepresentation)))
                let png = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
                try png.write(to: URL(fileURLWithPath: directory).appendingPathComponent("\(edge).png"))
            }
        }
    }

    func testPhysicalScreenAttachment() {
        // A secondary display can have a negative origin; each attachment must touch its physical edge.
        let screen = NSRect(x: -1920, y: -180, width: 1920, height: 1080)
        for offset in [-1.0, 0.1, 0.5, 0.9, 2.0] {
            for edge in ["Left", "Right", "Top", "Bottom"] {
                let frame = Attachment.frame(edge: edge, screen: screen, offset: offset)
                XCTAssertTrue(screen.contains(frame))
                switch edge {
                case "Left": XCTAssertEqual(frame.minX, screen.minX)
                case "Right": XCTAssertEqual(frame.maxX, screen.maxX)
                case "Top": XCTAssertEqual(frame.maxY, screen.maxY)
                default: XCTAssertEqual(frame.minY, screen.minY)
                }
                XCTAssertEqual(frame.height > frame.width, Attachment.isVertical(edge))
            }
        }
        let notchedScreen = NSRect(x: 0, y: 0, width: 1512, height: 982)
        let safe = NSRect(x: 850, y: 950, width: 662, height: 32)
        let top = Attachment.frame(edge: "Top", screen: notchedScreen, offset: 0.5, topRight: safe)
        XCTAssertGreaterThanOrEqual(top.minX, safe.minX)
        XCTAssertEqual(top.maxY, notchedScreen.maxY)
    }
}
