// Generated list of healthy tips. Art for each tip is the "Tip_<id>" image.
import SwiftUI

enum TipCategory: String, CaseIterable, Identifiable {
    case walking, running, mixitup, recover, gear, fuel, sleep, habits
    var id: String { rawValue }

    var title: String {
        switch self {
        case .walking: "Walking"
        case .running: "Running"
        case .mixitup: "Mix it up"
        case .recover: "Warm up & recover"
        case .gear: "Gear & safety"
        case .fuel: "Fuel & water"
        case .sleep: "Sleep & energy"
        case .habits: "Habits & streaks"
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
    var art: String { "Tip_\(id)" }

    static let all: [Tip] = [
        Tip(id: "walk_long_way", category: .walking, title: "Take the long way", body: "Park at the far end of the lot, use the farther entrance, or get off the bus one stop early. These little detours add hundreds of steps without needing extra time in your day."),
        Tip(id: "walk_and_talk", category: .walking, title: "Walk and talk", body: "Take phone calls on your feet. Pacing around the room or down the hall during a 20-minute call can add 2,000 steps or more."),
        Tip(id: "walk_after_meals", category: .walking, title: "Stroll after meals", body: "A gentle 10 to 15 minute walk after eating feels great, helps you unwind, and is an easy habit to tie to something you already do every day."),
        Tip(id: "walk_stairs", category: .walking, title: "Pick the stairs", body: "When it's just a floor or two, take the stairs. It's quick, it raises your heart rate, and every flight counts toward your goal."),
        Tip(id: "walk_buddy", category: .walking, title: "Bring a buddy", body: "Walking with a friend, a family member or a dog makes the time fly. You're also more likely to show up when someone is waiting for you."),
        Tip(id: "walk_stand_hourly", category: .walking, title: "Move every hour", body: "Sitting for long stretches? Set a gentle reminder to stand up and walk around for a couple of minutes every hour. Small breaks add up fast."),
        Tip(id: "walk_explore", category: .walking, title: "Explore somewhere new", body: "Try a new park, trail or neighborhood. New sights make a walk feel like an adventure, and you'll often go farther without noticing."),
        Tip(id: "run_walk_intervals", category: .running, title: "Start with run-walk", body: "New to running? Mix 1 minute of easy running with 2 minutes of walking. As it gets easier, run a little longer and walk a little less."),
        Tip(id: "run_talk_test", category: .running, title: "Use the talk test", body: "Most of your runs should feel easy enough that you can still talk in short sentences. If you can't, slow down. Easy runs build your base."),
        Tip(id: "run_ten_percent", category: .running, title: "Build up slowly", body: "Increase your weekly running a little at a time rather than jumping ahead. Going too far, too soon is one of the most common reasons runners get hurt."),
        Tip(id: "run_short_steps", category: .running, title: "Light, quick steps", body: "Aim for light, quick steps that land under your body instead of long reaching strides. It feels smoother and is gentler on your knees."),
        Tip(id: "run_relax_shoulders", category: .running, title: "Relax your shoulders", body: "Check in mid-run: drop your shoulders, unclench your hands and let your arms swing loosely. Staying relaxed saves energy for the miles."),
        Tip(id: "run_easy_days", category: .running, title: "Easy days, easy pace", body: "Not every run needs to be hard. Keep most runs comfortable, and save faster efforts for once in a while. Your body gets stronger while it recovers."),
        Tip(id: "run_listen_body", category: .running, title: "Listen to your body", body: "A little tiredness is normal, but sharp or lasting pain isn't. If something hurts in a way that feels wrong, take a break and check with a professional."),
        Tip(id: "mix_cross_train", category: .mixitup, title: "Cross-train for balance", body: "Swapping a run for a ride, a swim or a dance session works different muscles and gives your joints a break, while still filling your daily goal."),
        Tip(id: "mix_bike_seat", category: .mixitup, title: "Set your bike seat height", body: "When the pedal is at the bottom, your knee should still be slightly bent. A well-set seat makes riding more comfortable and efficient."),
        Tip(id: "mix_swim_breathe", category: .mixitup, title: "Breathe out underwater", body: "When swimming, breathe out slowly while your face is in the water. Then you only need a quick breath in when you turn your head."),
        Tip(id: "mix_dance_break", category: .mixitup, title: "Have a dance break", body: "Put on two or three favorite songs and dance like nobody's watching. It's a fun mood boost and a quick burst of activity."),
        Tip(id: "mix_try_new", category: .mixitup, title: "Try something new", body: "Pick an activity you haven't done in a while: a bike ride, a swim or a dance class. Variety keeps moving fun and keeps you coming back."),
        Tip(id: "mix_low_impact", category: .mixitup, title: "Low impact days", body: "On days your legs feel heavy, choose swimming or cycling. They're easier on your joints and still keep your streak going."),
        Tip(id: "mix_weekend", category: .mixitup, title: "Weekend adventure", body: "Plan one active outing each weekend, like a bike ride to a cafe, a beach swim or a long walk somewhere scenic."),
        Tip(id: "rec_warm_up", category: .recover, title: "Warm up first", body: "Start every run or brisk walk with 5 minutes of easy walking. A gentle start gets your blood flowing and makes the rest feel smoother."),
        Tip(id: "rec_cool_down", category: .recover, title: "Cool down slowly", body: "Finish with a few minutes of easy walking instead of stopping suddenly. Let your breathing settle before you sit down."),
        Tip(id: "rec_calf_stretch", category: .recover, title: "Stretch your calves", body: "After a walk, place your hands on a wall, step one foot back and gently press the heel down. Hold for about 30 seconds on each side."),
        Tip(id: "rec_rest_days", category: .recover, title: "Rest days count", body: "Your body gets stronger while you rest, not just while you train. A lighter day now and then helps you come back feeling fresh."),
        Tip(id: "rec_foot_care", category: .recover, title: "Care for your feet", body: "Keep toenails trimmed, wear socks that keep feet dry, and check for blisters after long walks. Happy feet mean more steps."),
        Tip(id: "rec_roll", category: .recover, title: "Roll it out", body: "Rolling the bottom of your foot over a ball, or using a foam roller on your legs, can feel great after a long day on your feet."),
        Tip(id: "rec_mobility", category: .recover, title: "Loosen up daily", body: "A few minutes of gentle movement, like hip circles, shoulder rolls and ankle circles, keeps you feeling loose, especially after sitting."),
        Tip(id: "gear_shoes", category: .gear, title: "Comfy shoes matter", body: "Choose shoes that feel comfortable right away and fit with a little room at the toes. Swap them out when the cushioning feels flat."),
        Tip(id: "gear_be_seen", category: .gear, title: "Be seen after dark", body: "Walking early or late? Wear bright or reflective clothing, or a small light, so drivers and cyclists can spot you."),
        Tip(id: "gear_layers", category: .gear, title: "Dress in layers", body: "In cool weather, wear layers you can take off as you warm up. You'll heat up quickly once you get moving."),
        Tip(id: "gear_sun", category: .gear, title: "Sun smart", body: "On sunny days, wear sunscreen, a hat and sunglasses, and try walking in the early morning or evening when it's cooler."),
        Tip(id: "gear_aware", category: .gear, title: "Stay aware", body: "Keep the volume low or use one earbud so you can hear traffic and people around you. Stay on well-lit, familiar routes when it's dark."),
        Tip(id: "gear_socks", category: .gear, title: "Pick good socks", body: "Socks that wick away sweat and fit without bunching help prevent blisters. Avoid thick cotton socks for long walks or runs."),
        Tip(id: "gear_weather", category: .gear, title: "Check the weather", body: "Take a quick look at the forecast before heading out. On very hot or icy days, a shorter walk or an indoor activity is the smart choice."),
        Tip(id: "fuel_sip", category: .fuel, title: "Sip through the day", body: "Keep a water bottle where you can see it and sip regularly, rather than drinking a lot all at once."),
        Tip(id: "fuel_before_walk", category: .fuel, title: "Drink before you head out", body: "Have a glass of water before a long walk or run, and bring water if you'll be out for a while or it's warm."),
        Tip(id: "fuel_snack", category: .fuel, title: "Snack with a purpose", body: "Before a longer walk or run, a small snack like a banana or a piece of toast can give you steady energy."),
        Tip(id: "fuel_colors", category: .fuel, title: "Add color to your plate", body: "Fill part of your plate with fruit and vegetables in different colors. Variety helps you get a good mix of nutrients."),
        Tip(id: "fuel_after", category: .fuel, title: "Refuel after activity", body: "After a longer workout, have a balanced snack or meal with some protein and carbs to help your body recover."),
        Tip(id: "fuel_pee", category: .fuel, title: "Check your color", body: "When you pee, pale yellow usually means you're drinking enough. If it's dark, have some more water through the day."),
        Tip(id: "fuel_fruit_water", category: .fuel, title: "Make water tasty", body: "Add slices of lemon, cucumber, berries or mint to your water. A little flavor can make it easier to drink more."),
        Tip(id: "sleep_schedule", category: .sleep, title: "Same bedtime most nights", body: "Going to bed and waking up at similar times, even on weekends, helps you feel more rested and ready to move."),
        Tip(id: "sleep_screens", category: .sleep, title: "Dim the screens", body: "Try putting your phone away 30 minutes before bed. Read, stretch or listen to calm music instead."),
        Tip(id: "sleep_morning_light", category: .sleep, title: "Get morning light", body: "Step outside for a few minutes after you wake up. Morning daylight helps you feel alert, and it's a great time for a short walk."),
        Tip(id: "sleep_cool_room", category: .sleep, title: "Keep it cool and dark", body: "A cool, dark and quiet bedroom makes it easier to fall asleep and stay asleep."),
        Tip(id: "sleep_caffeine", category: .sleep, title: "Watch late caffeine", body: "Coffee, tea and energy drinks late in the day can make it harder to sleep. Try to enjoy them earlier."),
        Tip(id: "sleep_nap", category: .sleep, title: "Keep naps short", body: "If you nap, keep it to about 20 minutes and earlier in the day, so it doesn't get in the way of a good night's sleep."),
        Tip(id: "sleep_wind_down", category: .sleep, title: "Wind down gently", body: "A calm evening walk or a few slow stretches can help you relax and get ready for bed."),
        Tip(id: "hab_small_goal", category: .habits, title: "Start small", body: "Pick a goal you can reach most days. Hitting it often builds confidence, and you can always raise it later."),
        Tip(id: "hab_stack", category: .habits, title: "Stack your habits", body: "Attach a walk to something you already do, like after your morning coffee or right after work. Same time, same cue, easier habit."),
        Tip(id: "hab_schedule", category: .habits, title: "Put it on the calendar", body: "Block time for a walk like you would a meeting. If it's on the schedule, it's much more likely to happen."),
        Tip(id: "hab_miss_once", category: .habits, title: "Never miss twice", body: "Everyone misses a day. The key is getting back to it the next day. One missed day is a blip, not a failure."),
        Tip(id: "hab_shoes_ready", category: .habits, title: "Make it easy to start", body: "Leave your walking shoes by the door and your gear ready to go. The fewer steps to get started, the more often you'll go."),
        Tip(id: "hab_celebrate", category: .habits, title: "Celebrate wins", body: "Hit your goal? Take a moment to enjoy it. Little celebrations make you want to do it again tomorrow."),
        Tip(id: "hab_track", category: .habits, title: "Watch your progress", body: "Check your calendar and charts now and then. Seeing your progress add up is a great reminder of how far you've come."),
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
