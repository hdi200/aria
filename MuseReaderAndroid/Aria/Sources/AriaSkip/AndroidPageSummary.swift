import SwiftUI
#if os(Android)
import SkipFuse
import SkipBridge
import SwiftJNI

/// The Android side of `pageAccessibilitySummary` (ScoreReaderView.swift): the one TalkBack
/// element behind the score pages. Skip has no accessibilityAction or
/// accessibilityAdjustableAction, so its semantics are a Kotlin modifier (AriaPageSummary in
/// AriaAccessibility.kt): the label and value, double-tap for `activate`, and in Page Turn a
/// slider whose scroll forward and backward call `next` and `previous`.
struct AndroidPageSummary: View {
    let label: String
    let value: String
    let page: Int
    let pageCount: Int
    let turnsPages: Bool
    let hidden: Bool
    let activate: @MainActor () -> Void
    let next: @MainActor () -> Void
    let previous: @MainActor () -> Void

    // Internal, not private: Skip can't bridge a private @State.
    @State var holder = AndroidPageSummaryHolder()

    var body: some View {
        let modifier = holder.modifier(
            state: .init(label: label, value: value, page: page, pageCount: pageCount,
                         turnsPages: turnsPages, hidden: hidden)
        ) { event in
            switch event {
            case "activate": activate()
            case "next": next()
            case "previous": previous()
            default: break
            }
        }
        Color.clear.composeModifier { modifier }
    }
}

/// Makes the Kotlin modifier once per summary and hands it what changed.
@MainActor
final class AndroidPageSummaryHolder {
    struct State: Equatable {
        let label: String
        let value: String
        let page: Int
        let pageCount: Int
        let turnsPages: Bool
        let hidden: Bool
    }

    private var object: JObject?
    private var modifier: AnyDynamicObject?
    private var shown: State?
    private var event: @MainActor (String) -> Void = { _ in }

    func modifier(state: State, event: @escaping @MainActor (String) -> Void) -> AnyDynamicObject {
        self.event = event
        return jniContext {
            JNI.jni.withEnv { precondition($0.PushLocalFrame($1, 16) == 0) }
            defer { JNI.jni.withEnv { _ = $0.PopLocalFrame($1, nil) } }
            if modifier == nil {
                let send: @MainActor (String) -> String = { [weak self] in
                    self?.event($0)
                    return ""
                }
                let closure = SwiftClosure1.javaObject(forMainActor: send, options: [])!
                let made = try! PageSummaryJNI.type.create(
                    ctor: PageSummaryJNI.ctor, options: [], args: [closure.toJavaParameter(options: [])])
                object = JObject(made)
                modifier = try! AnyDynamicObject(for: made, options: [])
            }
            if state != shown, let object {
                shown = state
                try! object.call(method: PageSummaryJNI.update, options: [], args: [
                    state.label.toJavaParameter(options: []),
                    state.value.toJavaParameter(options: []),
                    Int32(state.page).toJavaParameter(options: []),
                    Int32(state.pageCount).toJavaParameter(options: []),
                    state.turnsPages.toJavaParameter(options: []),
                    state.hidden.toJavaParameter(options: []),
                ])
            }
            return modifier!
        }
    }
}

private enum PageSummaryJNI {
    static let type = try! JClass(name: "aria/skip/AriaPageSummary")
    static let ctor = type.getMethodID(name: "<init>", sig: "(Lkotlin/jvm/functions/Function1;)V")!
    static let update = type.getMethodID(name: "update", sig: "(Ljava/lang/String;Ljava/lang/String;IIZZ)V")!
}
#endif
