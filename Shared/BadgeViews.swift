import SwiftUI

/// The round watch face badge: the friend's face inside a progress ring.
/// Lives here so the watch app can show the same picture (and the screenshots can check it).
struct BadgeRingView: View {
    var progress: Double
    var friend: String
    var locked = false

    private var faceAsset: String { friend == "terry" ? "TerryTop" : "PipFace" }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.gray.opacity(0.35), lineWidth: 5)
            if !locked {
                Circle()
                    .trim(from: 0, to: min(max(progress, 0), 1))
                    .stroke(Color(hex: 0xFF8C29), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            Image(faceAsset)
                .resizable()
                .scaledToFit()
                .padding(friend == "terry" ? 9 : 7)
                .opacity(locked ? 0.45 : 1)
            if locked {
                Image(systemName: "lock.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(4)
                    .background(Circle().fill(Color.black.opacity(0.6)))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
            }
        }
        .padding(2.5)
    }
}

/// The wide watch face badge: face, steps and a slim bar.
struct BadgeWideView: View {
    var steps: Int
    var goal: Int
    var friend: String
    var locked = false

    private var progress: Double { Double(steps) / Double(max(goal, 1)) }

    var body: some View {
        HStack(spacing: 8) {
            Image(friend == "terry" ? "TerryTop" : "PipFace")
                .resizable()
                .scaledToFit()
                .frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: 3) {
                if locked {
                    Text("Cheetah Steps").font(.headline)
                    Label("Premium", systemImage: "lock.fill").font(.caption)
                } else {
                    Text("\(steps.formatted()) steps").font(.headline)
                    Text("\(Int((progress * 100).rounded()))% of \(goal.formatted())").font(.caption)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.gray.opacity(0.35))
                            Capsule().fill(Color(hex: 0xFF8C29))
                                .frame(width: geo.size.width * min(max(progress, 0), 1))
                        }
                    }
                    .frame(height: 5)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
