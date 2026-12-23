#if canImport(CoreGraphics)
import CoreGraphics
#else
import Foundation
#endif
import XCTest
import CaptureRegions

final class CaptureRegionsTests: XCTestCase {
    private typealias Regions = CaptureExclusionRegions<String, Int, CGRect?>

    private func chat(_ sources: [CGRect?]) -> Regions {
        var regions = Regions()
        for (index, source) in sources.enumerated() { regions.add(source, as: index, in: "chat") }
        return regions
    }

    func testOverlappingAndDisjointBoundsAreCovered() {
        let first = CGRect(x: 10, y: 10, width: 100, height: 50)
        let cases: [(CGRect, CGRect)] = [
            (CGRect(x: 60, y: 30, width: 100, height: 50), CGRect(x: 10, y: 320, width: 150, height: 70)),
            (CGRect(x: 200, y: 300, width: 40, height: 20), CGRect(x: 10, y: 80, width: 230, height: 310)),
        ]
        for (second, expected) in cases {
            XCTAssertEqual(chat([first, second]).region(in: "chat", height: 400) { $0 }, expected)
        }
    }

    func testResizeMovesTheRegionWithTheWindowHeight() {
        let regions = chat([CGRect(x: 0, y: 100, width: 80, height: 60)])
        XCTAssertEqual(regions.region(in: "chat", height: 400) { $0 }, CGRect(x: 0, y: 240, width: 80, height: 60))
        XCTAssertEqual(regions.region(in: "chat", height: 700) { $0 }, CGRect(x: 0, y: 540, width: 80, height: 60))
    }

    func testDisappearingAndEmptySourcesAreIgnored() {
        let visible = CGRect(x: 5, y: 5, width: 10, height: 10)
        XCTAssertEqual(chat([visible, nil, CGRect(x: 90, y: 90, width: 0, height: 20)]).region(in: "chat", height: 100) { $0 }, CGRect(x: 5, y: 85, width: 10, height: 10))
        XCTAssertNil(chat([nil, .zero]).region(in: "chat", height: 100) { $0 })
        XCTAssertNil(chat([]).region(in: "chat", height: 100) { $0 })
    }

    func testOnlyTheFinalRegistrationClearsTheWindow() {
        var regions = chat([CGRect(x: 0, y: 0, width: 10, height: 10), CGRect(x: 20, y: 0, width: 10, height: 10)])
        XCTAssertEqual(regions.remove(0, from: "chat")?.clearsWindow, false)
        XCTAssertNil(regions.remove(0, from: "chat"))
        XCTAssertEqual(regions.region(in: "chat", height: 10) { $0 }, CGRect(x: 20, y: 0, width: 10, height: 10))
        XCTAssertEqual(regions.remove(1, from: "chat")?.clearsWindow, true)
        XCTAssertNil(regions.region(in: "chat", height: 10) { $0 })
        XCTAssertNil(regions.remove(1, from: "chat"))
    }

    func testWindowsAreIsolated() {
        let gallery = CGRect(x: 50, y: 50, width: 10, height: 10)
        var regions = chat([CGRect(x: 0, y: 0, width: 10, height: 10)])
        regions.add(gallery, as: 0, in: "gallery")
        XCTAssertEqual(regions.region(in: "chat", height: 100) { $0 }, CGRect(x: 0, y: 90, width: 10, height: 10))
        XCTAssertEqual(regions.region(in: "gallery", height: 100) { $0 }, CGRect(x: 50, y: 40, width: 10, height: 10))
        XCTAssertEqual(regions.remove(0, from: "chat")?.clearsWindow, true)
        XCTAssertEqual(regions.region(in: "gallery", height: 100) { $0 }, CGRect(x: 50, y: 40, width: 10, height: 10))
        XCTAssertEqual(regions.removeAll(), ["gallery": [gallery]])
        XCTAssertNil(regions.region(in: "gallery", height: 100) { $0 })
    }
}
