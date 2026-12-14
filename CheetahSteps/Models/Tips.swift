// Generated list of healthy tips. Art for each tip is the "Tip_<id>" image.
import SwiftUI

enum TipCategory: String, CaseIterable, Identifiable {
    case walking, running, mixitup, recover, gear, fuel, sleep, habits
    var id: String { rawValue }

    var title: String {
        switch self {
        case .walking: String(localized: "Walking")
        case .running: String(localized: "Running")
        case .mixitup: String(localized: "Mix it up")
        case .recover: String(localized: "Warm up & recover")
        case .gear: String(localized: "Gear & safety")
        case .fuel: String(localized: "Fuel & water")
        case .sleep: String(localized: "Sleep & energy")
        case .habits: String(localized: "Habits & streaks")
        }
    }

    var symbol: String {
        switch self {
        case .walking: "figure.walk"
        case .running: "figure.run"
        case .mixitup: "figure.mixed.cardio"
        case .recover: "figure.cooldown"
        case .gear: "shoe.fill"
        case .fuel: "drop.fill"
        case .sleep: "moon.stars.fill"
        case .habits: "flame.fill"
        }
    }

    var accent: Color {
        switch self {
        case .walking: Color(hex: 0xF4A63B)
        case .running: Color(hex: 0x4FAE6A)
        case .mixitup: Color(hex: 0x4C9BD9)
        case .recover: Color(hex: 0xE0699A)
        case .gear: Color(hex: 0x8C6BD1)
        case .fuel: Color(hex: 0x3FA8C9)
        case .sleep: Color(hex: 0x5B5FC7)
        case .habits: Color(hex: 0xF07A3A)
        }
    }

    var tint: Color {
        switch self {
        case .walking: Color(hex: 0xFDEBC4)
        case .running: Color(hex: 0xDDF1D8)
        case .mixitup: Color(hex: 0xD8EAF9)
        case .recover: Color(hex: 0xF9D9E3)
        case .gear: Color(hex: 0xE6DEF5)
        case .fuel: Color(hex: 0xD6EEFF)
        case .sleep: Color(hex: 0xE2E3FA)
        case .habits: Color(hex: 0xFDE0CC)
        }
    }

    var tips: [Tip] { Tip.all.filter { $0.category == self } }
}

struct Tip: Identifiable, Hashable {
    let id: String
    let category: TipCategory
    let title: String
    let body: String
    /// Where the numbers come from (study or guideline), shown under the tip.
    var source: String? = nil
    var link: String? = nil
    var art: String { "Tip_\(id)" }
    /// Title and text in the person's language (from Tips.xcstrings), English if missing.
    var shownTitle: String { Bundle.main.localizedString(forKey: "\(id).title", value: title, table: "Tips") }
    var shownBody: String { Bundle.main.localizedString(forKey: "\(id).body", value: body, table: "Tips") }
    var sourceURL: URL? { link.flatMap(URL.init(string:)) }

