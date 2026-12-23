#if canImport(CoreGraphics)
import CoreGraphics
#else
import Foundation
#endif

public struct CaptureExclusionRegions<Window: Hashable, Registration: Hashable, Source> {
    private var windows: [Window: [Registration: Source]] = [:]

    public init() {}

    public mutating func add(_ source: Source, as registration: Registration, in window: Window) {
        windows[window, default: [:]][registration] = source
    }

    public mutating func remove(_ registration: Registration, from window: Window) -> (source: Source, clearsWindow: Bool)? {
        guard let source = windows[window]?.removeValue(forKey: registration) else { return nil }
        guard windows[window]?.isEmpty == true else { return (source, false) }
        windows[window] = nil
        return (source, true)
    }

    public mutating func removeAll() -> [Window: [Source]] {
        defer { windows = [:] }
        return windows.mapValues { Array($0.values) }
    }

    public func region(in window: Window, height: CGFloat, bounds: (Source) -> CGRect?) -> CGRect? {
        let combined = (windows[window] ?? [:]).values.reduce(CGRect.null) { combined, source in
            guard let rect = bounds(source), !rect.isEmpty else { return combined }
            return combined.union(CGRect(x: rect.minX, y: height - rect.maxY, width: rect.width, height: rect.height))
        }
        return combined.isNull ? nil : combined
    }
}
