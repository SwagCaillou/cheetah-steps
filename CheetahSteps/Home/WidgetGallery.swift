import SwiftUI

/// Screenshot mode only ("-shot widgets", "widgetsLock"): shows the widgets at their real
/// iPhone size on a wallpaper, since the build robot can't place widgets on a Home Screen.
struct WidgetGalleryView: View {
    var shot: String

    private static let medium = CGSize(width: 364, height: 170)

    private func data(friend: String = "pip", habitat: String = "", premium: Bool = true,
                      health: Int = 3_000, manual: [WatchStripe]? = nil) -> TodayWidgetData {
        var d = TodayWidgetData.sample
        d.friend = friend
        d.habitat = habitat
        d.isPremium = premium
        d.healthSteps = health
        if let manual { d.manual = manual }
        return d
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0xFFD9A8), Color(hex: 0xF7B98B), Color(hex: 0xD99ABF)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
            ScrollView {
                VStack(spacing: 14) {
                    if shot == "widgetsLock" { lockShot } else { homeShot }
                }
                .padding(.top, 8)
                .frame(maxWidth: .infinity)
            }
        }
    }

    @ViewBuilder
    private var homeShot: some View {
        caption("B · Pip at home (Savanna)")
        widget { HomeWidgetBackground(data: data(habitat: "savanna")) } content: { HomeWidgetView(data: data(habitat: "savanna")) }
        caption("B · Terry, Night Sky, goal reached")
        widget { HomeWidgetBackground(data: data(friend: "terry", habitat: "night", health: 9_000)) } content: {
            HomeWidgetView(data: data(friend: "terry", habitat: "night", health: 9_000))
        }
        caption("B · no habitat picked")
        widget { HomeWidgetBackground(data: data()) } content: { HomeWidgetView(data: data()) }
        caption("C · Quick add")
        widget { WidgetStyle.cream } content: { QuickAddWidgetView(data: data(), interactive: false) }
    }

    @ViewBuilder
    private var lockShot: some View {
        caption("E · F · G · Lock Screen")
        VStack(spacing: 12) {
            Text("Mon 14  ·  \(TodayWidgetData.sample.percent)% · \(TodayWidgetData.sample.steps.formatted()) steps")
                .font(.system(size: 15, weight: .semibold))
            Text("9:41").font(.system(size: 76, weight: .bold, design: .rounded))
            HStack(spacing: 14) {
                BadgeRingView(progress: TodayWidgetData.sample.progress, friend: "pip")
                    .frame(width: 76, height: 76)
                    .background(Circle().fill(.white.opacity(0.15)))
                BadgeWideView(steps: TodayWidgetData.sample.steps, goal: TodayWidgetData.sample.goal, friend: "pip")
                    .padding(.horizontal, 8)
                    .frame(width: 172, height: 76)
                    .background(RoundedRectangle(cornerRadius: 16).fill(.white.opacity(0.15)))
            }
        }
        .foregroundStyle(.white)
        .padding(.vertical, 18)
        .frame(width: 364)
        .background(RoundedRectangle(cornerRadius: 28).fill(LinearGradient(colors: [Color(hex: 0x3B4B78), Color(hex: 0x7A6AA8)], startPoint: .top, endPoint: .bottom)))
        caption("B · free member (locked)")
        widget { HomeWidgetBackground(data: data(premium: false)) } content: { HomeWidgetView(data: data(premium: false)) }
        caption("C · free member (locked)")
        widget { WidgetStyle.cream } content: { QuickAddWidgetView(data: data(premium: false), interactive: false) }
    }

    private func caption(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .foregroundStyle(.black.opacity(0.55))
    }

    private func widget<B: View, C: View>(@ViewBuilder background: () -> B, @ViewBuilder content: () -> C) -> some View {
        content()
            .frame(width: Self.medium.width, height: Self.medium.height)
            .background { background() }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: .black.opacity(0.12), radius: 8, y: 4)
    }
}
