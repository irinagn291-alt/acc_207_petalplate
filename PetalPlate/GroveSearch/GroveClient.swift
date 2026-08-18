import Combine
import Foundation
import SwiftUI

enum PetalShelf {
    static let stock: [GroveCard] = [
        card("rose-tea", "Rose tea tins", "Whisper", "BowlTea", 1, 0, 0, 0),
        card("almond-butter", "Almond butter", "Grove", "BowlButter", 610, 21, 18, 54),
        card("oat-cookies", "Oat cookies", "Petal Mill", "BowlCookies", 450, 7, 62, 18),
        card("oat-bowl", "Warm oat bowl", "Petal Mill", "BowlOats", 360, 11, 58, 8),
        card("garden-salad", "Garden salad", "Soft Leaf", "BowlSalad", 280, 9, 22, 16),
        card("ginger-broth", "Ginger broth", "Clay Pot", "BowlBroth", 190, 8, 18, 6),
        card("yogurt", "Blush yogurt", "Dairy Meadow", "BowlYogurt", 130, 9, 14, 4),
        card("rice-bowl", "Quiet rice bowl", "Clay Pot", "BowlRice", 420, 14, 68, 8)
    ]

    static func match(_ q: String) -> [GroveCard] {
        let n = q.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !n.isEmpty else { return stock }
        return stock.filter { $0.name.lowercased().contains(n) || $0.code.lowercased().contains(n) }
    }

    private static func card(_ code: String, _ name: String, _ house: String, _ art: String, _ kcal: Double, _ p: Double, _ c: Double, _ f: Double) -> GroveCard {
        GroveCard(code: code, name: name, house: house, kcal100: kcal, protein100: p, carbs100: c, fat100: f, fiber100: 3, sugar100: 5, salt100: 0.2, photo: art)
    }
}

enum GroveMiss: Error {
    case quiet
    case wilted
}

final class GroveClient: @unchecked Sendable {
    static let shared = GroveClient()
    private let session: URLSession
    private init() {
        let c = URLSessionConfiguration.default
        c.timeoutIntervalForRequest = 22
        c.httpAdditionalHeaders = ["User-Agent": "PetalPlate/1.0 (nourish; iOS)"]
        session = URLSession(configuration: c)
    }

    func grove(named q: String) async throws -> [GroveCard] {
        var c = URLComponents(string: "https://world.openfoodfacts.org/cgi/search.pl")
        c?.queryItems = [
            .init(name: "search_terms", value: q),
            .init(name: "json", value: "1"),
            .init(name: "page_size", value: "18")
        ]
        guard let url = c?.url else { throw GroveMiss.quiet }
        let map = try open(await bloom(url))
        let rows = map["products"] as? [[String: Any]] ?? []
        return rows.compactMap(Self.press)
    }

    func grove(code raw: String) async throws -> GroveCard {
        let codes = pips(in: raw)
        guard !codes.isEmpty else { throw GroveMiss.wilted }
        var last: Error = GroveMiss.wilted
        for code in codes {
            guard let url = URL(string: "https://world.openfoodfacts.org/api/v2/product/\(code).json") else { continue }
            do {
                let map = try open(await bloom(url))
                if let p = map["product"] as? [String: Any], let card = Self.press(p) { return card }
                last = GroveMiss.wilted
            } catch {
                last = error
            }
        }
        throw last
    }

    private func bloom(_ url: URL) async throws -> Data {
        try await withCheckedThrowingContinuation { cont in
            var holder: AnyCancellable?
            holder = session.dataTaskPublisher(for: url)
                .tryMap { data, resp -> Data in
                    guard (resp as? HTTPURLResponse)?.statusCode == 200 else { throw GroveMiss.quiet }
                    return data
                }
                .first()
                .sink(
                    receiveCompletion: { done in
                        if case .failure(let err) = done { cont.resume(throwing: err) }
                        _ = holder
                    },
                    receiveValue: { data in
                        cont.resume(returning: data)
                    }
                )
        }
    }

    private func open(_ data: Data) throws -> [String: Any] {
        try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
    }

    private func pips(in raw: String) -> [String] {
        var bag: [String] = raw.split { !$0.isNumber }.map(String.init).filter { (8...14).contains($0.count) }
        if let url = URL(string: raw) {
            let n = url.lastPathComponent.filter(\.isNumber)
            if (8...14).contains(n.count) { bag.insert(n, at: 0) }
        }
        for c in Array(bag) where c.count == 12 { bag.append("0" + c) }
        var seen = Set<String>()
        return bag.filter { seen.insert($0).inserted }
    }

    private static func press(_ p: [String: Any]) -> GroveCard? {
        let name = (p["product_name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !name.isEmpty else { return nil }
        let n = p["nutriments"] as? [String: Any] ?? [:]
        let kcal = drip(n["energy-kcal_100g"]) > 0 ? drip(n["energy-kcal_100g"]) : drip(n["energy_100g"]) / 4.184
        return GroveCard(
            code: (p["code"] as? String) ?? name,
            name: name,
            house: (p["brands"] as? String) ?? "",
            kcal100: kcal,
            protein100: drip(n["proteins_100g"]),
            carbs100: drip(n["carbohydrates_100g"]),
            fat100: drip(n["fat_100g"]),
            fiber100: drip(n["fiber_100g"]),
            sugar100: drip(n["sugars_100g"]),
            salt100: drip(n["salt_100g"]),
            photo: (p["image_url"] as? String) ?? ""
        )
    }

    private static func drip(_ any: Any?) -> Double {
        switch any {
        case let x as Double: return x
        case let x as Int: return Double(x)
        case let x as String: return Double(x) ?? 0
        default: return 0
        }
    }
}
