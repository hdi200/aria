import SwiftUI
#if os(Android)
import Observation

/// Where each named coordinate space (`coordinateSpace(name:)`) sits in the root, in points.
/// Skip has no named spaces: the patched skip-ui gives `frame(in: .named(_))` in root
/// coordinates, and a reader subtracts the space's origin from here to get what iOS gives.
@MainActor
@Observable
final class AndroidNamedCoordinateSpaces {
    static let shared = AndroidNamedCoordinateSpaces()

    private var origins: [AnyHashable: CGPoint] = [:]

    func origin(of name: AnyHashable) -> CGPoint {
        origins[name] ?? .zero
    }

    func setOrigin(_ origin: CGPoint, for name: AnyHashable) {
        guard origins[name] != origin else { return }
        origins[name] = origin
    }

    /// `frame` (from `frame(in: .named(name))`) in the named view's own coordinates.
    func frame(_ frame: CGRect, in name: AnyHashable) -> CGRect {
        let origin = origin(of: name)
        return frame.offsetBy(dx: -origin.x, dy: -origin.y)
    }
}
#endif
