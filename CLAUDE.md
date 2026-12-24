# Cheetah Steps: notes for Claude

Claude reads this file at the start of every session. Sections marked ✏️ are yours to fill in.
Replace the example lines with your own, or delete them.

## What the app is
- An iOS step and run tracker starring **Pip**, a cute cheetah. Pip starts out grey and fills with different colors depending on the activities you do, as you get closer to your daily step goal.
- Walks are counted in steps. Runs are counted in miles or km and converted to steps for Pip (about 1,000 steps per km).
- Steps come in automatically from Apple Health. Walks, runs, cycling, swimming, and dancing can also be added manually.
- Inspired by Waterllama's flow and feel, but the design, copy and art must stay original to Cheetah Steps.

## Tech
- SwiftUI, iOS 17+, SwiftData for manual logs, `@Observable` services.
- Bundle ID: `com.shahpour.cheetahsteps` (HealthKit capability on).
- Folders: `App/` (entry, theme), `Models/`, `Services/` (HealthKit, Motion, reminders), `Pip/`, `Components/`, `Onboarding/`, `Home/`.

## How it gets built (no Mac)
- The owner works on **Windows only, in a browser**. There is no Mac and no local Xcode. Keep instructions simple and browser-based.
- GitHub Actions with the newest Xcode (Apple requires the iOS 26 SDK, and the iOS 27 SDK from April 2027). Build, Appetize and TestFlight run on Intel Macs (`macos-26-intel`), because GitHub is often out of Apple silicon ones (`macos-26`):
  - `Build`: Simulator compile check on every push. Must stay green.
  - `Appetize preview`: uploads a Simulator build to Appetize.io on every push to main.
  - `TestFlight`: run by hand. It signs automatically with the App Store Connect API key and uploads to TestFlight.
- Setup steps for people are in `IPHONE_SETUP.md`.

## ✏️ Design and feel
- Playful and wholesome, similar to waterllama app in the feel<!-- Example: "Playful and warm. Rounded fonts. Orange and gold. Lots of little bounces." -->

## ✏️ Features to build next
- Unlocking new characters. First one in mind is a turtle. After the user hits their first daily goal successfully. 
- Challenges (like a 10-day walking challenge)
- History chart/calendar page (week / month)
- New habitats/biomes to be unlocked. Possibly after certain milestones or challenges are achieved.
- Paywall and premium to be added, locking certain features/actions behind premium (potentially final step)
- Costmetic store? (For example, $0.99 for a headband to add to Pip/characters)
-->

## ✏️ Things I don't want
- I don't want terrible animations, like the weird looking Pip with stick-like movement
- I don't want Pip to fill up with a fluid-like wavy motion, it should fill up like a bar<!-- Example: "No ads. No dark mode for now." -->

## ✏️ Rules for Claude
- Ask me before changing how Pip looks.
- Explain things simply; I'm new to app development.
- Always check that the Build workflow passes after pushing.
-->

## Open guesses (please confirm or change)
- Running: 1,000 steps per km.
- Manual logs are not written to Apple Health.
- Goal calculator: starts at 8,000 steps and changes with age, activity and focus.
- Reminders at 11:00, 15:00 and 19:00.
- Premium (Dec 2026): Lifetime $17.99 (shown 60% off vs 2 years of Monthly) or $1.99/month with a 1-week free trial. Free members: walking only, tip previews, Pip only, no habitats.
- Pip's golden ticket (Dec 2026): free members see a popup every 3 to 5 days with Lifetime for about $15 instead of $17.99 (its own purchase in App Store Connect, set to $14.99). The first one comes 3 to 5 days after onboarding.
