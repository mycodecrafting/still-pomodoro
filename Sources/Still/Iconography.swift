import SwiftUI

/// Still's mark: a ring that counts down around a point of stillness. Focus is a single point; a break
/// lets it open into a ripple. The widget draws the ring itself and places the mark inside.
struct PhaseMark: View {
    let phase: TimerState.Phase
    let color: Color
    var body: some View {
        if phase == .focus {
            Circle().fill(color).frame(width: 7, height: 7)
        } else {
            Circle().stroke(color, lineWidth: 1.5).frame(width: 9, height: 9)
        }
    }
}

enum Iconography {
    /// The mark as a menu bar template image: ring with a gap at the top, point or ripple inside.
    static func statusImage(phase: TimerState.Phase) -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            guard let c = NSGraphicsContext.current?.cgContext else { return false }
            let center = CGPoint(x: 9, y: 9)
            let gap = 0.42
            c.setStrokeColor(.black)
            c.setFillColor(.black)
            c.setLineWidth(1.7)
            c.setLineCap(.round)
            c.addArc(
                center: center, radius: 6.9, startAngle: .pi / 2 + gap, endAngle: .pi / 2 - gap + 2 * .pi,
                clockwise: false)
            c.strokePath()
            if phase == .focus {
                c.fillEllipse(in: CGRect(x: 9 - 2.1, y: 9 - 2.1, width: 4.2, height: 4.2))
            } else {
                c.setLineWidth(1.3)
                c.strokeEllipse(in: CGRect(x: 9 - 2.6, y: 9 - 2.6, width: 5.2, height: 5.2))
            }
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Still"
        return image
    }
}
