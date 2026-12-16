import SwiftUI
#if os(Android)
import Android
import SkipFuse
import SkipBridge
import SwiftJNI

/// Shows a screen part written in Kotlin (AriaNotePanel.kt, AriaTabletPanel.kt,
/// AriaInstrumentPicker.kt) inside a shared view, for the few places where Skip's translated
/// SwiftUI is too slow.
///
/// Swift stays in charge: it describes what to show as one line of text, and the Kotlin view
/// sends taps back as events. Keep the holder in `@State`, so the Kotlin view is made once, and
/// show `composer(...)` in a `ComposeView`. The Kotlin class takes (labels, state, send) and has
/// `update(state)`.
@MainActor
final class AndroidKotlinView {
    private let type: JClass
    private let update: JavaMethodID
    private var object: JObject?
    private var composer: AnyDynamicObject?
    private var shown = ""
    private var event: @MainActor ([String]) -> Void = { _ in }

    /// Yes-or-no values as one number, for a `state`: the first is bit 0.
    static func bits(_ flags: [Bool]) -> String {
        "\(flags.enumerated().reduce(0) { $1.element ? $0 | 1 << $1.offset : $0 })"
    }

    init(_ name: String) {
        type = try! JClass(name: "aria/skip/\(name)")
        update = type.getMethodID(name: "update", sig: "(Ljava/lang/String;)V")!
    }

    /// `labels` is asked for once, when the Kotlin view is made; `state` is handed over whenever
    /// it changed. `event` gets the tab-separated parts of what the Kotlin view sent.
    func composer(state: String, labels: () -> String, event: @escaping @MainActor ([String]) -> Void) -> AnyDynamicObject {
        self.event = event
        defer { shown = state }
        return jniContext {
            JNI.jni.withEnv { precondition($0.PushLocalFrame($1, 16) == 0) }
            defer { JNI.jni.withEnv { _ = $0.PopLocalFrame($1, nil) } }
            if let composer, let object {
                if state != shown { try! object.call(method: update, options: [], args: [state.toJavaParameter(options: [])]) }
                return composer
            }
            let send: @MainActor (String) -> String = { [weak self] in
                self?.event($0.components(separatedBy: "\t"))
                return ""
            }
            let closure = SwiftClosure1.javaObject(forMainActor: send, options: [])!
            let ctor = type.getMethodID(name: "<init>", sig: "(Ljava/lang/String;Ljava/lang/String;Lkotlin/jvm/functions/Function1;)V")!
            let made = try! type.create(ctor: ctor, options: [], args: [labels().toJavaParameter(options: []),
                state.toJavaParameter(options: []), closure.toJavaParameter(options: [])])
            object = JObject(made)
            composer = try! AnyDynamicObject(for: made, options: [])
            return composer!
        }
    }
}

/// The tablet's Edit panel (AriaTabletPanel.kt): each piece updates on its own.
@MainActor
struct AndroidTabletPanel {
    let top = AndroidKotlinView("AriaTabletTop")
    let tools = AndroidKotlinView("AriaTabletTools")
    let keys = AndroidKotlinView("AriaTabletKeys")
    let strip = AndroidKotlinView("AriaNoteStrip")
}

/// Room for the navigation bar or taskbar under the tablet panel (AriaNavigationBarSpace in
/// AriaTabletPanel.kt). Compose keeps its height current when the bar changes.
struct AndroidNavigationBarSpace: View {
    private static let space = try? AnyDynamicObject(className: "aria.skip.AriaNavigationBarSpace")

    var body: some View {
        if let space = Self.space {
            ComposeView { space }
        }
    }
}

extension View {
    /// This view with `AndroidNavigationBarSpace` under it.
    func androidNavigationBarSpaceBelow() -> some View {
        VStack(spacing: 0) {
            self
            AndroidNavigationBarSpace()
        }
    }
}
#endif
