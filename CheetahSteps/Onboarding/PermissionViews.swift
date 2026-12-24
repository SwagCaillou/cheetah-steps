import SwiftUI

// MARK: - 4. Apple Health + Motion

struct HealthPermissionView: View {
    var onNext: () -> Void
    @Environment(HealthKitManager.self) private var health
    @Environment(MotionManager.self) private var motion
    @State private var demoSteps = 1240
    @State private var working = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                CornerTextButton(title: String(localized: "SKIP"), action: onNext)
            }
            .padding(.horizontal, 12)

            Text("Let Pip count for you")
                .font(.rounded(28, .heavy))
                .foregroundStyle(Theme.ink)
                // Two lines in longer languages, such as French, also on a small iPhone: there the
                // picture below gives up some height instead of the title being cut off.
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 24)
            Text("Connect Apple Health and your steps fill Pip automatically. Allow Motion and Pip runs along whenever you do.")
                .font(.rounded(15, .medium))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 32)
                .padding(.top, 6)

            // Illustration card: Pip running on a track with a live counter.
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .fill(LinearGradient(colors: [Color(red: 1, green: 0.93, blue: 0.8), Theme.gold.opacity(0.7)],
                                         startPoint: .top, endPoint: .bottom))
                VStack {
                    HStack(spacing: 10) {
                        Image(systemName: "heart.fill")
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .background(RoundedRectangle(cornerRadius: 9).fill(.pink))
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Steps today").font(.rounded(12, .semibold)).foregroundStyle(.secondary)
                            Text(demoSteps.formatted())
                                .font(.rounded(20, .heavy))
                                .foregroundStyle(Theme.ink)
                                .contentTransition(.numericText(value: Double(demoSteps)))
                        }
                        Spacer()
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.white.opacity(0.9)))
                    .padding(16)

                    Spacer()
                    ZStack(alignment: .bottom) {
                        SpeedLines().frame(height: 80)
                        PipRunnerView(speed: 2.8).frame(width: 200)
                    }
                    Capsule().fill(Theme.spot.opacity(0.25)).frame(height: 6).padding(.horizontal, 24)
                        .padding(.bottom, 30)
                }
            }
            .frame(minHeight: 240, maxHeight: 340)
            .layoutPriority(1)
            .padding(.horizontal, 28)
            .padding(.top, 24)
            .popIn(delay: 0.1)

            Spacer()

            Button {
                guard !working else { return }
                working = true
                Task {
                    await health.requestAuthorization()
                    motion.start()   // first call shows the Motion & Fitness prompt
                    working = false
                    onNext()
                }
            } label: {
                HStack(spacing: 8) {
                    if working { ProgressView().tint(.white) }
                    Text("Connect Apple Health")
                }
            }
            .buttonStyle(PillButtonStyle())
            .padding(.bottom, 8)

            Button("Not now", action: onNext)
                .font(.rounded(14, .bold))
                .foregroundStyle(.secondary)
                .padding(.bottom, 24)
        }
        .background(Theme.background.ignoresSafeArea())
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(0.9))
                withAnimation(.snappy) { demoSteps += Int.random(in: 12...40) }
            }
        }
    }
}

// MARK: - 5. Reminders

struct RemindersView: View {
    var onNext: () -> Void
    @State private var messageIndex = 0

    private let messages = [
        (String(localized: "Pip is stretching 🐾"), String(localized: "A quick walk before lunch?")),
        (String(localized: "2,000 steps to go!"), String(localized: "You've totally got this.")),
        (String(localized: "Tail wag alert"), String(localized: "You've been still for a while. Stroll time?")),
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                CornerTextButton(title: String(localized: "SKIP"), action: onNext)
            }
            .padding(.horizontal, 12)

