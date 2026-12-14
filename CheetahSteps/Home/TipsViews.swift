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
                .blur(radius: isLocked ? 6 : 0)
                .overlay {
                    if isLocked {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(Theme.ink.opacity(0.55)))
                    }
                }
                .clipped()
            Text(isLocked ? "Premium tip" : tip.title)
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

/// "Healthy tips" section on the home screen: today's three tips plus "View all".
struct DailyTipsSection: View {
    var onPanel: Bool
    @AppStorage(Keys.readTips) private var readRaw = ""
    @AppStorage(Keys.isPremium) private var isPremium = true
    @State private var openTip: Tip?
    @State private var showAll = false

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
                    if isPremium { showAll = true } else { Haptics.soft() }
                } label: {
                    HStack(spacing: 4) {
                        if !isPremium { Image(systemName: "lock.fill") }
                        Text("View all")
                        Image(systemName: "chevron.right")
                    }
                    .font(.rounded(14, .heavy))
                    .foregroundStyle(Theme.sprint)
                }
                .buttonStyle(SquishStyle())
            }
            .padding(.horizontal, 4)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Array(tips.enumerated()), id: \.element.id) { index, tip in
                        let locked = !isPremium && index > 0
                        Button {
                            if locked { Haptics.soft() } else { openTip = tip }
                        } label: {
                            TipCard(tip: tip, width: 168, isRead: read.contains(tip), isLocked: locked)
                        }
                        .buttonStyle(SquishStyle())
                    }
                }
                .padding(.horizontal, 4)
                .padding(.vertical, 6)
            }
            .scrollClipDisabled()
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

                Text(tip.title)
                    .font(.rounded(26, .heavy))
                    .foregroundStyle(Theme.ink)

                Text(tip.body)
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
