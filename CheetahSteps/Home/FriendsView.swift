import SwiftUI

/// "Your friends": pick who shows up on the home screen, and (on the Habitats tab) where.
struct FriendsView: View {
    var stats: MilestoneStats = MilestoneStats()
    var onClose: () -> Void

    enum Tab: String, CaseIterable {
        case friends, habitats
        var title: String { self == .friends ? String(localized: "Friends") : String(localized: "Habitats") }
    }

    @AppStorage(Keys.selectedFriend) private var selectedRaw = Friend.pip.rawValue
    @AppStorage(Keys.terryUnlocked) private var terryUnlocked = false
    @AppStorage(Keys.terrySeen) private var terrySeen = false
    @AppStorage(Keys.selectedHabitat) private var habitatRaw = ""
    @AppStorage(Keys.unlockedHabitats) private var unlockedHabitatsRaw = ""
    @AppStorage(Keys.isPremium) private var isPremium = false

    @State private var tab: Tab = Demo.shot == "storeHabitats" || Demo.shot == "polishHabitats" ? .habitats : .friends
    @State private var showPaywall = false
    @State private var showShare = false
    @State private var showInvitePrompt = false
    @State private var confirmFriend: Friend?
    @Namespace private var tabNS

    private let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    private func isUnlocked(_ friend: Friend) -> Bool {
        switch friend {
        case .pip: true
        case .terry: terryUnlocked
        }
    }

