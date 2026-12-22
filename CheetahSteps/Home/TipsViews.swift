import SwiftUI

// MARK: Card

/// Rounded tip card: illustration on top, title underneath.
struct TipCard: View {
    let tip: Tip
    var width: CGFloat = 160
    var isRead = false
    var isLocked = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Image(tip.art)
                .resizable()
                .aspectRatio(270.0 / 236.0, contentMode: .fit)
                .frame(width: width)
                .overlay(alignment: .topTrailing) {
                    // Free members see the picture and title as a preview; the tip itself is Premium.
                    if isLocked { LockBadge(size: 28).padding(9) }
                }
                .clipped()
            Text(tip.shownTitle)
                .font(.rounded(14, .heavy))
                .foregroundStyle(Theme.ink)
                .lineLimit(2, reservesSpace: true)
                .multilineTextAlignment(.leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .frame(width: width, alignment: .leading)
                .background(Color.white)
        }
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(alignment: .topTrailing) {
            if isRead && !isLocked {
                Image(systemName: "checkmark")
                    .font(.system(size: 11, weight: .black))
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(tip.category.accent))
                    .overlay(Circle().stroke(.white, lineWidth: 2))
                    .padding(8)
            }
        }
        .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
    }
}

// MARK: Home section

/// One of today's tips as a wide card for the stacked deck: picture, category, title and the
/// first lines of the tip. Free members see this preview; the full tip is Premium.
struct DeckTipCard: View {
    let tip: Tip
    var isRead = false
    var isLocked = false

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(tip.art)
                .resizable()
                .interpolation(.high)
                .aspectRatio(270.0 / 236.0, contentMode: .fit)
                .frame(width: 118)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(alignment: .topLeading) {
                    if isRead && !isLocked {
                        IconView(.check, size: 12)
                            .foregroundStyle(.white)
                            .frame(width: 24, height: 24)
                            .background(Circle().fill(tip.category.accent))
                            .overlay(Circle().stroke(Color.white, lineWidth: 2))
                            .padding(6)
                    }
                }

            VStack(alignment: .leading, spacing: 5) {
                Text(tip.category.title.uppercased())
                    .font(.rounded(10, .black))
                    .kerning(0.6)
                    .foregroundStyle(tip.category.accent.blended(with: Theme.ink, 0.35))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(tip.category.tint))
                    .lineLimit(1)
                Text(tip.shownTitle)
                    .font(.rounded(16, .heavy))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                Text(tip.shownBody)
                    .font(.rounded(13, .medium))
                    .foregroundStyle(Theme.ink.opacity(0.6))
                    .lineLimit(isLocked ? 2 : 3)
                Spacer(minLength: 0)
                if isLocked {
                    HStack(spacing: 5) {
                        IconView(.crown, size: 16)
                        Text("Premium")
                    }
                    .font(.rounded(12, .heavy))
                    .foregroundStyle(Theme.brandText)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .frame(height: 158)
        .softCard(radius: 24)
    }
}

/// "Healthy tips" section on the home screen: today's three tips as a stacked deck you swipe
/// through, plus "View all". Opening a tip is Premium; everyone sees the previews.
struct DailyTipsSection: View {
    var onPanel: Bool
    @AppStorage(Keys.readTips) private var readRaw = ""
    @AppStorage(Keys.isPremium) private var isPremium = false
    @State private var openTip: Tip?
    @State private var showAll = false
    @State private var showPaywall = false
    /// Which of today's tips is on top of the deck.
    @State private var front = 0
    @State private var dragX: CGFloat = 0

    private var read: ReadTips { ReadTips(raw: readRaw) }
    private var tips: [Tip] { Tip.daily() }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Healthy tips")
                        .font(.rounded(20, .heavy))
                        .foregroundStyle(Theme.ink)
                    Text("3 new tips every day")
                        .font(.rounded(13, .medium))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    if isPremium { showAll = true } else { Haptics.soft(); showPaywall = true }
                } label: {
                    HStack(spacing: 4) {
                        if !isPremium { IconView(.lock, size: 17) }
                        Text("View all")
                        Image(systemName: "chevron.right")
                    }
                    .font(.rounded(14, .heavy))
                    .foregroundStyle(Theme.brandText)
                }
                .buttonStyle(SquishStyle())
            }
            .padding(.horizontal, 4)

            deck
            dots
        }
        .padding(onPanel ? 12 : 0)
        .background {
            if onPanel {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(Theme.background.opacity(0.9))
            }
        }
        .padding(.horizontal, onPanel ? 12 : 20)
        .sheet(item: $openTip) { tip in
            TipDetailView(tip: tip)
        }
        .fullScreenCover(isPresented: $showAll) {
            AllTipsView { showAll = false }
        }
        .paywallCover(isPresented: $showPaywall)
    }

    private func open(_ tip: Tip) {
        Haptics.soft()
        if isPremium { openTip = tip } else { showPaywall = true }
    }

    /// The three cards stacked: the top one in full, the other two peeking out underneath.
    private var deck: some View {
        let list = tips
        let count = max(list.count, 1)
        return ZStack(alignment: .top) {
            ForEach(Array(list.enumerated()), id: \.element.id) { index, tip in
                let rank = (index - front + count) % count
                DeckTipCard(tip: tip, isRead: read.contains(tip), isLocked: !isPremium)
                    .brightness(rank == 0 ? 0 : -0.025 * Double(rank))
                    .scaleEffect(1 - CGFloat(rank) * 0.05, anchor: .top)
                    .offset(x: rank == 0 ? dragX : 0, y: CGFloat(rank) * 13)
                    .rotationEffect(.degrees(rank == 0 ? Double(dragX / 28) : 0), anchor: .bottom)
                    .zIndex(Double(count - rank))
                    .allowsHitTesting(rank == 0)
                    .onTapGesture { open(tip) }
                    .accessibilityHidden(rank != 0)
                    .accessibilityAddTraits(.isButton)
            }
        }
        .padding(.bottom, 26)
        .simultaneousGesture(swipe(count: count))
    }

    /// Swipe the top card left for the next tip, right for the previous one.
    private func swipe(count: Int) -> some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { value in
                guard abs(value.translation.width) > abs(value.translation.height) else { return }
                dragX = value.translation.width
            }
            .onEnded { value in
                let dx = value.translation.width
                if abs(dx) > abs(value.translation.height), abs(dx) > 70 {
                    Haptics.soft()
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                        front = dx < 0 ? (front + 1) % count : (front + count - 1) % count
                        dragX = 0
                    }
                } else {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { dragX = 0 }
                }
            }
    }

    private var dots: some View {
        HStack(spacing: 0) {
            ForEach(0..<tips.count, id: \.self) { i in
                Capsule()
                    .fill(Theme.ink.opacity(i == front ? 0.65 : 0.18))
                    .frame(width: i == front ? 18 : 7, height: 7)
                    .frame(width: 26, height: 22)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        Haptics.soft()
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { front = i }
                    }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, -6)
        .accessibilityHidden(true)
    }
}