    static let all: [Tip] = [
        Tip(id: "walk_long_way", category: .walking, title: "Find your step sweet spot", body: "A 2022 analysis of 15 studies found the benefits of daily steps leveled off at about 8,000 to 10,000 steps for adults under 60, and 6,000 to 8,000 for adults 60 and up. Parking farther away or getting off one stop early helps close the gap.", source: "Paluch et al., The Lancet Public Health (2022)", link: "https://www.umass.edu/news/article/meta-analysis-15-studies-reports-new-findings-how-many-daily-walking-steps-needed/"),
        Tip(id: "walk_and_talk", category: .walking, title: "Walk while you talk", body: "Phone calls are free steps. A brisk walk is about 100 steps a minute, so a 20-minute call on your feet can add up to roughly 2,000 steps.", source: "Tudor-Locke et al., UMass Amherst (2018)", link: "https://www.umass.edu/news/article/walking-health-benefits-just-got-easier"),
        Tip(id: "walk_after_meals", category: .walking, title: "Walk within an hour of eating", body: "A 2022 review found that even 2 to 5 minutes of light walking after a meal helped blood sugar rise and fall more gently than sitting. Blood sugar tends to peak 60 to 90 minutes after eating, so move before then.", source: "Buffey et al., Sports Medicine (2022)", link: "https://www.ksl.com/article/news/utah/health/just-2-minutes-of-walking-after-eating-can-help-blood-sugar-study-says/50468671"),
        Tip(id: "walk_stairs", category: .walking, title: "Snack on stairs", body: "In a McMaster University study, people who briskly climbed 3 flights of stairs, 3 times a day, 3 days a week, were fitter after 6 weeks. Short bursts spread through your day really count.", source: "Jenkins et al., McMaster University (2019)", link: "https://news.mcmaster.ca/exercise-snacks-make-fitness-easier-researchers-find-short-bouts-of-stairclimbing-throughout-the-day-can-boost-health/"),
        Tip(id: "walk_buddy", category: .walking, title: "Bring a buddy", body: "Dog owners walk about 22 minutes more per day than people without dogs, a 2017 study found. A standing walk with a friend works the same way: someone is counting on you to show up.", source: "Dall et al., BMC Public Health (2017)", link: "https://www.npr.org/sections/health-shots/2017/06/12/532625213/dog-owners-walk-22-minutes-more-per-day-and-yes-it-counts-as-exercise"),
        Tip(id: "walk_stand_hourly", category: .walking, title: "Move every 30 minutes", body: "In a Columbia University study, 5 minutes of walking for every 30 minutes of sitting cut blood sugar spikes after big meals by 58% and improved mood. Breaks only once an hour didn't give the same results.", source: "Diaz et al., Columbia University (2023)", link: "https://www.cuimc.columbia.edu/node/25711"),
        Tip(id: "walk_explore", category: .walking, title: "Get 2 hours of nature a week", body: "People who spent at least 120 minutes a week in nature were more likely to report good health and wellbeing. One long walk or several short ones both count.", source: "White et al., Scientific Reports (2019)", link: "https://www.sciencedaily.com/releases/2019/06/190613095227.htm"),
        Tip(id: "run_walk_intervals", category: .running, title: "Start with run-walk", body: "The NHS Couch to 5K plan begins with 1 minute of running and 90 seconds of walking, repeated 8 times, 3 days a week. Over 9 weeks the running parts grow until you can run for 30 minutes.", source: "NHS Couch to 5K", link: "https://www.nhs.uk/better-health/get-active/get-running-with-couch-to-5k/couch-to-5k-running-plan"),
        Tip(id: "run_talk_test", category: .running, title: "Use the talk test", body: "If you can talk but not sing, you're at a moderate pace. If you can only say a few words before taking a breath, that's vigorous. Most of your runs should feel like the talking kind.", source: "CDC", link: "https://www.cdc.gov/physical-activity-basics/measuring/index.html"),
        Tip(id: "run_ten_percent", category: .running, title: "Skip the big jumps", body: "Research doesn't back the popular 10% rule. But injured runners had often run far more than usual in the week before they got hurt. Build your distance up gradually and avoid sudden one-week leaps.", source: "Damsted et al., Int. Journal of Sports Physical Therapy (2018)", link: "https://pmc.ncbi.nlm.nih.gov/articles/PMC6253751"),
        Tip(id: "run_short_steps", category: .running, title: "Take quicker, shorter steps", body: "Running at the same speed with a 5 to 10% higher step rate cut the load on the knees by about 20 to 34% in a University of Wisconsin study. Count your steps for 1 minute, then try adding a few more.", source: "Heiderscheit et al., Medicine & Science in Sports & Exercise (2011)", link: "https://pmc.ncbi.nlm.nih.gov/articles/PMC3022995"),
        Tip(id: "run_relax_shoulders", category: .running, title: "Relax your shoulders", body: "Tension creeps up as you tire. Every 10 minutes, drop your shoulders, loosen your hands as if you're holding a chip without breaking it, and swing your arms forward and back, not across your body."),
        Tip(id: "run_stretch", category: .running, title: "Stretch and flex", body: "After walking or running, hold each stretch for 10 to 30 seconds at the point of mild tightness, never pain. The American College of Sports Medicine says stretching 2 to 3 days a week helps, and daily is best.", source: "American College of Sports Medicine", link: "https://www.acsm.org/blog-detail/acsm-certified-blog/2021/03/18/stretching-and-flexibility-guidelines-update"),
        Tip(id: "run_listen_body", category: .running, title: "Know good pain from bad", body: "Normal soreness feels dull and fades within a day or two. Sharp pain, pain that changes how you move, or pain that gets worse as you go is your signal to stop and get it checked."),
        Tip(id: "mix_cross_train", category: .mixitup, title: "Add 2 strength days", body: "The CDC recommends 150 minutes of moderate activity a week plus muscle strengthening on at least 2 days. Squats, lunges, push-ups against a wall or carrying groceries upstairs all count.", source: "CDC", link: "https://www.cdc.gov/physical-activity-basics/guidelines/adults.html"),
        Tip(id: "mix_bike_seat", category: .mixitup, title: "Set your saddle height", body: "With the pedal at its lowest point, your knee should bend about 25 to 35 degrees. Quick check: with your heel on the pedal at the bottom, your leg should be almost straight without your hips rocking.", source: "Cycling Weekly bike-fit guide", link: "https://cyclingweekly.com/fitness/bike-fit/set-saddle-height-how-to-25379"),
        Tip(id: "mix_swim_breathe", category: .mixitup, title: "Breathe out underwater", body: "Blow bubbles out slowly through your nose or mouth while your face is in the water. When you turn to breathe, your lungs are already empty, so a quick breath in is all you need."),
        Tip(id: "mix_dance_break", category: .mixitup, title: "Have a dance break", body: "Two or three upbeat songs make about 10 minutes of movement. If you can talk but not sing while you dance, it counts as moderate activity toward your 150 minutes a week.", source: "CDC", link: "https://www.cdc.gov/physical-activity-basics/measuring/index.html"),
        Tip(id: "mix_try_new", category: .mixitup, title: "Go vigorous to save time", body: "Swimming laps, cycling faster than 10 mph and jumping rope are vigorous. The CDC counts 75 vigorous minutes a week the same as 150 moderate ones, so each minute counts about double.", source: "CDC", link: "https://www.cdc.gov/physical-activity-basics/guidelines/adults.html"),
        Tip(id: "mix_low_impact", category: .mixitup, title: "Low impact days", body: "Recreational swimming and cycling under 10 mph count as moderate activity and are gentle on your joints. They're a smart swap on days your legs feel heavy.", source: "CDC", link: "https://www.cdc.gov/physical-activity-basics/measuring/index.html"),
        Tip(id: "mix_weekend", category: .mixitup, title: "Plan a weekend outing", body: "Put one active outing on the calendar each weekend, like a bike ride to a cafe or a hike. Two hours outside also covers the 120 minutes of nature a week linked to better wellbeing.", source: "White et al., Scientific Reports (2019)", link: "https://www.sciencedaily.com/releases/2019/06/190613095227.htm"),
        Tip(id: "rec_warm_up", category: .recover, title: "Warm up for 5 minutes", body: "The NHS Couch to 5K plan starts every session with a 5-minute brisk walk. Easing in raises your heart rate gradually, so the first minutes of running feel easier.", source: "NHS Couch to 5K", link: "https://www.nhs.uk/better-health/get-active/get-running-with-couch-to-5k/couch-to-5k-running-plan"),
        Tip(id: "rec_cool_down", category: .recover, title: "Cool down to catch your breath", body: "A research review found cool-downs don't prevent soreness or injury. But a few minutes of easy walking helps your heart rate and breathing settle faster, and most people say it feels better.", source: "Van Hooren & Peake, Sports Medicine (2018)", link: "https://pmc.ncbi.nlm.nih.gov/articles/PMC5999142"),
        Tip(id: "rec_calf_stretch", category: .recover, title: "Stretch your calves", body: "Put your hands on a wall, step one foot back, keep that heel down and lean in until you feel mild tightness. Hold for 10 to 30 seconds on each side.", source: "American College of Sports Medicine", link: "https://www.acsm.org/blog-detail/acsm-certified-blog/2021/03/18/stretching-and-flexibility-guidelines-update"),
        Tip(id: "rec_rest_days", category: .recover, title: "Plan your rest days", body: "Couch to 5K has you run 3 days a week with a rest day between runs. It's a good pattern for any hard workout. On rest days, an easy walk still keeps your streak going.", source: "NHS Couch to 5K", link: "https://www.nhs.uk/better-health/get-active/get-running-with-couch-to-5k/couch-to-5k-running-plan"),
        Tip(id: "rec_foot_care", category: .recover, title: "Stop blisters early", body: "Check your feet after long walks and cover any hot spots before they turn into blisters. Moisture-wicking socks and a thumb's width of room at the toes help prevent rubbing."),
        Tip(id: "rec_roll", category: .recover, title: "Foam roll for soreness", body: "A 2019 analysis of 21 studies found foam rolling after exercise slightly eased muscle soreness, and rolling before exercise gave a small boost in flexibility. Think of it as a nice extra, not a must.", source: "Wiewelhove et al., Frontiers in Physiology (2019)", link: "https://pmc.ncbi.nlm.nih.gov/articles/PMC6465761"),
        Tip(id: "rec_mobility", category: .recover, title: "Loosen up in 2 minutes", body: "After sitting for a while, do 10 slow circles with each ankle, your hips and your shoulders. It takes about 2 minutes and makes a great start to any walk."),
        Tip(id: "gear_shoes", category: .gear, title: "Know when to swap shoes", body: "Many experts suggest replacing running shoes every 300 to 500 miles (500 to 800 km), or about every 3 to 12 months. Flat cushioning, smooth tread or new aches are signs it's time.", source: "Nike running guide", link: "https://www.nike.com/a/how-often-to-replace-running-shoes"),
        Tip(id: "gear_be_seen", category: .gear, title: "Light up your ankles", body: "Reflective strips on your ankles and wrists let drivers recognize you from about 50 meters at night, versus about 15 meters with a single reflective patch on your chest. Moving joints catch the eye.", source: "Monitor on Psychology, American Psychological Association (2007)", link: "https://www.apa.org/monitor/oct07/illuminating"),
        Tip(id: "gear_layers", category: .gear, title: "Dress for warmer weather", body: "Dress as if it's 10 to 20°F (5 to 10°C) warmer than it is: about 10° warmer for a walk, closer to 20° for a run. You'll heat up within minutes. Pick layers you can unzip or tie around your waist."),
        Tip(id: "gear_sun", category: .gear, title: "Be sun smart", body: "Use broad-spectrum SPF 30 or higher and reapply every 2 hours or after sweating. The sun is strongest from 10 a.m. to 2 p.m., so walk earlier or later when you can.", source: "American Academy of Dermatology", link: "https://www.aad.org/public/everyday-care/sun-protection/shade-clothing-sunscreen/practice-safe-sun"),
        Tip(id: "gear_aware", category: .gear, title: "Keep one ear free", body: "Keep the volume low or wear one earbud so you can hear cars, bikes and people. After dark, choose well-lit routes you know."),
        Tip(id: "gear_socks", category: .gear, title: "Skip cotton socks", body: "Choose synthetic or merino wool socks that pull sweat away from your skin. Cotton holds moisture, and damp skin blisters more easily."),
        Tip(id: "gear_weather", category: .gear, title: "Plan for the weather", body: "On hot days, move your walk to the early morning or evening. On icy days, take short, flat-footed steps, or swap in an indoor activity."),
        Tip(id: "fuel_sip", category: .fuel, title: "Let thirst guide you", body: "The National Academies say most people get enough water by letting thirst guide them. Total water from drinks and food averages about 2.7 liters a day for women and 3.7 liters for men, and about 20% of it comes from food.", source: "National Academies of Sciences (2004)", link: "https://www.nationalacademies.org/news/report-sets-dietary-intake-levels-for-water-salt-and-potassium-to-maintain-health-and-reduce-chronic-disease-risk"),
        Tip(id: "fuel_before_walk", category: .fuel, title: "Drink before you go", body: "Have a glass of water before a long walk or run, and bring some if you'll be out for more than an hour or it's hot."),
        Tip(id: "fuel_snack", category: .fuel, title: "Snack with a purpose", body: "For a walk or run longer than an hour, a small carb snack about an hour before, like a banana or a slice of toast, gives you steady energy."),
        Tip(id: "fuel_colors", category: .fuel, title: "Fill half your plate with plants", body: "The USDA's MyPlate guide suggests filling half your plate with fruits and vegetables, then splitting the rest between grains and protein.", source: "USDA MyPlate", link: "https://www.canr.msu.edu/resources/myplate-nutrition-basics"),
        Tip(id: "fuel_after", category: .fuel, title: "Spread out your protein", body: "Sports nutrition research suggests about 20 to 40 grams of protein per meal, spaced every 3 to 4 hours. Your total for the day matters more than eating it right after a workout.", source: "Jäger et al., Journal of the ISSN (2017)", link: "https://pmc.ncbi.nlm.nih.gov/articles/PMC5477153"),
        Tip(id: "fuel_pee", category: .fuel, title: "Check your color", body: "When you pee, pale yellow usually means you're drinking enough. Dark yellow is a cue to drink a bit more through the day."),
        Tip(id: "fuel_fruit_water", category: .fuel, title: "Make water tasty", body: "Add slices of lemon, cucumber, berries or mint to your water. A little flavor can make it easier to drink more."),
        Tip(id: "sleep_schedule", category: .sleep, title: "Get 7 or more hours", body: "Sleep experts recommend that adults regularly sleep 7 or more hours a night. Pick your wake-up time, then count back about 7.5 hours to set your bedtime.", source: "AASM & Sleep Research Society (2015)", link: "https://aasm.org/aasm-and-srs-publish-new-sleep-duration-consensus-statement/"),
        Tip(id: "sleep_screens", category: .sleep, title: "Keep screens out of bed", body: "In a study of 45,000 students, each extra hour of screen time after getting into bed was linked to 59% higher odds of insomnia symptoms and 24 minutes less sleep. Charge your phone across the room.", source: "Hjetland et al., Frontiers in Psychiatry (2025)", link: "https://www.frontiersin.org/news/2025/03/31/hours-screen-use-after-bed-increases-insomnia-risk-frontiers-psychiatry"),
        Tip(id: "sleep_morning_light", category: .sleep, title: "Catch morning sun", body: "In a study of 1,762 adults, each extra 30 minutes of sunlight before 10 a.m. was linked to a sleep schedule about 23 minutes earlier and better sleep quality. A morning walk does both jobs.", source: "BMC Public Health study", link: "https://www.psypost.org/morning-sunlight-shifts-sleep-cycles-earlier-and-boosts-quality/"),
        Tip(id: "sleep_cool_room", category: .sleep, title: "Keep your room around 65°F", body: "The Sleep Foundation suggests a bedroom between 65 and 68°F (about 18 to 20°C), with about 65°F (18°C) as the sweet spot. Keep it dark and quiet too.", source: "Sleep Foundation", link: "https://www.sleepfoundation.org/bedroom-environment/best-temperature-for-sleep"),
        Tip(id: "sleep_caffeine", category: .sleep, title: "Stop caffeine 6 hours before bed", body: "In a sleep study, 400 mg of caffeine (about 2 to 3 cups of coffee) taken 6 hours before bed cut sleep by more than an hour, and people didn't notice.", source: "Drake et al., Journal of Clinical Sleep Medicine (2013)", link: "https://aasm.org/late-afternoon-and-early-evening-caffeine-can-disrupt-sleep/"),
        Tip(id: "sleep_nap", category: .sleep, title: "Nap 20 minutes, before 3 p.m.", body: "A 20-minute nap gives a boost without the grogginess. Finish naps at least 8 hours before bedtime, which for most people means before 3 p.m.", source: "Sleep Foundation", link: "https://www.sleepfoundation.org/how-sleep-works/napping"),
        Tip(id: "sleep_wind_down", category: .sleep, title: "Wind down gently", body: "A slow 10-minute evening walk or a few stretches can help you relax. If hard workouts keep you up, move them earlier in the day."),
        Tip(id: "hab_small_goal", category: .habits, title: "Set a step goal", body: "People who used a step counter walked about 2,000 to 2,500 more steps a day in a Stanford review, and having a step goal was a key reason why. That's exactly what Pip is for.", source: "Bravata et al., JAMA (2007)", link: "https://med.stanford.edu/news/all-news/2007/11/pedometers-help-people-count-steps-to-get-healthy.html"),
        Tip(id: "hab_stack", category: .habits, title: "Make an if-then plan", body: "Write it as \"If it's after my morning coffee, then I'll walk for 10 minutes.\" Across 94 studies, if-then plans like this had a medium-to-large effect on reaching goals.", source: "Gollwitzer & Sheeran (2006)", link: "https://cancercontrol.cancer.gov/brp/research/constructs/implementation-intentions"),
        Tip(id: "hab_schedule", category: .habits, title: "Name the time and place", body: "Block a set time and place for your walk, like a meeting. Deciding when and where ahead of time is the heart of an if-then plan, one of the best-tested habit tricks.", source: "Gollwitzer & Sheeran (2006)", link: "https://cancercontrol.cancer.gov/brp/research/constructs/implementation-intentions"),
        Tip(id: "hab_miss_once", category: .habits, title: "Missing one day is okay", body: "A UCL study found new habits took 66 days on average to become automatic, and missing a single day didn't set people back. Just don't let one miss turn into a long break.", source: "Lally et al., European Journal of Social Psychology (2010)", link: "https://www.ucl.ac.uk/news/2009/aug/how-long-does-it-take-form-habit"),
        Tip(id: "hab_shoes_ready", category: .habits, title: "Make starting easy", body: "Leave your shoes by the door and your gear in one spot. Every small step you remove between you and the door makes going more likely."),
        Tip(id: "hab_celebrate", category: .habits, title: "Celebrate wins", body: "Hit your goal? Take a moment to enjoy it. Little celebrations make you want to do it again tomorrow."),
        Tip(id: "hab_track", category: .habits, title: "Think in weeks", body: "The CDC goal is 150 minutes of moderate activity a week. That's 30 minutes on 5 days, or about 22 minutes a day. Check your weekly chart to see how close you are.", source: "CDC", link: "https://www.cdc.gov/physical-activity-basics/guidelines/adults.html"),
    ]
}

