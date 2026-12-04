import SwiftUI
#if !os(Android)
import UIKit
#endif

struct ScoreReaderTempoRampSheet: View {
    let writtenLoopDuration: TimeInterval
    let initialStartSpeed: Double
    /// Written tempo at the loop's first bar; each speed also shows as BPM.
    var writtenTempoBpm: Double = 0
    let startAction: (_ start: Double, _ target: Double, _ step: Double, _ repeatsPerStep: Int) -> Void

    @Environment(\.dismiss) var dismiss
    @State var startSpeed: Double = 0.7
    @State var targetSpeed: Double = 1.0
    @State var step: Double = 0.05
    @State var repeatsPerStep = 1
    @State var didLoadInitialValue = false

    private static let speedRange: ClosedRange<Double> = 0.25...1.5
    private static let stepRange: ClosedRange<Double> = 0.01...0.25

    var body: some View {
        presentation.onAppear {
            guard !didLoadInitialValue else { return }
            didLoadInitialValue = true
            startSpeed = min(max((initialStartSpeed * 20).rounded() / 20, Self.speedRange.lowerBound), Self.speedRange.upperBound)
            if abs(initialStartSpeed - 1) < 0.001 { startSpeed = 0.7 }
            // A practice speed above 100% would otherwise leave the target below the start.
            if startSpeed >= Self.speedRange.upperBound { startSpeed = Self.speedRange.upperBound - step }
            targetSpeed = max(targetSpeed, ((startSpeed + step) * 100).rounded() / 100)
        }
    }

    @ViewBuilder
    private var presentation: some View {
        #if os(Android)
        // One detent from the measured content (see the Playback & Practice sheet).
        ScrollView(.vertical, showsIndicators: false) {
            controls.popoverPanelScrollContent()
        }
        .presentationCompactPopoverWhenAvailable()
        #else
        ScrollView { controls }
            .presentationDetents([.height(470), .large])
            .presentationDragIndicator(.visible)
            .presentationBackground(Color(uiColor: .systemBackground))
        #endif
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(AriaStrings.text("Tempo Ramp"))
                    .font(.title3.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .semibold))
                        .frame(width: 44, height: 44)
                        .background(Color.primary.opacity(0.06), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(AriaStrings.text("Close"))
            }

