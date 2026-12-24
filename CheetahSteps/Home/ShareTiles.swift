import SwiftUI

/// "Share your day": four squishy tiles that take the place of the Share button once it's tapped.
struct ShareTilesPanel: View {
    var onPick: (ShareTarget) -> Void

    var body: some View {
        VStack(spacing: 13) {
            Text("Share your day")
                .font(.rounded(17, .heavy))
                .foregroundStyle(Theme.ink)
            HStack(alignment: .top, spacing: 0) {
                ForEach(Array(ShareTarget.allCases.enumerated()), id: \.element) { i, target in
                    Button {
                        Haptics.soft()
                        onPick(target)
                    } label: {
                        ShareTile(target: target)
                    }
                    .buttonStyle(SquishStyle())
                    .frame(maxWidth: .infinity)
                    .popIn(delay: 0.05 * Double(i))
                }
            }
        }
        .padding(.top, 16)
        .padding(.bottom, 15)
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity)
        .softCard(radius: 30)
    }
}

/// One tile: a soft white key with the app's logo on it, and its name below.
private struct ShareTile: View {
    var target: ShareTarget

    private let shape = RoundedRectangle(cornerRadius: 21, style: .continuous)

    var body: some View {
        VStack(spacing: 9) {
            icon
                .frame(width: 66, height: 66)
                .background {
                    shape.fill(.white)
                        .overlay(shape.strokeBorder(Theme.lip.opacity(0.55), lineWidth: 1))
                        .background(shape.fill(Theme.lip).offset(y: 3))
                        .shadow(color: Theme.shadow.opacity(0.12), radius: 6, y: 5)
                }
            Text(target.title)
                .font(.rounded(13, .bold))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .padding(.horizontal, 3)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(target.title)
    }

    /// Instagram's and Facebook's logos have to stay exactly as Meta made them, on a plain white tile.
    @ViewBuilder private var icon: some View {
        switch target {
        case .messages:
            Image(systemName: "message.fill")
                .font(.system(size: 34, weight: .medium))
                .foregroundStyle(LinearGradient(colors: [Color(hex: 0x5DE06B), Color(hex: 0x22BE3C)],
                                                startPoint: .top, endPoint: .bottom))
        case .instagram:
            Image("LogoInstagram").resizable().interpolation(.high).frame(width: 38, height: 38)
        case .facebook:
            Image("LogoFacebook").resizable().interpolation(.high).frame(width: 40, height: 40)
        case .more:
            Image(systemName: "ellipsis")
                .font(.system(size: 21, weight: .black))
                .foregroundStyle(Theme.ink)
                .frame(width: 38, height: 38)
                .background(Circle().fill(Color(hex: 0xF3EEE7)))
        }
    }
}