    private var unlockedHabitats: Set<String> {
        Set(unlockedHabitatsRaw.split(separator: ",").map(String.init))
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button(action: onClose) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .frame(width: 40, height: 40)
                }
                .buttonStyle(SoftButtonStyle(shape: Circle()))
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Your friends")
                        .font(.rounded(28, .black))
                        .foregroundStyle(Theme.ink)
                    Text(tab == .friends ? String(localized: "Pick who runs with you on the home screen")
                                         : String(localized: "Pick where you run. Reach milestones to unlock more"))
                        .font(.rounded(14, .semibold))
                        .foregroundStyle(Theme.ink.opacity(0.5))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.top, 14)

                tabPicker
                    .padding(.horizontal, 20)
                    .padding(.top, 14)

                LazyVGrid(columns: columns, spacing: 14) {
                    if tab == .friends {
                        ForEach(Friend.allCases) { friend in
                            card(friend)
                        }
                        ForEach(0..<2, id: \.self) { _ in
                            mysteryCard
                        }
                    } else {
                        ForEach(Habitat.allCases) { habitat in
                            habitatCard(habitat)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 40)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .simultaneousGesture(
            DragGesture(minimumDistance: 24).onEnded { value in
                if value.translation.width > 80, abs(value.translation.height) < 60 { onClose() }
            }
        )
        .paywallCover(isPresented: $showPaywall)
        .shareAppSheet(isPresented: $showShare)
        .inviteJunglePrompt(isPresented: $showInvitePrompt)
        .sheet(item: $confirmFriend) { friend in
            FriendConfirmView(friend: friend) { yes in
                if yes {
                    Haptics.success()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { selectedRaw = friend.rawValue }
                }
                confirmFriend = nil
            }
            .presentationDetents([.height(440)])
            .presentationCornerRadius(34)
        }
        .task {
            // The "NEW" tag goes away after you have seen the screen for a moment.
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            if terryUnlocked { terrySeen = true }
        }
    }

    private var tabPicker: some View {
        HStack(spacing: 0) {
            ForEach(Tab.allCases, id: \.self) { t in
                Button {
                    Haptics.soft()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { tab = t }
                } label: {
                    Text(t.title)
                        .font(.rounded(15, .heavy))
                        .foregroundStyle(tab == t ? Theme.ink : Theme.ink.opacity(0.4))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .contentShape(Capsule())
                        .background {
                            if tab == t {
                                Capsule().fill(Color.white)
                                    .shadow(color: .black.opacity(0.08), radius: 4, y: 1)
                                    .matchedGeometryEffect(id: "tab", in: tabNS)
                            }
                        }
                }
                .buttonStyle(TapAreaStyle())
            }
        }
        .padding(4)
        .background(Capsule().fill(Theme.track))
        .zIndex(1)
    }

    // MARK: Friends

    private func card(_ friend: Friend) -> some View {
        let earned = isUnlocked(friend)
        // Pip is free. Other friends are earned by playing, then need Premium to use.
        let needsPremium = earned && friend != .pip && !isPremium
        let unlocked = earned && !needsPremium
        let selected = unlocked && selectedRaw == friend.rawValue
        return Button {
            if needsPremium { Haptics.soft(); showPaywall = true; return }
            guard unlocked else { Haptics.soft(); return }
            guard !selected else { Haptics.soft(); return }
            Haptics.tap()
            confirmFriend = friend    // ask before switching
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    if earned {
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
                    .foregroundStyle(earned ? Theme.ink : Theme.ink.opacity(0.35))
                Text(needsPremium ? String(localized: "Earned · Premium") : unlocked ? (selected ? String(localized: "With you now") : friend.fullName) : friend.unlockHint)
                    .font(.rounded(12, .bold))
                    .foregroundStyle(selected ? Theme.sprint : Theme.ink.opacity(unlocked ? 0.5 : 0.35))
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 32, alignment: .top)
            }
            .padding(.vertical, 16)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .softCard(fill: selected ? Theme.brandTint : .white)
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(Theme.sprint, lineWidth: selected ? 3 : 0)
            )
            .overlay(alignment: .topTrailing) {
                if needsPremium {
                    LockBadge(size: 26).padding(10)
                } else if !unlocked {
                    IconView(.lock, size: 22)
                        .opacity(0.55)
                        .padding(12)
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
        .softCard()
        .overlay(alignment: .topTrailing) {
            IconView(.lock, size: 22)
                .opacity(0.55)
                .padding(12)
        }
    }

    // MARK: Habitats

    /// A habitat as a little postcard: the picture fills the card, with its name and status on
    /// a soft dark fade at the bottom. Locked ones are grey with a lock and a progress bar.
    private func habitatCard(_ habitat: Habitat) -> some View {
        let earned = unlockedHabitats.contains(habitat.rawValue)
        // Habitats are earned with milestones, then need Premium to use (except Pond and Jungle).
        let needsPremium = earned && !isPremium && !habitat.freeToUse
        let unlocked = earned && !needsPremium
        let selected = unlocked && habitatRaw == habitat.rawValue
        let progress = min(Double(habitat.current(stats)) / Double(max(habitat.target, 1)), 1)
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
        let fade = Color(red: 0.18, green: 0.09, blue: 0.03)
        return Button {
            if needsPremium { Haptics.soft(); showPaywall = true; return }
            // The Jungle unlocks with a friend's invite, so its locked card opens the share sheet.
            if !earned, habitat.measure == .friendJoined { Haptics.tap(); showInvitePrompt = true; return }
            guard unlocked else { Haptics.soft(); return }
            Haptics.tap()
            // Tapping the chosen habitat again goes back to the plain background.
            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                habitatRaw = selected ? "" : habitat.rawValue
            }
        } label: {
            Color.clear
                .frame(height: 232)
                .overlay {
                    // The picture is taller than the card, so it must not take part in touches:
                    // its overflow used to sit on top of the tab buttons above.
                    HabitatScene(habitat: habitat, animated: false, focusY: 0.62, small: true)
                        .saturation(earned ? 1 : 0)
                        .allowsHitTesting(false)
                }
                .overlay {
                    if !earned { Color(red: 0.16, green: 0.13, blue: 0.11).opacity(0.35) }
                }
                .overlay {
                    LinearGradient(stops: [.init(color: fade.opacity(0.84), location: 0),
                                           .init(color: fade.opacity(0.5), location: 0.3),
                                           .init(color: fade.opacity(0), location: 0.6)],
                                   startPoint: .bottom, endPoint: .top)
                }
                .overlay {
                    if !earned {
                        IconView(.lock, size: 26)
                            .frame(width: 50, height: 50)
                            .background(Circle().fill(Color.white.opacity(0.92)))
                            .shadow(color: .black.opacity(0.2), radius: 6, y: 3)
                            .offset(y: -30)
                    }
                }
                .overlay(alignment: .bottomLeading) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(habitat.name)
                            .font(.rounded(18, .black))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        if needsPremium {
                            Text("Earned · Premium")
                                .font(.rounded(12, .heavy))
                        } else if unlocked {
                            Text(selected ? String(localized: "In use") : String(localized: "Unlocked"))
                                .font(.rounded(12, .heavy))
                        } else {
                            Text(habitat.milestone)
                                .font(.rounded(12, .heavy))
                                .fixedSize(horizontal: false, vertical: true)
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color.white.opacity(0.3))
                                    Capsule().fill(Color.white)
                                        .frame(width: max(geo.size.width * progress, progress > 0 ? 6 : 0))
                                }
                            }
                            .frame(height: 6)
                            .padding(.top, 4)
                            Text(habitat.progressText(stats))
                                .font(.rounded(11, .heavy))
                                .opacity(0.85)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
                    .padding(.horizontal, 13)
                    .padding(.bottom, 12)
                }
                .overlay(alignment: .topTrailing) {
                    if needsPremium {
                        LockBadge(size: 28).padding(10)
                    } else if selected {
                        IconView(.check, size: 16)
                            .foregroundStyle(.white)
                            .frame(width: 30, height: 30)
                            .background(Circle().fill(Theme.sprint))
                            .overlay(Circle().stroke(Color.white, lineWidth: 2))
                            .padding(10)
                    }
                }
                .clipShape(shape)
                .overlay(shape.strokeBorder(selected ? Theme.sprint : Color.white.opacity(0.5),
                                            lineWidth: selected ? 3 : 1))
                .shadow(color: Theme.shadow.opacity(0.14), radius: 10, y: 6)
                .contentShape(shape)
        }
        .buttonStyle(SquishStyle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

/// "Switch to Terry?" Asked before changing friends so a stray tap doesn't swap them.
struct FriendConfirmView: View {
    var friend: Friend
    var onAnswer: (Bool) -> Void

    @State private var hop = false

    var body: some View {
        VStack(spacing: 12) {
            Image(friend.sittingAsset)
                .resizable()
                .scaledToFit()
                .frame(height: 150)
                .offset(y: hop ? -8 : 0)
                .padding(.top, 28)
            Text("Choose \(friend.name)?")
                .font(.rounded(26, .black))
                .foregroundStyle(Theme.ink)
            Text("\(friend.fullName) will join you on the home screen and on your share card.")
                .font(.rounded(15, .semibold))
                .foregroundStyle(Theme.ink.opacity(0.55))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)
            Spacer(minLength: 0)
            Button { onAnswer(true) } label: {
                Text("Choose \(friend.name)").frame(maxWidth: .infinity)
            }
            .buttonStyle(PillButtonStyle(color: Theme.sprint))
            .padding(.horizontal, 28)
            Button("Not now") { onAnswer(false) }
                .font(.rounded(16, .bold))
                .foregroundStyle(Theme.ink.opacity(0.55))
                .padding(.bottom, 16)
        }
        .frame(maxWidth: .infinity)
        .background(Theme.background.ignoresSafeArea())
        .onAppear {
            withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) { hop = true }
        }
    }
}