            VStack(spacing: 0) {
                settingRow(AriaStrings.text("Starting tempo")) {
                    percentStepper(value: $startSpeed, range: Self.speedRange, increment: 0.05,
                                   accessibilityName: AriaStrings.text("starting speed"))
                }
                Divider()
                settingRow(AriaStrings.text("Target tempo")) {
                    percentStepper(value: $targetSpeed, range: Self.speedRange, increment: 0.05,
                                   accessibilityName: AriaStrings.text("target speed"))
                }
                Divider()
                settingRow(AriaStrings.text("Increase tempo by")) { increaseStepper }
                Divider()
                settingRow(AriaStrings.text("After")) { repeatStepper }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 3)
            .background(Color.primary.opacity(0.035), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.primary.opacity(0.08)))

            if let ramp, let summary = timeToTargetSummary(for: ramp) {
                summaryLabel(summary)
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
            } else if ramp == nil {
                Text(AriaStrings.text("Set a target above the starting tempo."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    #if os(Android)
                    .padding(12) // the height of the summary box it replaces
                    #endif
            }

            Button {
                startAction(startSpeed, targetSpeed, step, repeatsPerStep)
                dismiss()
            } label: {
                Text(AriaStrings.text("Start Ramp"))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(targetSpeed > startSpeed ? Color.blue : Color.gray, in: RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .disabled(targetSpeed <= startSpeed)

            #if os(Android)
            // Kept in the layout so the sheet, sized to its content, doesn't resize while
            // the values change.
            loopingFootnote.opacity(ramp != nil ? 1 : 0)
            #else
            if ramp != nil { loopingFootnote }
            #endif
        }
        .padding(20)
        .frame(maxWidth: 500)
        .frame(maxWidth: .infinity)
    }

    /// Android's font sits "→" low, on the math baseline; there the arrow is the
    /// arrow.right icon, centred on the text.
    @ViewBuilder
    private func summaryLabel(_ summary: String) -> some View {
        #if os(Android)
        let parts = summary.components(separatedBy: " → ")
        if parts.count == 2 {
            HStack(spacing: 5) {
                Text(parts[0])
                Image(systemName: "arrow.right")
                    .font(.system(size: 12, weight: .bold))
                Text(parts[1])
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(summary.replacingOccurrences(of: " → ", with: " to "))
        } else {
            Text(summary)
        }
        #else
        Text(summary)
        #endif
    }

    private var loopingFootnote: some View {
        Text(AriaStrings.text("Playback keeps looping at {0} until you stop.", String(describing: Self.percent(targetSpeed))))
            .font(.footnote)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
    }

    private var ramp: ScoreTempoRamp? {
        guard targetSpeed > startSpeed + 0.001 else { return nil }
        return ScoreTempoRamp(baseSpeed: initialStartSpeed, startSpeed: startSpeed, targetSpeed: targetSpeed,
                              step: step, repeatsPerStep: repeatsPerStep)
    }

    private func timeToTargetSummary(for ramp: ScoreTempoRamp) -> String? {
        let estimate = ramp.timeToTarget(writtenLoopDuration: writtenLoopDuration)
        guard estimate > 0, estimate.isFinite else { return nil }
        let (minutes, seconds) = Int(estimate.rounded(.up)).quotientAndRemainder(dividingBy: 60)
        let time = minutes == 0 ? AriaStrings.text("{0} sec", String(seconds))
            : seconds == 0 ? AriaStrings.text("{0} min", String(minutes))
            : AriaStrings.text("{0} min {1} sec", String(minutes), String(seconds))
        // "84 → 120 BPM over about 1 min 14 sec" when the written tempo is known.
        guard writtenTempoBpm > 0 else {
            return AriaStrings.text("Reaches {0} in about {1}", Self.percent(ramp.targetSpeed), time)
        }
        let start = Int((writtenTempoBpm * ramp.startSpeed).rounded())
        let target = Int((writtenTempoBpm * ramp.targetSpeed).rounded())
        return AriaStrings.text("{0} → {1} BPM over about {2}", String(start), String(target), time)
    }

    private var increaseStepper: some View {
        percentStepper(value: $step, range: Self.stepRange, increment: 0.01,
                       accessibilityName: AriaStrings.text("tempo increase"), prefix: "+")
    }

    private var repeatStepper: some View {
        stepper(value: AriaStrings.count("tempoRamp.loops", repeatsPerStep),
                accessibilityName: AriaStrings.text("loops per increase"),
                decrease: { repeatsPerStep = max(1, repeatsPerStep - 1) },
                increase: { repeatsPerStep += 1 })
    }

    private func settingRow<Control: View>(_ title: String, @ViewBuilder control: () -> Control) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.body.weight(.medium))
            Spacer(minLength: 0)
            control()
        }
        .padding(.vertical, 3)
    }

    private func percentStepper(value: Binding<Double>, range: ClosedRange<Double>, increment: Double,
                                accessibilityName: String, prefix: String = "") -> some View {
        stepper(value: prefix + Self.percent(value.wrappedValue),
                accessibilityName: accessibilityName,
                decrease: {
                    value.wrappedValue = max(range.lowerBound, ((value.wrappedValue - increment) * 100).rounded() / 100)
                }, increase: {
                    value.wrappedValue = min(range.upperBound, ((value.wrappedValue + increment) * 100).rounded() / 100)
                })
    }

    private func stepper(value: String, accessibilityName: String,
                         decrease: @escaping () -> Void, increase: @escaping () -> Void) -> some View {
        HStack(spacing: 4) {
            stepButton("minus", label: AriaStrings.text("Lower {0}", String(describing: accessibilityName)), action: decrease)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .fixedSize(horizontal: true, vertical: false)
                .frame(minWidth: 66)
            stepButton("plus", label: AriaStrings.text("Raise {0}", String(describing: accessibilityName)), action: increase)
        }
    }

    private func stepButton(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .medium))
                .frame(width: 44, height: 44)
                .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 9))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    static func percent(_ speed: Double) -> String {
        "\(Int((speed * 100).rounded()))%"
    }
}
