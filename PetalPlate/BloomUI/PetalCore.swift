import Combine
import Foundation
import SwiftUI

enum PetalPigment {
    static let linen = Color(red: 0.969, green: 0.953, blue: 0.933)
    static let ceramic = Color.white
    static let moss = Color(red: 0.239, green: 0.420, blue: 0.353)
    static let blush = Color(red: 0.910, green: 0.706, blue: 0.722)
    static let leaf = Color(red: 0.486, green: 0.604, blue: 0.416)
    static let soil = Color(red: 0.173, green: 0.200, blue: 0.180)
    static let mist = Color(red: 0.420, green: 0.451, blue: 0.431)
}

enum SoftMeal: String, Codable, CaseIterable, Identifiable {
    case morning, midday, evening, nibble
    var id: String { rawValue }
    var whisper: String {
        switch self {
        case .morning: "Morning plate"
        case .midday: "Midday plate"
        case .evening: "Evening plate"
        case .nibble: "Little nibble"
        }
    }
    var art: String {
        switch self {
        case .morning: "BowlDawn"
        case .midday: "BowlNoon"
        case .evening: "BowlDusk"
        case .nibble: "BowlDawn"
        }
    }
    static var planned: [SoftMeal] { [.morning, .midday, .evening] }
}

struct GroveCard: Codable, Hashable, Identifiable {
    var id: String { code }
    var code: String
    var name: String
    var house: String
    var kcal100: Double
    var protein100: Double
    var carbs100: Double
    var fat100: Double
    var fiber100: Double
    var sugar100: Double
    var salt100: Double
    var photo: String
    func portion(_ g: Double) -> (Double, Double, Double, Double) {
        let k = g / 100
        return (kcal100 * k, protein100 * k, carbs100 * k, fat100 * k)
    }
}

struct NourishBite: Codable, Identifiable, Hashable {
    var id: UUID
    var dayTag: String
    var meal: SoftMeal
    var name: String
    var kcal: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var grams: Double
    var code: String
}

struct HorizonPlan: Codable, Identifiable, Hashable {
    var id: UUID
    var dayTag: String
    var meal: SoftMeal
    var name: String
    var kcal: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var grams: Double
    var code: String
}

struct PetalWish: Codable, Identifiable, Hashable {
    var id: UUID
    var card: GroveCard
}

struct BloomGoals: Codable, Hashable {
    var kcal: Double
    var protein: Double
    var carbs: Double
    var fat: Double
}

enum DayTag {
    static func make(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB")
        f.dateFormat = "dd-MM-yyyy"
        return f.string(from: d)
    }
    static func date(_ t: String) -> Date {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB")
        f.dateFormat = "dd-MM-yyyy"
        return f.date(from: t) ?? Date()
    }
    static func pretty(_ t: String) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US")
        f.setLocalizedDateFormatFromTemplate("MMMEd")
        return f.string(from: date(t))
    }
}

private struct CacheBlob: Codable {
    var bites: [NourishBite]
    var plans: [HorizonPlan]
    var wishes: [PetalWish]
}

@MainActor
final class PlateSession: ObservableObject {
    @Published var bites: [NourishBite] = []
    @Published var plans: [HorizonPlan] = []
    @Published var wishes: [PetalWish] = []
    @Published var goals = BloomGoals(kcal: 1900, protein: 85, carbs: 210, fat: 62)
    @Published var welcomeDone = UserDefaults.standard.bool(forKey: "petal.welcome")
    @Published var island: IslandPad = .bloom
    @Published var path: [PetalLeaf] = []
    @Published var seedDay = Date()
    @Published var seedMeal: SoftMeal = .midday
    let pulse = PassthroughSubject<Void, Never>()
    private var bag = Set<AnyCancellable>()
    private let file: URL

    init() {
        file = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("petal_cache.json")
        if let data = UserDefaults.standard.data(forKey: "petal.goals"),
           let g = try? JSONDecoder().decode(BloomGoals.self, from: data) {
            goals = g
        }
        reload()
        plantSimulatorGarden()
        pulse
            .debounce(for: .milliseconds(80), scheduler: RunLoop.main)
            .sink { [weak self] in self?.persist() }
            .store(in: &bag)
    }

    func finishWelcome() {
        welcomeDone = true
        UserDefaults.standard.set(true, forKey: "petal.welcome")
    }

    func log(_ card: GroveCard, grams: Double, meal: SoftMeal, day: Date) {
        let p = card.portion(grams)
        bites.insert(NourishBite(id: UUID(), dayTag: DayTag.make(day), meal: meal, name: card.name, kcal: p.0, protein: p.1, carbs: p.2, fat: p.3, grams: grams, code: card.code), at: 0)
        pulse.send()
    }