/// "New habitat!" Shown when a milestone unlocks a habitat.
struct HabitatUnlockView: View {
    var habitat: Habitat
    /// true when the player wants it as their background right away.
    var onChoose: (Bool) -> Void

    @State private var appeared = false
    @State private var showPaywall = false
    @AppStorage(Keys.isPremium) private var isPremium = false

    var body: some View {
        ZStack {
            HabitatBackdrop(habitat: habitat)
                .scaleEffect(appeared ? 1 : 1.15)
            ConfettiView().ignoresSafeArea().allowsHitTesting(false)

            VStack(spacing: 10) {
                VStack(spacing: 6) {
                    Text("New habitat!")
                        .font(.rounded(36, .black))
                        .foregroundStyle(Theme.sprint)
                    Text(habitat.name)
                        .font(.rounded(26, .black))
                        .foregroundStyle(Theme.ink)
                    Label(habitat.milestone, systemImage: "checkmark.seal.fill")
                        .font(.rounded(15, .bold))
                        .foregroundStyle(Theme.ink.opacity(0.6))
                        .multilineTextAlignment(.center)
                }
                .padding(.vertical, 20)
                .padding(.horizontal, 22)
                .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Color.white.opacity(0.9)))
                .padding(.horizontal, 28)
                .padding(.top, 40)
                .scaleEffect(appeared ? 1 : 0.5)
                .opacity(appeared ? 1 : 0)

                Spacer()

                VStack(spacing: 12) {
                    Button {
                        // Free members still get the celebration; using the habitat opens the paywall
                        // (Pond and Jungle are free to use).
                        if isPremium || habitat.freeToUse { onChoose(true) } else { showPaywall = true }
                    } label: {
                        PremiumButtonLabel(title: String(localized: "Use \(habitat.name)"),
                                           showBadge: !isPremium && !habitat.freeToUse)
                    }
                    .buttonStyle(PillButtonStyle(color: Theme.sprint))
                    Button { onChoose(false) } label: {
                        Text("Maybe later")
                            .font(.rounded(16, .bold))
                            .foregroundStyle(Theme.ink.opacity(0.7))
                            .padding(.horizontal, 18)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(Color.white.opacity(0.85)))
                    }
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 24)
            }
        }
        .paywallCover(isPresented: $showPaywall) { onChoose(true) }
        .onAppear {
            SoundPlayer.shared.playBoop()
            Haptics.success()
            withAnimation(.spring(response: 0.7, dampingFraction: 0.7)) { appeared = true }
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
    @State private var showPaywall = false
    @AppStorage(Keys.isPremium) private var isPremium = false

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
                    Button {
                        // Free members still get the celebration; meeting the friend opens the paywall.
                        if isPremium { onChoose(true) } else { showPaywall = true }
                    } label: {
                        PremiumButtonLabel(title: String(localized: "Meet \(friend.name)"), showBadge: !isPremium)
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
        .paywallCover(isPresented: $showPaywall) { onChoose(true) }
        .onAppear {
            SoundPlayer.shared.playBoop()
            Haptics.success()
            withAnimation(.spring(response: 0.6, dampingFraction: 0.55)) { appeared = true }
            withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true).delay(0.5)) { hop = true }
        }
    }
}

/// Button text with a small orange PREMIUM tag for free members.
struct PremiumButtonLabel: View {
    var title: String
    var showBadge: Bool

    var body: some View {
        HStack(spacing: 8) {
            Text(title)
            if showBadge {
                Text("PREMIUM")
                    .font(.rounded(11, .black))
                    .foregroundStyle(Theme.sprint)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(.white))
            }
        }
        .frame(maxWidth: .infinity)
    }
}
