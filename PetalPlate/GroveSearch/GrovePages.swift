import Combine
import SwiftUI

struct GroveSearchPage: View {
    @EnvironmentObject private var session: PlateSession
    @State private var q = ""
    @State private var cards: [GroveCard] = PetalShelf.stock
    @State private var busy = false
    @State private var miss = ""

    var body: some View {
        VStack {
            HStack {
                TextField("Search the grove", text: $q)
                    .textFieldStyle(.roundedBorder)
                    .textInputAutocapitalization(.never)
                    .onChange(of: q) { next in
                        cards = PetalShelf.match(next)
                    }
                Button("Seek") { Task { await seek() } }.foregroundStyle(PetalPigment.moss).disabled(busy)
            }
            .padding()
            if busy { ProgressView() }
            else if !miss.isEmpty { Text(miss).font(.system(.footnote, design: .rounded)).foregroundStyle(PetalPigment.blush) }
            else if cards.isEmpty { QuietEmpty(title: "The grove is quiet", line: "Type a food name.") }
            else {
                List(cards) { c in
                    Button { session.path.append(.card(c)) } label: {
                        HStack {
                            BowlFace(photo: c.photo).frame(width: 46, height: 46).clipShape(Circle())
                            VStack(alignment: .leading) {
                                Text(c.name).font(.system(.body, design: .serif)).foregroundStyle(PetalPigment.soil).lineLimit(2)
                                Text(c.house.isEmpty ? "\(Int(c.kcal100)) kcal" : c.house).font(.system(.caption, design: .rounded)).foregroundStyle(PetalPigment.mist)
                            }
                            Spacer(minLength: 0)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(PetalPigment.linen)
        .navigationTitle("Grove")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if cards.isEmpty { cards = PetalShelf.stock } }
    }

    private func seek() async {
        miss = ""
        let needle = q.trimmingCharacters(in: .whitespacesAndNewlines)
        if needle.isEmpty {
            cards = PetalShelf.stock
            return
        }
        busy = true
        defer { busy = false }
        do {
            cards = try await GroveClient.shared.grove(named: needle)
            if cards.isEmpty {
                miss = "Couldn't taste that name."
                cards = PetalShelf.match(q)
            }
        } catch {
            miss = "Couldn't taste that."
            cards = PetalShelf.match(q)
        }
    }
}

struct PetalScanPage: View {
    @EnvironmentObject private var session: PlateSession
    @State private var typed = ""
    @State private var miss = ""
    @State private var busy = false
    @StateObject private var cam = PetalBloomCam()

    var body: some View {
        VStack {
            ZStack {
                if PetalOptics.live {
                    PetalLens(cam: cam)
                } else {
                    PetalPigment.soil
                    VStack(spacing: 10) {
                        Text("Hold a package in the oval")
                            .font(.system(.headline, design: .serif))
                            .foregroundStyle(.white)
                        Text("No camera — tap a seed below")
                            .font(.system(.footnote, design: .rounded))
                            .foregroundStyle(PetalPigment.blush)
                        HStack {
                            ForEach(PetalPips.seeds, id: \.code) { row in
                                Button { Task { await lock(row.code) } } label: {
                                    Text(row.name)
                                        .font(.system(.caption, design: .rounded).weight(.semibold))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 8)
                                        .background(PetalPigment.moss)
                                        .foregroundStyle(.white)
                                        .clipShape(Capsule())
                                        .contentShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding()
                }
                RoundedRectangle(cornerRadius: 28).stroke(PetalPigment.leaf, lineWidth: 3).padding(22)
            }
            .clipShape(RoundedRectangle(cornerRadius: 28))
            .padding()
            .frame(maxHeight: 380)
            HStack {
                TextField("EAN", text: $typed)
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(.numberPad)
                    .onSubmit { Task { await lock(typed) } }
                Button("Open") { Task { await lock(typed) } }
                    .foregroundStyle(PetalPigment.moss)
                    .disabled(busy)
            }
            .padding()
            if busy { ProgressView() }
            if !miss.isEmpty { Text(miss).foregroundStyle(PetalPigment.blush) }
            Spacer()
        }
        .background(PetalPigment.linen)
        .navigationTitle("Scan")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { cam.wake() }
        .onDisappear { cam.sleep() }
        .onChange(of: cam.lastCode) { code in
            if let code { Task { await lock(code) } }
        }
    }

    private func lock(_ raw: String) async {
        guard !busy else { return }
        busy = true
        miss = ""
        defer { busy = false }
        do { session.path.append(.card(try await GroveClient.shared.grove(code: raw))) }
        catch { miss = "Couldn't taste that." }
    }
}

struct GroveDossier: View {
    let card: GroveCard
    @EnvironmentObject private var session: PlateSession
    @State private var open = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                BowlFace(photo: card.photo)
                    .frame(maxWidth: .infinity)
                    .frame(height: 240)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 28))
                    .padding(.horizontal)
                    .scaleEffect(open ? 1 : 0.9)
                Text(card.name).font(.system(.title2, design: .serif)).multilineTextAlignment(.center)
                if !card.house.isEmpty { Text(card.house).foregroundStyle(PetalPigment.mist) }
                SoftCard {
                    VStack(alignment: .leading, spacing: 8) {
                        row("Energy", "\(Int(card.kcal100)) kcal / 100g")
                        row("Protein", String(format: "%.1f g", card.protein100))
                        row("Carbs", String(format: "%.1f g", card.carbs100))
                        row("Fat", String(format: "%.1f g", card.fat100))
                        row("Fiber", String(format: "%.1f g", card.fiber100))
                        row("Sugar", String(format: "%.1f g", card.sugar100))
                    }
                }.padding(.horizontal)
                Button { session.path.append(.place(card)) } label: {
                    Text("Place on a plate")
                        .font(.system(.headline, design: .rounded))
                        .frame(maxWidth: .infinity)
                        .padding(14)
                        .background(PetalPigment.moss)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .padding(.horizontal)
                Button("Plan tomorrow") { session.path.append(.place(card)) }.foregroundStyle(PetalPigment.leaf)
                Button(session.wishes.contains(where: { $0.card.code == card.code }) ? "Already wished" : "Wish this food") {
                    session.wish(card)
                    session.island = .wish
                }.foregroundStyle(PetalPigment.mist).disabled(session.wishes.contains(where: { $0.card.code == card.code }))
            }
            .padding(.vertical)
        }
        .background(PetalPigment.linen)
        .navigationTitle("Product")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { withAnimation(.spring(response: 0.7, dampingFraction: 0.8)) { open = true } }
    }

    private func row(_ k: String, _ v: String) -> some View {
        HStack { Text(k).foregroundStyle(PetalPigment.mist); Spacer(); Text(v).foregroundStyle(PetalPigment.soil) }
            .font(.system(.body, design: .rounded))
    }
}

struct PlaceBitePage: View {
    let card: GroveCard
    @EnvironmentObject private var session: PlateSession
    @State private var grams = 100.0
    @State private var meal: SoftMeal = .midday
    @State private var day = Date()

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text(card.name).font(.system(.title3, design: .serif)).multilineTextAlignment(.center)
                Slider(value: $grams, in: 15...350, step: 5).tint(PetalPigment.leaf)
                Text("\(Int(grams)) g").foregroundStyle(PetalPigment.moss)
                Picker("Meal", selection: $meal) { ForEach(SoftMeal.allCases) { Text($0.whisper).tag($0) } }.pickerStyle(.segmented)
                DatePicker("Day", selection: $day, displayedComponents: .date)
                Button {
                    session.log(card, grams: grams, meal: meal, day: day)
                    session.island = .journal
                } label: {
                    Text("I ate this")
                        .font(.system(.headline, design: .rounded))
                        .frame(maxWidth: .infinity)
                        .padding(14)
                        .background(PetalPigment.moss)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                Button("Plan this plate") {
                    session.plan(card, grams: grams, meal: meal, day: day)
                    session.island = .horizon
                    session.path.append(.day(DayTag.make(day)))
                }.foregroundStyle(PetalPigment.leaf)
                Button("Save a wish") {
                    session.wish(card)
                    session.island = .wish
                }.foregroundStyle(PetalPigment.mist)
            }
            .padding(20)
        }
        .background(PetalPigment.linen)
        .navigationTitle("Place")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { meal = session.seedMeal; day = session.seedDay }
    }
}

struct WishGardenPage: View {
    @EnvironmentObject private var session: PlateSession
    private let cols = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        Group {
            if session.wishes.isEmpty {
                QuietEmpty(title: "No wishes yet", line: "Save a food from its card and it will bloom here.")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVGrid(columns: cols, spacing: 12) {
                        ForEach(Array(session.wishes.enumerated()), id: \.element.id) { idx, w in
                            Button { session.path.append(.wish(w.id)) } label: {
                                VStack {
                                    BowlFace(photo: w.card.photo).frame(height: 90).clipShape(Circle())
                                    Text(w.card.name).font(.system(.caption, design: .serif)).foregroundStyle(PetalPigment.soil).lineLimit(2)
                                }
                                .padding(10)
                                .background(PetalPigment.ceramic)
                                .clipShape(RoundedRectangle(cornerRadius: 28))
                                .contentShape(RoundedRectangle(cornerRadius: 28))
                                .opacity(1)
                                .animation(.spring(response: 0.6, dampingFraction: 0.75).delay(Double(idx) * 0.05), value: session.wishes.count)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding()
                }
            }
        }
        .background(PetalPigment.linen)
        .navigationTitle("Wish garden")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct WishBloomPage: View {
    let id: UUID
    @EnvironmentObject private var session: PlateSession

    var body: some View {
        if let w = session.wishes.first(where: { $0.id == id }) {
            VStack(spacing: 16) {
                BowlFace(photo: w.card.photo).frame(width: 160, height: 160).clipShape(Circle())
                Text(w.card.name).font(.system(.title3, design: .serif)).multilineTextAlignment(.center)
                Button { session.path.append(.place(w.card)) } label: {
                    Text("Place on a plate")
                        .font(.system(.headline, design: .rounded))
                        .frame(maxWidth: .infinity)
                        .padding(14)
                        .background(PetalPigment.moss)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                Button("Let it go") { session.dropWish(id) }.foregroundStyle(PetalPigment.blush)
                Spacer()
            }
            .padding(22)
            .background(PetalPigment.linen)
            .navigationTitle("Wish")
            .navigationBarTitleDisplayMode(.inline)
        } else {
            QuietEmpty(title: "Wish gone", line: "That petal already left.")
        }
    }
}

struct WhisperSettingsPage: View {
    @EnvironmentObject private var session: PlateSession

    var body: some View {
        Form {
            Section("Quiet goals") {
                Stepper("kcal \(Int(session.goals.kcal))", value: $session.goals.kcal, in: 1200...3200, step: 50)
                Stepper("Protein \(Int(session.goals.protein))", value: $session.goals.protein, in: 40...200, step: 5)
                Stepper("Carbs \(Int(session.goals.carbs))", value: $session.goals.carbs, in: 40...400, step: 5)
                Stepper("Fat \(Int(session.goals.fat))", value: $session.goals.fat, in: 20...140, step: 5)
            }
            Section {
                Link("Contact us", destination: BloomDesk.mailLink)
                    .font(.system(.body, design: .rounded))
                    .foregroundStyle(PetalPigment.moss)
            }
        }
        .scrollContentBackground(.hidden)
        .background(PetalPigment.linen)
        .navigationTitle("Whisper")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { session.persistGoals() }
    }
}