// MARK: All tips

/// Every tip, one swipeable row per category with an "N/M" read badge.
struct AllTipsView: View {
    var onClose: () -> Void
    @AppStorage(Keys.readTips) private var readRaw = ""
    @State private var openTip: Tip?

    private var read: ReadTips { ReadTips(raw: readRaw) }

    var body: some View {
        ZStack(alignment: .top) {
            Theme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 26) {
                    HStack {
                        Button(action: onClose) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 17, weight: .heavy))
                                .foregroundStyle(Theme.ink)
                                .frame(width: 42, height: 42)
                                .background(Circle().fill(Theme.card))
                        }
                        .buttonStyle(SquishStyle())
                        Spacer()
                        Text("Healthy tips")
                            .font(.rounded(22, .heavy))
                            .foregroundStyle(Theme.ink)
                        Spacer()
                        Color.clear.frame(width: 42, height: 42)
                    }
                    .padding(.horizontal, 20)

                    ForEach(TipCategory.allCases) { category in
                        categoryRow(category)
                    }

                    Text("Tips are general ideas for staying active and feeling good. They aren't medical advice. If something hurts or you have a health condition, check with a doctor.")
                        .font(.rounded(12, .medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 24)
                }
                .padding(.top, 8)
                .padding(.bottom, 40)
            }
        }
        .sheet(item: $openTip) { tip in
            TipDetailView(tip: tip)
        }
    }

    private func categoryRow(_ category: TipCategory) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: category.symbol)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(category.accent))
                Text(category.title)
                    .font(.rounded(19, .heavy))
                    .foregroundStyle(Theme.ink)
                Text("\(read.count(in: category))/\(category.tips.count)")
                    .font(.rounded(13, .heavy))
                    .foregroundStyle(category.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(category.tint))
                Spacer()
            }
            .padding(.horizontal, 20)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(category.tips) { tip in
                        Button { openTip = tip } label: {
                            TipCard(tip: tip, width: 150, isRead: read.contains(tip))
                        }
                        .buttonStyle(SquishStyle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 6)
            }
        }
    }
}

// MARK: Detail

struct TipDetailView: View {
    let tip: Tip
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Keys.readTips) private var readRaw = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                Image(tip.art)
                    .resizable()
                    .aspectRatio(270.0 / 236.0, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))

                Label(tip.category.title, systemImage: tip.category.symbol)
                    .font(.rounded(13, .heavy))
                    .foregroundStyle(tip.category.accent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(tip.category.tint))

                Text(tip.shownTitle)
                    .font(.rounded(26, .heavy))
                    .foregroundStyle(Theme.ink)

                Text(tip.shownBody)
                    .font(.rounded(17, .medium))
                    .foregroundStyle(Theme.ink.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)

                if let source = tip.source {
                    sourceRow(source)
                }

                Button("Got it") { dismiss() }
                    .buttonStyle(PillButtonStyle(color: tip.category.accent))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 10)
            }
            .padding(24)
        }
        .background(Theme.background)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .onAppear { readRaw = ReadTips(raw: readRaw).adding(tip) }
    }

    /// "Source: <study>" line. Opens the study or guideline in Safari when there is a link.
    @ViewBuilder
    private func sourceRow(_ source: String) -> some View {
        let label = HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: "book.closed.fill")
            Text("Source: \(source)")
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            if tip.sourceURL != nil {
                Image(systemName: "arrow.up.right")
            }
        }
        .font(.rounded(13, .semibold))
        .foregroundStyle(Theme.ink.opacity(0.55))

        if let url = tip.sourceURL {
            Link(destination: url) { label }
        } else {
            label
        }
    }
}
