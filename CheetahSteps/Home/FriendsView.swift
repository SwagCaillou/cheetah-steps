import SwiftUI

/// "Your friends": pick who shows up on the home screen. Locked friends are grey.
struct FriendsView: View {
    var onClose: () -> Void

    @AppStorage(Keys.selectedFriend) private var selectedRaw = Friend.pip.rawValue
    @AppStorage(Keys.terryUnlocked) private var terryUnlocked = false
    @AppStorage(Keys.terrySeen) private var terrySeen = false

    private let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    private func isUnlocked(_ friend: Friend) -> Bool {
        switch friend {
        case .pip: true
        case .terry: terryUnlocked
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button(action: onClose) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(Theme.card))
                }
                .buttonStyle(SquishStyle())
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Your friends")
                        .font(.rounded(28, .black))
                        .foregroundStyle(Theme.ink)
                    Text("Pick who runs with you on the home screen")
                        .font(.rounded(14, .semibold))
                        .foregroundStyle(Theme.ink.opacity(0.5))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.top, 14)

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(Friend.allCases) { friend in
                        card(friend)
                    }
                    ForEach(0..<2, id: \.self) { _ in
                        mysteryCard
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 40)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .simultaneousGesture(
            DragGesture(minimumDistance: 24).onEnded { value in
                if value.translation.width > 80, abs(value.translation.height) < 60 { onClose() }
            }
        )
        .task {
            // The "NEW" tag goes away after you have seen the screen for a moment.
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            if terryUnlocked { terrySeen = true }
        }
    }

    private func card(_ friend: Friend) -> some View {
        let unlocked = isUnlocked(friend)
        let selected = unlocked && selectedRaw == friend.rawValue
        return Button {
            guard unlocked else { Haptics.soft(); return }
            Haptics.tap()
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { selectedRaw = friend.rawValue }
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    if unlocked {
                        Image(friend.sittingAsset)
                            .resizable()
                            .scaledToFit()
                    } else {
                        Image(friend.sittingAsset)
                            .renderingMode(.template)
                            .resizable()
                            .scaledToFit()
                            .foregroundStyle(Theme.ink.opacity(0.14))
                    }
                }
                .frame(height: 124)
                .scaleEffect(selected ? 1.04 : 1)

                Text(friend.name)
                    .font(.rounded(19, .black))
                    .foregroundStyle(unlocked ? Theme.ink : Theme.ink.opacity(0.35))
                Text(unlocked ? friend.fullName : friend.unlockHint)
                    .font(.rounded(12, .bold))
                    .foregroundStyle(Theme.ink.opacity(unlocked ? 0.5 : 0.35))
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 32, alignment: .top)
            }
            .padding(.vertical, 16)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(selected ? Theme.sprint.opacity(0.12) : Theme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(Theme.sprint, lineWidth: selected ? 3 : 0)
            )
            .overlay(alignment: .topTrailing) {
                if !unlocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Theme.ink.opacity(0.3))
                        .padding(14)
                } else if friend == .terry && !terrySeen {
                    Text("NEW")
                        .font(.rounded(11, .black))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Theme.sprint))
                        .padding(10)
                }
            }
        }
        .buttonStyle(SquishStyle())
    }

    private var mysteryCard: some View {
        VStack(spacing: 6) {
            Text("?")
                .font(.rounded(60, .black))
                .foregroundStyle(Theme.ink.opacity(0.12))
                .frame(height: 124)
            Text("???")
                .font(.rounded(19, .black))
                .foregroundStyle(Theme.ink.opacity(0.35))
            Text("Coming soon")
                .font(.rounded(12, .bold))
                .foregroundStyle(Theme.ink.opacity(0.35))
                .frame(minHeight: 32, alignment: .top)
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Theme.card))
        .overlay(alignment: .topTrailing) {
            Image(systemName: "lock.fill")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Theme.ink.opacity(0.3))
                .padding(14)
        }
    }
}

/// "New friend!" The first time you reach a daily goal, Terry offers to join you.
struct FriendUnlockView: View {
    var friend: Friend
    /// true when the player wants the new friend on the home screen right away.
    var onChoose: (Bool) -> Void

    @State private var appeared = false
    @State private var hop = false

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ConfettiView().ignoresSafeArea().allowsHitTesting(false)

            VStack(spacing: 14) {
                Spacer()
                Text("New friend!")
                    .font(.rounded(38, .black))
                    .foregroundStyle(Theme.sprint)
                    .scaleEffect(appeared ? 1 : 0.4)
                    .opacity(appeared ? 1 : 0)

                Image(friend.sittingAsset)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 280)
                    .rotationEffect(.degrees(hop ? 3 : -3), anchor: .bottom)
                    .offset(y: hop ? -16 : 0)
                    .scaleEffect(appeared ? 1 : 0.5)
                    .padding(.top, 8)

                Text(friend.fullName)
                    .font(.rounded(28, .black))
                    .foregroundStyle(Theme.ink)
                Text("You reached your daily goal, so \(friend.name) wants to join you!")
                    .font(.rounded(16, .semibold))
                    .foregroundStyle(Theme.ink.opacity(0.55))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 36)

                Spacer()

                VStack(spacing: 12) {
                    Button { onChoose(true) } label: {
                        Text("Meet \(friend.name)").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PillButtonStyle(color: Theme.sprint))
                    Button("Maybe later") { onChoose(false) }
                        .font(.rounded(17, .bold))
                        .foregroundStyle(Theme.ink.opacity(0.55))
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 24)
            }
        }
        .onAppear {
            SoundPlayer.shared.playBoop()
            Haptics.success()
            withAnimation(.spring(response: 0.6, dampingFraction: 0.55)) { appeared = true }
            withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true).delay(0.5)) { hop = true }
        }
    }
}
