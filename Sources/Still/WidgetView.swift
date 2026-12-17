import SwiftUI

enum Palette {
    static let ink = Color.black
    static let paper = Color(red: 0.965, green: 0.945, blue: 0.895)
    static let ember = Color(red: 1.0, green: 0.71, blue: 0.50)
    static let sage = Color(red: 0.62, green: 0.89, blue: 0.76)
}

/// The slab grows out of the bezel: concave fillets flare into the screen edge, and only the exposed
/// corners are rounded. Coordinates are (along the edge, depth from the bezel) and mapped per edge.
struct AttachmentShape: InsettableShape {
    static let ear: CGFloat = 10
    static let corner: CGFloat = 20
    let edge: String
    var inset: CGFloat = 0
    /// Leaves the bezel side unclosed so a stroke only traces the exposed outline.
    var open = false
    func inset(by amount: CGFloat) -> AttachmentShape {
        var s = self
        s.inset += amount
        return s
    }
    func path(in rect: CGRect) -> Path {
        let rect = rect.insetBy(dx: inset, dy: inset)
        let vertical = Attachment.isVertical(edge)
        let length = vertical ? rect.height : rect.width
        let depth = vertical ? rect.width : rect.height
        let e = max(0, Self.ear - inset)
        let r = max(0, Self.corner - inset)
        func at(_ a: CGFloat, _ d: CGFloat) -> CGPoint {
            switch edge {
            case "Top": return CGPoint(x: rect.minX + a, y: rect.minY + d)
            case "Bottom": return CGPoint(x: rect.minX + a, y: rect.maxY - d)
            case "Left": return CGPoint(x: rect.minX + d, y: rect.minY + a)
            default: return CGPoint(x: rect.maxX - d, y: rect.minY + a)
            }
        }
        var p = Path()
        p.move(to: at(0, 0))
        p.addQuadCurve(to: at(e, e), control: at(e, 0))
        p.addLine(to: at(e, depth - r))
        p.addQuadCurve(to: at(e + r, depth), control: at(e, depth))
        p.addLine(to: at(length - e - r, depth))
        p.addQuadCurve(to: at(length - e, depth - r), control: at(length - e, depth))
        p.addLine(to: at(length - e, e))
        p.addQuadCurve(to: at(length, 0), control: at(length - e, 0))
        if !open { p.closeSubpath() }
        return p
    }
}

/// Controls settle in with a small spring instead of snapping.
struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.88 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.55), value: configuration.isPressed)
    }
}

struct WidgetView: View {
    @ObservedObject var model: AppModel
    /// The settings preview never folds along with the real panel.
    var preview = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hovering = false
    /// True once the slide has finished. The ellipsis is an AppKit-backed Menu that cannot follow an
    /// animated offset, so it stays hidden until the slab has come to rest.
    @State private var settled = true
    private var vertical: Bool { Attachment.isVertical(model.edge) }
    private var focus: Bool { model.timer.phase == .focus }
    private var running: Bool { model.timer.isRunning }
    private var folded: Bool { model.folded && !preview }
    private var accent: Color { focus ? Palette.ember : Palette.sage }
    private var shape: AttachmentShape { AttachmentShape(edge: model.edge) }
    private var bezelSide: UnitPoint {
        switch model.edge {
        case "Top": return .top
        case "Bottom": return .bottom
        case "Left": return .leading
        default: return .trailing
        }
    }
    private var lipSide: UnitPoint {
        switch model.edge {
        case "Top": return .bottom
        case "Bottom": return .top
        case "Left": return .trailing
        default: return .leading
        }
    }

