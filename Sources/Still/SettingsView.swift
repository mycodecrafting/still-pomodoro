import SwiftUI

struct SettingsView: View {
    @ObservedObject var model: AppModel
    @AppStorage("menuBar") private var menuBar = true
    static let width: CGFloat = 460

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Find your rhythm.").font(.system(size: 30, weight: .regular, design: .serif))
                    Text("A small space, made yours.").font(.system(size: 12)).foregroundStyle(.secondary)
                }
                DeskPreview(model: model).frame(height: 150)
            }
            .padding(.horizontal, 24).padding(.top, 34)  // Clears the traffic lights under the transparent title bar.
            Form {
                Section {
                    duration("Focus", $model.timer.focusMinutes, 1...120)
                    duration("Short break", $model.timer.breakMinutes, 1...60)
                    duration("Long break", $model.timer.longBreakMinutes, 1...60)
                    LabeledContent("Sessions before a long break") {
                        HStack(spacing: 10) {
                            Text("\(model.timer.cycles)").monospacedDigit().foregroundStyle(.secondary)
                            Stepper("Sessions before a long break", value: $model.timer.cycles, in: 2...8)
                                .labelsHidden()
                        }
                    }.onChange(of: model.timer.cycles) { _ in model.saveRhythm() }
                } header: {
                    Text("Rhythm")
                } footer: {
                    Text("Changing a duration resets the current timer.")
                }
                Section {
                    Toggle("Start breaks automatically", isOn: $model.timer.autoStartBreaks)
                    Toggle("Start focus automatically", isOn: $model.timer.autoStartFocus)
                } header: {
                    Text("Flow")
                } footer: {
                    Text("Otherwise each session waits for you to press play.")
                }
                .onChange(of: model.timer.autoStartBreaks) { _ in model.saveRhythm() }
                .onChange(of: model.timer.autoStartFocus) { _ in model.saveRhythm() }
                Section("Placement") {
                    Picker("Edge", selection: $model.edge) {
                        ForEach(["Left", "Top", "Bottom", "Right"], id: \.self) { Text($0) }
                    }.pickerStyle(.segmented)
                    Picker("Display", selection: $model.screenID) {
                        Text("Main display").tag("")
                        ForEach(model.screens, id: \.self) { Text($0.localizedName).tag(AppModel.id($0)) }
                    }
                    Slider(value: $model.offset, in: 0.1...0.9) { Text("Position") }
                }
                Section {
                    Toggle("Notify when a session ends", isOn: $model.notify)
                    Toggle("Gentle completion chime", isOn: $model.sound)
                } header: {
                    Text("Alerts")
                } footer: {
                    Text(
                        "The timer also stays out and names the phase in the menu bar until you start the next session."
                    )
                }
                Section {
                    Toggle("Show in menu bar", isOn: $menuBar)
                    LabeledContent("Still") {
                        Button("Quit Still") { NSApplication.shared.terminate(nil) }.buttonStyle(.link)
                    }
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
        }
        .frame(width: Self.width)
        .background(Color(nsColor: .windowBackgroundColor))
        .tint(Palette.ember)
    }

    private func duration(_ title: String, _ value: Binding<Int>, _ range: ClosedRange<Int>) -> some View {
        LabeledContent(title) {
            HStack(spacing: 10) {
                Text("\(value.wrappedValue) min").monospacedDigit().foregroundStyle(.secondary)
                Stepper(title, value: value, in: range).labelsHidden()
            }
        }.onChange(of: value.wrappedValue) { _ in model.saveDurations() }
    }
}

/// A miniature desk showing the widget exactly where the current settings put it.
private struct DeskPreview: View {
    @ObservedObject var model: AppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        GeometryReader { g in
            let scale: CGFloat = 0.72
            let screen = NSRect(x: 0, y: 0, width: g.size.width / scale, height: g.size.height / scale)
            let frame = Attachment.frame(edge: model.edge, screen: screen, offset: model.offset)
            ZStack {
                LinearGradient(
                    colors: [Color(red: 0.20, green: 0.22, blue: 0.30), Color(red: 0.08, green: 0.09, blue: 0.13)],
                    startPoint: .topLeading, endPoint: .bottomTrailing)
                RadialGradient(
                    colors: [Palette.ember.opacity(0.18), .clear], center: .init(x: 0.7, y: 0.15),
                    startRadius: 0, endRadius: g.size.width * 0.6)
                Capsule().fill(.white.opacity(0.10)).frame(width: g.size.width * 0.5, height: 5).offset(
                    y: -g.size.height / 2 + 9)
                WidgetView(model: model, preview: true)
                    .frame(width: frame.width, height: frame.height)
                    .shadow(color: .black.opacity(0.45), radius: 10, y: 4)
                    .scaleEffect(scale)
                    .position(x: frame.midX * scale, y: (screen.height - frame.midY) * scale)
                    .animation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.8), value: model.edge)
                    .animation(reduceMotion ? nil : .interactiveSpring(), value: model.offset)
                    .allowsHitTesting(false)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.white.opacity(0.10), lineWidth: 1)
        )
        .accessibilityLabel("Preview of the timer on the \(model.edge.lowercased()) edge")
    }
}
