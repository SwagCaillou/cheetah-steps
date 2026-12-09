# Cheetah Steps (v1)

A SwiftUI step and run tracker starring **Pip** the cheetah. Pip starts out grey and fills with color as you get closer to your daily goal. All of Pip's art and every animation is drawn in code (`Pip/PipArt.swift`), with no image assets.

## Building it
- **On your iPhone, with no Mac:** follow [IPHONE_SETUP.md](IPHONE_SETUP.md). GitHub Actions builds the app and uploads it to TestFlight.
- **On a Mac:** open `CheetahSteps.xcodeproj` in Xcode 16 or newer, pick your Team under Signing & Capabilities, and run.
- Every push runs a Simulator build (`.github/workflows/build.yml`) to catch compile errors.

## What's in it
| Area | Files |
|---|---|
| Pip drawn in code: sitting, face, running gallop, fill wave, dash-across | `Pip/PipArt.swift`, `Pip/PipViews.swift` |
| Confetti, dot rings, drifting paw prints, pop-in | `Components/Effects.swift` |
| Onboarding: splash → welcome → log first steps → Apple Health + Motion → reminders → goal calculator → benefits → analyzing → paywall | `Onboarding/*` |
| Home: Pip fill, Walking/Running add, run animation on every log, live "Pip is running with you", confetti and a weekday cheer when the goal is hit, 7-day ring strip, streak, today's log | `Home/*` |
| Apple Health steps (today + 30-day history, live observer) | `Services/HealthKitManager.swift` |
| Running detection (Core Motion activity) | `Services/MotionManager.swift` |
| Daily reminder notifications | `Services/ReminderScheduler.swift` |

## Guesses to review
- **Running → steps:** a run is counted as about 1,000 steps per km (~1,600 per mile) so it can fill Pip together with walking (`StepMath`).
- **Manual logs are kept separate from Apple Health.** They are not written into Health, so a walk your phone already counted would be counted twice if you also log it by hand.
- **Goal formula:** starts at 8,000 and changes with age, activity and focus (`GoalCalculator`). This is a friendly heuristic, not medical advice.
- **Paywall is a placeholder.** It has no StoreKit and the prices are made up. Its button just finishes onboarding.
- Reminders fire at 11:00, 15:00 and 19:00.
- Requires iOS 17 or later (SwiftData, `@Observable`).