            Text("Gentle nudges")
                .font(.rounded(28, .heavy))
                .foregroundStyle(Theme.ink)
            Text("Pip will cheer you on when you've been sitting too long.")
                .font(.rounded(15, .medium))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)
                .padding(.top, 6)

            ZStack(alignment: .top) {
                SavannaScene()
                    .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
                PipSittingView()
                    .frame(height: 170)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .padding(.bottom, 18)

                // Notification bubble that swaps every few seconds.
                let msg = messages[messageIndex]
                HStack(spacing: 10) {
                    Image("PipIcon")
                        .resizable()
                        .frame(width: 38, height: 38)
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(msg.0).font(.rounded(14, .heavy)).foregroundStyle(Theme.ink)
                        Text(msg.1).font(.rounded(12, .medium)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("now").font(.rounded(11, .medium)).foregroundStyle(.secondary)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.white.opacity(0.95)))
                .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
                .padding(14)
                .id(messageIndex)
                .transition(.asymmetric(insertion: .move(edge: .top).combined(with: .opacity),
                                        removal: .scale(scale: 0.9).combined(with: .opacity)))
            }
            .frame(height: 360)
            .padding(.horizontal, 28)
            .padding(.top, 24)
            .popIn(delay: 0.1)

            Spacer()

            Button("Remind me to move") {
                Task {
                    _ = await ReminderScheduler.requestAndSchedule()
                    onNext()
                }
            }
            .buttonStyle(PillButtonStyle())
            .padding(.bottom, 30)
        }
        .background(Theme.background.ignoresSafeArea())
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2.6))
                withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) {
                    messageIndex = (messageIndex + 1) % messages.count
                }
            }
        }
    }
}

/// Code-drawn savanna: sky, sun, drifting clouds, rolling hills and an acacia tree.
struct SavannaScene: View {
    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                let w = size.width, h = size.height
                ctx.fill(Path(CGRect(origin: .zero, size: size)),
                         with: .linearGradient(Gradient(colors: [Color(red: 0.62, green: 0.85, blue: 0.98),
                                                                  Color(red: 1, green: 0.93, blue: 0.80)]),
                                               startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
                // Sun with a slow pulse
                let r = 30 + CGFloat(sin(t * 1.2)) * 2
                ctx.fill(Path(ellipseIn: CGRect(x: w * 0.72 - r, y: h * 0.38 - r, width: r * 2, height: r * 2)),
                         with: .color(Color(red: 1, green: 0.8, blue: 0.35)))
                // Clouds
                for i in 0..<2 {
                    let speed = 10.0 + Double(i) * 6
                    let span = Double(w) + 140
                    let x = CGFloat((t * speed + Double(i) * 170).truncatingRemainder(dividingBy: span)) - 70
                    let y = h * (0.34 + CGFloat(i) * 0.12)
                    var cloud = Path()
                    cloud.addEllipse(in: CGRect(x: x, y: y, width: 60, height: 22))
                    cloud.addEllipse(in: CGRect(x: x + 14, y: y - 12, width: 34, height: 28))
                    ctx.fill(cloud, with: .color(.white.opacity(0.85)))
                }
                // Hills
                var back = Path()
                back.move(to: CGPoint(x: 0, y: h * 0.70))
                back.addQuadCurve(to: CGPoint(x: w, y: h * 0.66), control: CGPoint(x: w * 0.5, y: h * 0.55))
                back.addLine(to: CGPoint(x: w, y: h)); back.addLine(to: CGPoint(x: 0, y: h)); back.closeSubpath()
                ctx.fill(back, with: .color(Color(red: 0.98, green: 0.78, blue: 0.45)))
                var front = Path()
                front.move(to: CGPoint(x: 0, y: h * 0.80))
                front.addQuadCurve(to: CGPoint(x: w, y: h * 0.82), control: CGPoint(x: w * 0.45, y: h * 0.70))
                front.addLine(to: CGPoint(x: w, y: h)); front.addLine(to: CGPoint(x: 0, y: h)); front.closeSubpath()
                ctx.fill(front, with: .color(Color(red: 0.93, green: 0.67, blue: 0.33)))
                // Acacia tree
                let tx = w * 0.16, ty = h * 0.68
                var trunk = Path()
                trunk.move(to: CGPoint(x: tx, y: ty))
                trunk.addLine(to: CGPoint(x: tx + 4, y: ty - 60))
                ctx.stroke(trunk, with: .color(Theme.earBrown), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                ctx.fill(Path(ellipseIn: CGRect(x: tx - 40, y: ty - 80, width: 90, height: 28)),
                         with: .color(Color(red: 0.44, green: 0.64, blue: 0.34)))
            }
        }
    }
}
