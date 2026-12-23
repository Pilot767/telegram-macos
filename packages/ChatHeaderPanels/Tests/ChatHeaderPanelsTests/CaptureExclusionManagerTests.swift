import AppKit
import XCTest
@testable import ChatHeaderPanels

final class CaptureExclusionManagerTests: XCTestCase {
    private var applied: [(window: NSWindow, region: CGRect?)] = []
    private lazy var manager = CaptureExclusionManager { [weak self] in self?.applied.append(($0, $1)) }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 300, height: 200), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        return window
    }

    private func makeView(_ frame: CGRect, in window: NSWindow) -> NSView {
        let view = NSView(frame: frame)
        window.contentView?.addSubview(view)
        return view
    }

    private func drain() -> [(window: NSWindow, region: CGRect?)] {
        let done = expectation(description: "main queue")
        DispatchQueue.main.async { done.fulfill() }
        wait(for: [done], timeout: 10)
        defer { applied = [] }
        return applied
    }

    func testRegionFollowsTheViewAndClearsWithTheFinalToken() {
        let window = makeWindow()
        let first = makeView(CGRect(x: 10, y: 20, width: 50, height: 30), in: window)
        let second = makeView(CGRect(x: 100, y: 20, width: 50, height: 30), in: window)
        let firstToken = manager.addExclusion(for: window, view: first)
        let secondToken = manager.addExclusion(for: window, view: second)
        XCTAssertEqual(drain().last?.region, CGRect(x: 10, y: 150, width: 140, height: 30))

        second.frame.size.height = 60
        XCTAssertEqual(drain().last?.region, CGRect(x: 10, y: 120, width: 140, height: 60))

        manager.removeExclusion(firstToken, for: window)
        XCTAssertEqual(drain().last?.region, CGRect(x: 100, y: 120, width: 50, height: 60))
        manager.removeExclusion(secondToken, for: window)
        let cleared = drain()
        XCTAssertEqual(cleared.count, 1)
        XCTAssertNil(cleared.last?.region)
    }

    func testAnEmptyRegionKeepsTheLastExclusion() {
        let window = makeWindow()
        let view = makeView(CGRect(x: 10, y: 20, width: 50, height: 30), in: window)
        _ = manager.addExclusion(for: window, view: view)
        _ = drain()
        view.removeFromSuperview()
        manager.forceReapply(for: window)
        XCTAssertTrue((drain() + drain()).isEmpty)
    }

    func testCleanupReleasesObserversInEveryWindow() {
        let windows = [makeWindow(), makeWindow()]
        let views = windows.map { makeView(CGRect(x: 10, y: 20, width: 50, height: 30), in: $0) }
        for (window, view) in zip(windows, views) { _ = manager.addExclusion(for: window, view: view) }
        _ = drain()

        views[0].frame.size.width = 80
        let resized = drain()
        XCTAssertFalse(resized.isEmpty)
        XCTAssertTrue(resized.allSatisfy { $0.window === windows[0] })

        manager.cleanup()
        let cleared = drain()
        XCTAssertEqual(cleared.count, 2)
        XCTAssertTrue(cleared.allSatisfy { $0.region == nil })
        for view in views { view.frame.size.width = 120 }
        XCTAssertTrue(drain().isEmpty)
    }
}
