import Observation
import SwiftUI
import UIKit

/// The strip's measurements, read only by `MobileHorizontalScrollOverflowHint`. As `@State` of
/// the strip, each one rebuilt everything around it: on Android the whole note entry panel was
/// built a second time right after every Edit tap.
@MainActor
@Observable
final class MobileHorizontalScrollMetrics {
    var viewportWidth: CGFloat = 0
    var contentTrailingEdge: CGFloat = 0
    var hasInteracted = false
}

/// A horizontal scroll view that gives phone users a one-time visual cue when
/// content extends beyond the visible width.
struct MobileHintingHorizontalScrollView<Content: View>: View {
    var showsIndicators = false
    var hintHeight: CGFloat = 46
    var hintTint: Color = .blue

    @State var metrics = MobileHorizontalScrollMetrics()
    #if os(iOS)
    @Namespace private var viewportSpace
    #endif

    private let content: Content

    init(
        showsIndicators: Bool = false,
        hintHeight: CGFloat = 46,
        hintTint: Color = .blue,
        @ViewBuilder content: () -> Content
    ) {
        self.showsIndicators = showsIndicators
        self.hintHeight = hintHeight
        self.hintTint = hintTint
        self.content = content()
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: showsIndicators) {
            content
                .background {
                    GeometryReader { proxy in
                        Color.clear
                            .preference(
                                key: MobileHorizontalScrollContentTrailingEdgePreferenceKey.self,
                                value: trailingEdge(of: proxy)
                            )
                    }
                }
        }
        #if os(iOS)
        .coordinateSpace(name: viewportSpace)
        #endif
        .background {
            GeometryReader { proxy in
                Color.clear
                    .preference(
                        key: MobileHorizontalScrollViewportWidthPreferenceKey.self,
                        value: proxy.size.width
                    )
            }
        }
        .onPreferenceChange(MobileHorizontalScrollContentTrailingEdgePreferenceKey.self) { newEdge in
            if metrics.contentTrailingEdge != newEdge { metrics.contentTrailingEdge = newEdge }
        }
        .onPreferenceChange(MobileHorizontalScrollViewportWidthPreferenceKey.self) { newWidth in
            if metrics.viewportWidth != newWidth { metrics.viewportWidth = newWidth }
        }
        .overlay(alignment: .trailing) {
            #if os(Android)
            // Skip lets a tap through a non-hit-testing view only to the views beside it, so the
            // wrapper must pass taps too: otherwise a half-hidden button under the arrow (Lyrics
            // on a 360 dp phone) can't be tapped.
            AndroidReaderObservationScope {
                MobileHorizontalScrollOverflowHint(metrics: metrics, hintHeight: hintHeight, hintTint: hintTint)
            }
            .allowsHitTesting(false)
            #else
            MobileHorizontalScrollOverflowHint(metrics: metrics, hintHeight: hintHeight, hintTint: hintTint)
            #endif
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 4)
                .onChanged { _ in
                    guard !metrics.hasInteracted else { return }
                    withAnimation(.easeOut(duration: 0.16)) {
                        metrics.hasInteracted = true
                    }
                }
        )
    }

    private func trailingEdge(of proxy: GeometryProxy) -> CGFloat {
        #if os(iOS)
        if UIDevice.current.userInterfaceIdiom == .phone {
            // Follow the actual scroll position, including scrolls that don't trigger a drag gesture.
            return proxy.frame(in: .named(viewportSpace)).maxX
        }
        #endif
        return proxy.size.width
    }
}

/// The fade and arrow at the strip's trailing edge.
struct MobileHorizontalScrollOverflowHint: View {
    let metrics: MobileHorizontalScrollMetrics
    let hintHeight: CGFloat
    let hintTint: Color

    var body: some View {
        if showsOverflowHint {
            HStack(spacing: 0) {
                LinearGradient(
                    colors: [Color(.systemBackground).opacity(0), Color(.systemBackground).opacity(0.96)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: 20)

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(hintTint.opacity(0.72))
                    .frame(width: 24, height: hintHeight)
                    .background(Color(.systemBackground).opacity(0.96))
            }
            .allowsHitTesting(false)
            .transition(.opacity)
        }
    }

    private var showsOverflowHint: Bool {
        AriaWindowLayout.shared.usesPhoneLayout
        && metrics.contentTrailingEdge > metrics.viewportWidth + 8
        && !metrics.hasInteracted
    }
}

struct MobileHorizontalScrollContentTrailingEdgePreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

struct MobileHorizontalScrollViewportWidthPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}
