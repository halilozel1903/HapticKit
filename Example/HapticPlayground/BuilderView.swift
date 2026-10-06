import HapticKit
import SwiftUI
import UIKit

/// One editable step of the builder.
struct EditableStep: Identifiable, Equatable {
    enum Kind: String {
        case tap = "Tap"
        case pause = "Pause"
        case rumble = "Rumble"

        var symbol: String {
            switch self {
            case .tap: "hand.tap.fill"
            case .pause: "pause.fill"
            case .rumble: "waveform"
            }
        }
    }

    let id = UUID()
    var kind: Kind
    var intensity = 1.0
    var endIntensity = 1.0
    var sharpness = 0.5
    var duration = 0.2

    var step: HapticStep {
        switch kind {
        case .tap:
            .tap(intensity: intensity, sharpness: HapticSharpness(sharpness))
        case .pause:
            .pause(duration)
        case .rumble:
            .rumble(
                duration: duration,
                intensity: .ramp(from: intensity, to: endIntensity),
                sharpness: HapticSharpness(sharpness)
            )
        }
    }

    var detail: String {
        let n = HapticCodeFormatter.number
        switch kind {
        case .tap:
            return "intensity \(n(intensity)) · sharpness \(n(sharpness))"
        case .pause:
            return "\(n(duration)) s"
        case .rumble:
            let strength = abs(intensity - endIntensity) < 0.001 ? n(intensity) : "\(n(intensity)) → \(n(endIntensity))"
            return "\(n(duration)) s · \(strength) · sharpness \(n(sharpness))"
        }
    }

    static func tap(_ intensity: Double, sharpness: Double) -> EditableStep {
        EditableStep(kind: .tap, intensity: intensity, sharpness: sharpness)
    }

    static func pause(_ duration: Double) -> EditableStep {
        EditableStep(kind: .pause, duration: duration)
    }

    static func rumble(_ duration: Double, from start: Double, to end: Double, sharpness: Double) -> EditableStep {
        EditableStep(kind: .rumble, intensity: start, endIntensity: end, sharpness: sharpness, duration: duration)
    }

    /// The pattern the builder opens with.
    static let starter: [EditableStep] = [
        .tap(0.8, sharpness: 0.75),
        .pause(0.08),
        .tap(0.5, sharpness: 0.5),
        .pause(0.12),
        .rumble(0.4, from: 0.2, to: 1, sharpness: 0.3),
        .tap(1, sharpness: 1),
    ]
}

/// Builds a pattern from taps, pauses and rumbles, with a live timeline and code.
struct BuilderView: View {
    let model: PlaygroundModel
    @State private var steps: [EditableStep]
    @State private var selection: EditableStep.ID?

    init(model: PlaygroundModel, steps: [EditableStep] = EditableStep.starter, selection: EditableStep.ID? = nil) {
        self.model = model
        _steps = State(initialValue: steps)
        _selection = State(initialValue: selection)
    }

    private var pattern: HapticPattern {
        HapticPattern("My Pattern", steps: steps.map(\.step))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                TimelineCard(model: model, pattern: pattern, height: 120)

                Card(title: "Steps", systemImage: "list.bullet") {
                    VStack(spacing: 8) {
                        ForEach($steps) { $step in
                            StepEditor(
                                step: $step,
                                isSelected: selection == step.id,
                                select: { withAnimation(.snappy) { selection = selection == step.id ? nil : step.id } },
                                delete: { remove(step.id) }
                            )
                        }
                    }
                    HStack(spacing: 8) {
                        addButton("Tap", symbol: EditableStep.Kind.tap.symbol) { .tap(0.8, sharpness: 0.5) }
                        addButton("Pause", symbol: EditableStep.Kind.pause.symbol) { .pause(0.1) }
                        addButton("Rumble", symbol: EditableStep.Kind.rumble.symbol) { .rumble(0.3, from: 0.8, to: 0.2, sharpness: 0.3) }
                    }
                }

                CodeCard(pattern: pattern)
            }
            .padding(.horizontal)
            .padding(.bottom, 24)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Pattern Builder")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Reset", systemImage: "arrow.counterclockwise") {
                withAnimation { steps = EditableStep.starter }
                selection = nil
            }
        }
    }

    private func addButton(_ title: String, symbol: String, make: @escaping () -> EditableStep) -> some View {
        Button {
            let step = make()
            withAnimation(.snappy) {
                steps.append(step)
                selection = step.id
            }
        } label: {
            Label(title, systemImage: symbol)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
    }

    private func remove(_ id: EditableStep.ID) {
        withAnimation(.snappy) {
            steps.removeAll { $0.id == id }
            if selection == id { selection = nil }
        }
    }
}

/// A step row; selected, it shows sliders for every value.
struct StepEditor: View {
    @Binding var step: EditableStep
    let isSelected: Bool
    let select: () -> Void
    let delete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: step.kind.symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(color)
                    .frame(width: 28, height: 28)
                    .background(color.opacity(0.18), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                VStack(alignment: .leading, spacing: 1) {
                    Text(step.kind.rawValue)
                        .font(.subheadline.weight(.semibold))
                    Text(step.detail)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Button(role: .destructive, action: delete) {
                    Image(systemName: "minus.circle.fill")
                        .font(.title3)
                        .symbolRenderingMode(.hierarchical)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Delete \(step.kind.rawValue)")
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: select)
            .accessibilityAddTraits(.isButton)

            if isSelected {
                VStack(spacing: 6) {
                    switch step.kind {
                    case .tap:
                        slider("Intensity", value: $step.intensity, in: 0...1)
                        slider("Sharpness", value: $step.sharpness, in: 0...1)
                    case .pause:
                        slider("Duration", value: $step.duration, in: 0.02...1, unit: " s")
                    case .rumble:
                        slider("Duration", value: $step.duration, in: 0.05...1.5, unit: " s")
                        slider("Start", value: $step.intensity, in: 0...1)
                        slider("End", value: $step.endIntensity, in: 0...1)
                        slider("Sharpness", value: $step.sharpness, in: 0...1)
                    }
                }
                .transition(.opacity)
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isSelected ? color.opacity(0.12) : Color.clear)
        )
    }

    private var color: Color {
        step.kind == .pause ? .gray : HapticTimelineView.color(for: HapticSharpness(step.sharpness))
    }

    private func slider(_ title: String, value: Binding<Double>, in range: ClosedRange<Double>, unit: String = "") -> some View {
        HStack(spacing: 10) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 66, alignment: .leading)
            Slider(value: value, in: range, step: 0.01)
                .tint(color)
            Text(HapticCodeFormatter.number(value.wrappedValue) + unit)
                .font(.caption.monospacedDigit())
                .frame(width: 44, alignment: .trailing)
        }
        .accessibilityElement(children: .contain)
    }
}
