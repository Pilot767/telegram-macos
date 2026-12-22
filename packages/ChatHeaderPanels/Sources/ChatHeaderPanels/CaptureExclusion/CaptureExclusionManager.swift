import AppKit
import CaptureRegions
import ObjcUtils

public final class CaptureExclusionManager {

    private let apply: (NSWindow, CGRect?) -> Void

    init(apply: @escaping (NSWindow, CGRect?) -> Void) {
        self.apply = apply
    }

    public convenience init() {
        self.init { window, region in setWindowCaptureExclusion(window, region ?? .zero, region != nil) }
    }

    public struct Token: Hashable {
        public let id: UUID
        public init(id: UUID) {
            self.id = id
        }
    }

    private var regions = CaptureExclusionRegions<NSWindow, Token, WeakViewRef>()

    public func addExclusion(for window: NSWindow, view: NSView) -> Token {
        let token = Token(id: UUID())
        var observers: [NSObjectProtocol] = []
        let reapplyBlock: (Notification) -> Void = { [weak self, weak window] _ in
            guard let window = window else { return }
            self?.reapply(for: window)
        }

        view.postsFrameChangedNotifications = true
        observers.append(NotificationCenter.default.addObserver(
            forName: NSView.frameDidChangeNotification,
            object: view,
            queue: .main,
            using: reapplyBlock
        ))

        if let scrollView = view.enclosingScrollView {
            observers.append(NotificationCenter.default.addObserver(
                forName: NSView.boundsDidChangeNotification,
                object: scrollView.contentView,
                queue: .main,
                using: reapplyBlock
            ))
            observers.append(NotificationCenter.default.addObserver(
                forName: NSView.frameDidChangeNotification,
                object: scrollView.contentView,
                queue: .main,
                using: reapplyBlock
            ))
        }

        if let superview = view.superview {
            superview.postsFrameChangedNotifications = true
            observers.append(NotificationCenter.default.addObserver(
                forName: NSView.frameDidChangeNotification,
                object: superview,
                queue: .main,
                using: reapplyBlock
            ))
        }

        regions.add(WeakViewRef(view: view, observers: observers), as: token, in: window)
        reapply(for: window)
        return token
    }

    public func forceReapply(for window: NSWindow) {
        DispatchQueue.main.async {
            self.reapply(for: window)
        }
    }

    public func removeExclusion(_ token: Token, for window: NSWindow) {
        guard let removed = regions.remove(token, from: window) else { return }
        removed.source.removeObservers()
        if removed.clearsWindow {
            schedule(nil, for: window)
        } else {
            reapply(for: window)
        }
    }

    public func cleanup() {
        for (window, entries) in regions.removeAll() {
            schedule(nil, for: window)
            entries.forEach { $0.removeObservers() }
        }
    }

    private func schedule(_ region: CGRect?, for window: NSWindow) {
        DispatchQueue.main.async { [apply] in apply(window, region) }
    }

    private func reapply(for window: NSWindow) {
        let region = regions.region(in: window, height: window.frame.height) { entry in
            guard let view = entry.view, view.window === window else { return nil }
            return view.superview?.convert(view.frame, to: nil)
        }
        if let region { schedule(region, for: window) }
    }
}

private struct WeakViewRef {
    weak var view: NSView?
    let observers: [NSObjectProtocol]

    func removeObservers() {
        for observer in observers {
            NotificationCenter.default.removeObserver(observer)
        }
    }
}

public protocol CaptureExclusionContextProviding: AnyObject {
    var captureExclusionManager: CaptureExclusionManager { get }
}

public func accountCaptureExclusionManager(for context: AnyObject) -> CaptureExclusionManager? {
    return (context as? CaptureExclusionContextProviding)?.captureExclusionManager
}