extension Tip {
    /// Tips in round-robin order across categories, so neighbours are always from different categories.
    static let rotation: [Tip] = {
        let lists = TipCategory.allCases.map(\.tips)
        let longest = lists.map(\.count).max() ?? 0
        return (0..<longest).flatMap { i in lists.compactMap { i < $0.count ? $0[i] : nil } }
    }()

    /// Three tips for the given day. Same all day, new ones after midnight,
    /// and every tip shows up once before any repeats.
    static func daily(for date: Date = .now, calendar: Calendar = .current) -> [Tip] {
        let ref = calendar.date(from: DateComponents(year: 2026, month: 1, day: 1)) ?? .distantPast
        let day = calendar.dateComponents([.day], from: calendar.startOfDay(for: ref),
                                          to: calendar.startOfDay(for: date)).day ?? 0
        let n = rotation.count
        return (0..<3).map { rotation[(((day * 3 + $0) % n) + n) % n] }
    }
}

/// Which tips the user has opened, stored as a comma list in AppStorage.
struct ReadTips {
    var raw: String
    var ids: Set<String> { Set(raw.split(separator: ",").map(String.init)) }
    func contains(_ tip: Tip) -> Bool { ids.contains(tip.id) }
    func count(in category: TipCategory) -> Int { category.tips.filter(contains).count }
    func adding(_ tip: Tip) -> String {
        var set = ids
        set.insert(tip.id)
        return set.sorted().joined(separator: ",")
    }
}