    var body: some View {
        Group {
            if vertical {
                VStack(spacing: 10) {
                    emblem
                    time
                    sessionMarks
                    Spacer(minLength: 0)
                    playButton
                    moreMenu
                }.padding(.top, 14).padding(.bottom, 8).padding(.vertical, AttachmentShape.ear)
            } else {
                HStack(spacing: 13) {
                    emblem
                    time
                    Spacer(minLength: 0)
                    playButton
                    moreMenu
                }.padding(.leading, 15).padding(.trailing, 10).padding(.horizontal, AttachmentShape.ear)
            }
        }
        .opacity(folded ? 0 : 1)  // Nothing but the bar shows in the tab.
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(Palette.paper)
        .background { surface }
        .overlay { lip }
        .clipShape(shape)
        .overlay {
            AttachmentShape(edge: model.edge, inset: 0.5, open: true).stroke(
                .white.opacity(hovering ? 0.22 : 0.13), lineWidth: 1)
        }
        .preferredColorScheme(.dark)
        .onHover {
            hovering = $0
            model.hovering = $0
        }
        .task(id: folded) {
            settled = false
            try? await Task.sleep(nanoseconds: 650_000_000)
            settled = !folded
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: hovering)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.45), value: model.timer.phase)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: running)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: folded)
        .contextMenu { menuItems }
        .offset(slide)
        .animation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.86), value: folded)
    }

    /// Folded, the slab slides into the bezel until only `Attachment.peek` remains. The vacated part of the
    /// panel is fully transparent, which macOS treats as click-through.
    private var slide: CGSize {
        guard folded else { return .zero }
        let size = Attachment.size(model.edge)
        switch model.edge {
        case "Top": return CGSize(width: 0, height: -(size.height - Attachment.peek))
        case "Bottom": return CGSize(width: 0, height: size.height - Attachment.peek)
        case "Left": return CGSize(width: -(size.width - Attachment.peek), height: 0)
        default: return CGSize(width: size.width - Attachment.peek, height: 0)
        }
    }

    private var surface: some View {
        ZStack {
            Palette.ink
            LinearGradient(
                colors: [.clear, .white.opacity(hovering ? 0.09 : 0.05)], startPoint: bezelSide, endPoint: lipSide)
        }
    }

    /// A warm light along the exposed lip that shortens as time runs out. It is what remains visible
    /// when the slab has slid into the edge.
    private var lip: some View {
        GeometryReader { g in
            let inset = AttachmentShape.ear + AttachmentShape.corner  // Stays within the straight run of the lip.
            let thickness: CGFloat = folded ? 3 : 2
            let depth: CGFloat = folded ? 5 : 2  // Centred in the visible tab when folded, hugging the lip when out.
            let length = (vertical ? g.size.height : g.size.width) - inset * 2
            let lit = max(thickness, length * (1 - model.timer.progress))
            ZStack(alignment: vertical ? .top : .leading) {
                Capsule().fill(accent.opacity(folded ? 0.25 : 0.10))
                Capsule().fill(accent).frame(width: vertical ? thickness : lit, height: vertical ? lit : thickness)
                    .shadow(color: accent.opacity(0.9), radius: 3)
            }
            .frame(width: vertical ? thickness : length, height: vertical ? length : thickness)
            .position(
                x: vertical ? (model.edge == "Right" ? depth : g.size.width - depth) : g.size.width / 2,
                y: vertical ? g.size.height / 2 : (model.edge == "Top" ? g.size.height - depth : depth)
            )
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: folded)
        }.allowsHitTesting(false).accessibilityHidden(true)
    }

    private var emblem: some View {
        ZStack {
            // A steady glow while running. A pulsing one kept SwiftUI rendering every frame.
            Circle().fill(accent.opacity(0.30)).blur(radius: 8).scaleEffect(1.1).opacity(running ? 1 : 0)
            Circle().stroke(accent.opacity(0.16), lineWidth: 2)
            Circle().trim(from: 0, to: max(0.012, 1 - model.timer.progress))
                .stroke(accent, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: accent.opacity(running ? 0.7 : 0.25), radius: running ? 4 : 1)
            PhaseMark(phase: model.timer.phase, color: accent)
        }.frame(width: 30, height: 30)
            .accessibilityHidden(true)
    }

    private var time: some View {
        VStack(spacing: vertical ? 0 : 1) {
            if vertical {
                Text(String(model.timer.display.prefix(2)))
                Capsule().fill(accent.opacity(0.55)).frame(width: 12, height: 1.5).padding(.vertical, 3)
                Text(String(model.timer.display.suffix(2))).foregroundStyle(Palette.paper.opacity(0.55))
            } else {
                Text(model.timer.display)
                Text(focus ? "FOCUS" : "BREATHE")
                    .font(.system(size: 7, weight: .semibold)).tracking(2.2).foregroundStyle(accent.opacity(0.9))
            }
        }
        .font(.system(size: 26, weight: .regular, design: .serif))
        .monospacedDigit().tracking(-0.5)
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "\(model.timer.phase.title), \(model.timer.display) remaining, \(running ? "running" : "paused")")
    }

    private var sessionMarks: some View {
        let cycles = model.timer.cycles
        let done = model.timer.completed % cycles
        return HStack(spacing: 4) {
            ForEach(0..<cycles, id: \.self) { index in
                Capsule().fill(index < done ? accent : Palette.paper.opacity(0.16))
                    .frame(width: index < done && cycles <= 5 ? 8 : 3, height: 3)  // Wide marks only while they fit.
            }
        }.accessibilityLabel("\(model.timer.completed) sessions completed")
    }

    private var playButton: some View {
        Button(action: model.toggle) {
            ZStack {
                // Idle: a solid warm coin inviting a tap. Running: it recedes into a quiet ring.
                Circle().fill(accent).opacity(running ? 0 : 1)
                    .shadow(color: accent.opacity(hovering ? 0.55 : 0.35), radius: hovering ? 10 : 6, y: 2)
                Circle().stroke(accent.opacity(hovering ? 0.6 : 0.32), lineWidth: 1.5).opacity(running ? 1 : 0)
                Image(systemName: running ? "pause.fill" : "play.fill")
                    .font(.system(size: 10.5, weight: .bold))
                    .offset(x: running ? 0 : 1)
                    .foregroundStyle(running ? accent : Palette.ink)
            }
            .frame(width: 30, height: 30)
            .scaleEffect(hovering ? 1.05 : 1)
            .contentShape(Circle())
        }
        .buttonStyle(PressStyle())
        .keyboardShortcut(.space, modifiers: [])
        .help(running ? "Pause" : "Start session")
        .accessibilityLabel(running ? "Pause timer" : "Start timer")
    }

    private var moreMenu: some View {
        Menu {
            menuItems
        } label: {
            Image(systemName: "ellipsis").font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Palette.paper.opacity(0.8)).opacity(hovering && settled ? 1 : 0)
                .frame(width: 22, height: 22)
        }
        .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
        .help("Timer controls and settings").accessibilityLabel("Timer controls and settings")
    }

    private var menuItems: some View { TimerMenu(model: model) }
}

/// Shared by the widget's ellipsis menu, its right-click menu, and the menu bar item.
struct TimerMenu: View {
    @ObservedObject var model: AppModel
    var body: some View {
        Text("\(model.timer.phase.title) · \(model.timer.completed) completed")
        Button(model.timer.isRunning ? "Pause" : "Start", action: model.toggle)
        Button("Reset session") { model.timer.reset() }
        Button("Skip to next session") { model.timer.advance() }
        Divider()
        Button("Settings…") { model.showSettings?() }.keyboardShortcut(",")
        Button("Quit Still") { NSApplication.shared.terminate(nil) }.keyboardShortcut("q")
    }
}

/// Menu bar label: the emblem, plus the remaining time while a session runs.
struct StatusLabel: View {
    @ObservedObject var model: AppModel
    var body: some View {
        HStack(spacing: 4) {
            Image(nsImage: Iconography.statusImage(phase: model.timer.phase))
            if model.timer.isRunning {
                Text(model.timer.display).monospacedDigit()
            } else if model.awaiting {
                Text(model.timer.phase == .focus ? "Focus" : "Breathe")
            }
        }
    }
}
