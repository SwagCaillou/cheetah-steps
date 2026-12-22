import SwiftUI

/// A slim progress bar made of each activity's color, in the order they were done.
/// Past the goal, the colors shrink to fit so the bar is simply full.
struct StepsBar: View {
    var segments: [FillSegment]
    var height: CGFloat = 9

    var body: some View {
        GeometryReader { geo in
            let total = segments.reduce(0) { $0 + max($1.amount, 0) }
            let scale = total > 1 ? 1 / total : 1
            HStack(spacing: 0) {
                ForEach(Array(segments.enumerated()), id: \.element.id) { index, seg in
                    Rectangle()
                        .fill(seg.color)
                        .frame(width: max(geo.size.width * CGFloat(max(seg.amount, 0) * scale), 0))
                        .overlay(alignment: .trailing) {
                            // A thin white gap between two activities.
                            if index < segments.count - 1 {
                                Rectangle().fill(Color.white.opacity(0.85)).frame(width: 1.5)
                            }
                        }
                }
                Spacer(minLength: 0)
            }
        }
        .frame(height: height)
        .background(Theme.track)
        .clipShape(Capsule())
        .animation(.easeInOut(duration: 0.9), value: segments)
        .accessibilityHidden(true)
    }
}

/// A progress ring split into each activity's color (1.0 of the segments = a full ring).
struct ActivityRing: View {
    var segments: [FillSegment]
    var lineWidth: CGFloat = 5

    private struct Arc: Identifiable {
        let id: String
        let color: Color
        let from: Double
        let to: Double
    }

    private var arcs: [Arc] {
        let total = segments.reduce(0) { $0 + max($1.amount, 0) }
        let scale = total > 1 ? 1 / total : 1
        var start = 0.0
        var result: [Arc] = []
        for seg in segments {
            let end = min(start + max(seg.amount, 0) * scale, 1)
            result.append(Arc(id: seg.id, color: seg.color, from: start, to: end))
            start = end
        }
        return result
    }

    var body: some View {
        ZStack {
            Circle().stroke(Theme.track, lineWidth: lineWidth)
            ForEach(arcs) { arc in
                Circle()
                    .trim(from: arc.from, to: arc.to)
                    .stroke(arc.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                    .rotationEffect(.degrees(-90))
            }
        }
        .animation(.spring(response: 0.8, dampingFraction: 0.8), value: segments)
    }
}

/// A soft oval shadow on the ground, under a character's feet.
struct GroundShadow: View {
    /// Darker over a habitat picture, lighter on the plain cream background.
    var strong = false

    var body: some View {
        ZStack {
            Ellipse()
                .fill(Theme.shadow.opacity(strong ? 0.30 : 0.15))
                .blur(radius: 9)
            Ellipse()
                .fill(Theme.shadow.opacity(strong ? 0.20 : 0.10))
                .padding(.horizontal, 44)
                .padding(.vertical, 8)
                .blur(radius: 4)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