    func plan(_ card: GroveCard, grams: Double, meal: SoftMeal, day: Date) {
        let m = meal == .nibble ? SoftMeal.evening : meal
        let p = card.portion(grams)
        plans.append(HorizonPlan(id: UUID(), dayTag: DayTag.make(day), meal: m, name: card.name, kcal: p.0, protein: p.1, carbs: p.2, fat: p.3, grams: grams, code: card.code))
        pulse.send()
    }

    func wish(_ card: GroveCard) {
        guard !wishes.contains(where: { $0.card.code == card.code }) else { return }
        wishes.insert(PetalWish(id: UUID(), card: card), at: 0)
        pulse.send()
    }

    func dropBite(_ id: UUID) { bites.removeAll { $0.id == id }; pulse.send() }
    func dropPlan(_ id: UUID) { plans.removeAll { $0.id == id }; pulse.send() }
    func dropWish(_ id: UUID) { wishes.removeAll { $0.id == id }; pulse.send() }

    func persistGoals() {
        if let data = try? JSONEncoder().encode(goals) {
            UserDefaults.standard.set(data, forKey: "petal.goals")
        }
    }

    func totals(_ tag: String) -> (Double, Double, Double, Double) {
        let rows = bites.filter { $0.dayTag == tag }
        return (rows.reduce(0) { $0 + $1.kcal }, rows.reduce(0) { $0 + $1.protein }, rows.reduce(0) { $0 + $1.carbs }, rows.reduce(0) { $0 + $1.fat })
    }

    private func reload() {
        guard let data = try? Data(contentsOf: file), let blob = try? JSONDecoder().decode(CacheBlob.self, from: data) else { return }
        bites = blob.bites
        plans = blob.plans
        wishes = blob.wishes
    }

    private func persist() {
        let blob = CacheBlob(bites: bites, plans: plans, wishes: wishes)
        if let data = try? JSONEncoder().encode(blob) { try? data.write(to: file, options: .atomic) }
    }

    private func plantSimulatorGarden() {
        #if targetEnvironment(simulator)
        guard !UserDefaults.standard.bool(forKey: "petal.demo.v2") else { return }
        bites = []
        plans = []
        wishes = []
        let cal = Calendar.current
        let today = Date()
        let yesterday = cal.date(byAdding: .day, value: -1, to: today) ?? today
        let tomorrow = cal.date(byAdding: .day, value: 1, to: today) ?? today
        let later = cal.date(byAdding: .day, value: 2, to: today) ?? today

        func card(_ code: String, _ name: String, _ house: String, _ art: String, _ kcal: Double, _ p: Double, _ c: Double, _ f: Double) -> GroveCard {
            GroveCard(code: code, name: name, house: house, kcal100: kcal, protein100: p, carbs100: c, fat100: f, fiber100: 3, sugar100: 5, salt100: 0.2, photo: art)
        }

        log(card("oat-bowl", "Warm oat bowl", "Petal Mill", "BowlOats", 360, 11, 58, 8), grams: 220, meal: .morning, day: today)
        log(card("garden-salad", "Garden salad", "Soft Leaf", "BowlSalad", 280, 9, 22, 16), grams: 250, meal: .midday, day: today)
        log(card("ginger-broth", "Ginger broth", "Clay Pot", "BowlBroth", 190, 8, 18, 6), grams: 320, meal: .evening, day: today)
        log(card("plum", "Ripe plum", "Orchard", "BowlYogurt", 70, 1, 18, 0), grams: 90, meal: .nibble, day: today)
        log(card("yogurt", "Blush yogurt", "Dairy Meadow", "BowlYogurt", 130, 9, 14, 4), grams: 150, meal: .morning, day: yesterday)

        plan(card("rice-bowl", "Quiet rice bowl", "Clay Pot", "BowlRice", 420, 14, 68, 8), grams: 280, meal: .midday, day: tomorrow)
        plan(card("egg-toast", "Soft egg toast", "Petal Mill", "BowlOats", 310, 16, 28, 14), grams: 140, meal: .morning, day: tomorrow)
        plan(card("steam-greens", "Steamed greens", "Soft Leaf", "BowlSalad", 160, 6, 12, 8), grams: 180, meal: .evening, day: later)

        PetalShelf.stock.prefix(6).forEach { wish($0) }
        persist()
        UserDefaults.standard.set(true, forKey: "petal.demo.v2")
        #endif
    }
}

enum IslandPad: String, CaseIterable, Identifiable {
    case bloom, journal, horizon, wish
    var id: String { rawValue }
    var label: String {
        switch self {
        case .bloom: "Bloom"
        case .journal: "Bites"
        case .horizon: "Plan"
        case .wish: "Wish"
        }
    }
    var symbol: String {
        switch self {
        case .bloom: "leaf.fill"
        case .journal: "book.fill"
        case .horizon: "sun.max.fill"
        case .wish: "heart.fill"
        }
    }
}

enum PetalLeaf: Hashable {
    case card(GroveCard)
    case wish(UUID)
    case day(String)
    case grove
    case lens
    case hush
    case place(GroveCard)
}
