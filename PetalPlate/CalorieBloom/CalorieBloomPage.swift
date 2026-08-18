import SwiftUI

struct CalorieBloomPage: View {
    @EnvironmentObject private var session: PlateSession
    private var tag: String { DayTag.make(Date()) }
    private var t: (Double, Double, Double, Double) { session.totals(tag) }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Text("Hello, quietly")
                    .font(.system(.title2, design: .serif))
                    .foregroundStyle(PetalPigment.soil)
                BlossomRing(progress: session.goals.kcal == 0 ? 0 : t.0 / session.goals.kcal)
                    .frame(height: 180)
                    .padding(.top, 8)
                Text("\(Int(t.0.rounded())) kcal")
                    .font(.system(.largeTitle, design: .rounded).weight(.medium))
                    .foregroundStyle(PetalPigment.moss)
                Text("of \(Int(session.goals.kcal))")
                    .font(.system(.footnote, design: .rounded))
                    .foregroundStyle(PetalPigment.mist)
                SoftCard {
                    VStack(alignment: .leading, spacing: 10) {
                        petal("Protein", t.1, session.goals.protein)
                        petal("Carbs", t.2, session.goals.carbs)
                        petal("Fat", t.3, session.goals.fat)
                    }
                }
                .padding(.horizontal)
                Button("Quiet goals") { session.path.append(.hush) }
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(PetalPigment.leaf)
                if t.0 == 0 {
                    QuietEmpty(title: "An empty plate", line: "When you log a bite, the blossom opens.")
                        .frame(height: 260)
                }
            }
            .padding(.top, 16)
        }
        .background(PetalPigment.linen)
        .navigationTitle("Calorie bloom")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func petal(_ n: String, _ v: Double, _ cap: Double) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(n).font(.system(.caption, design: .rounded)).foregroundStyle(PetalPigment.mist)
                Spacer()
                Text("\(Int(v)) / \(Int(cap))").font(.system(.caption, design: .rounded)).foregroundStyle(PetalPigment.soil)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(PetalPigment.blush.opacity(0.35))
                    Capsule().fill(PetalPigment.leaf).frame(width: g.size.width * min(cap == 0 ? 0 : v / cap, 1))
                }
            }
            .frame(height: 8)
        }
    }
}

struct BiteJournalPage: View {
    @EnvironmentObject private var session: PlateSession
    private var today: [NourishBite] { session.bites.filter { $0.dayTag == DayTag.make(Date()) } }

    var body: some View {
        Group {
            if today.isEmpty {
                QuietEmpty(title: "No bites yet", line: "Search or scan, then rest the food on a plate.")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(Array(today.enumerated()), id: \.element.id) { idx, bite in
                            SoftCard {
                                HStack {
                                    Image(bite.meal.art).resizable().scaledToFill().frame(width: 52, height: 52).clipShape(Circle())
                                    VStack(alignment: .leading) {
                                        Text(bite.name).font(.system(.body, design: .serif)).foregroundStyle(PetalPigment.soil)
                                        Text("\(bite.meal.whisper) · \(Int(bite.kcal)) kcal").font(.system(.caption, design: .rounded)).foregroundStyle(PetalPigment.mist)
                                    }
                                    Spacer()
                                    Button { session.dropBite(bite.id) } label: { Image(systemName: "xmark").foregroundStyle(PetalPigment.mist) }
                                }
                            }
                            .padding(.horizontal)
                            .rotationEffect(.degrees(idx % 2 == 0 ? -1.2 : 1.2))
                        }
                    }
                    .padding(.vertical)
                }
            }
        }
        .background(PetalPigment.linen)
        .navigationTitle("Bite journal")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct HorizonRibbonPage: View {
    @EnvironmentObject private var session: PlateSession
    private var days: [Date] {
        (0..<14).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: Calendar.current.startOfDay(for: Date())) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Coming plates").font(.system(.title3, design: .serif)).padding(.horizontal)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(days, id: \.self) { d in
                        let tag = DayTag.make(d)
                        let n = session.plans.filter { $0.dayTag == tag }.count
                        Button { session.path.append(.day(tag)) } label: {
                            VStack(spacing: 6) {
                                Circle()
                                    .fill(n > 0 ? PetalPigment.blush : PetalPigment.ceramic)
                                    .frame(width: 46, height: 46)
                                    .shadow(color: PetalPigment.moss.opacity(0.08), radius: 4)
                                    .overlay(Text("\(Calendar.current.component(.day, from: d))").font(.system(.footnote, design: .rounded)).foregroundStyle(PetalPigment.soil))
                                Text(DayTag.pretty(tag).prefix(3)).font(.system(size: 10, design: .rounded)).foregroundStyle(PetalPigment.mist)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
            }
            if session.plans.isEmpty {
                QuietEmpty(title: "No horizon yet", line: "Open a day-bud and rest a plate there.")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            Spacer()
        }
        .padding(.top, 12)
        .background(PetalPigment.linen)
        .navigationTitle("Horizon")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct HorizonDayPage: View {
    let tag: String
    @EnvironmentObject private var session: PlateSession

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ForEach(SoftMeal.planned) { meal in
                    let rows = session.plans.filter { $0.dayTag == tag && $0.meal == meal }
                    SoftCard {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(meal.art).resizable().scaledToFill().frame(width: 48, height: 48).clipShape(Circle())
                                Text(meal.whisper).font(.system(.headline, design: .serif))
                                Spacer()
                                Button {
                                    session.seedDay = DayTag.date(tag)
                                    session.seedMeal = meal
                                    session.path.append(.grove)
                                } label: {
                                    Image(systemName: "plus")
                                        .foregroundStyle(.white)
                                        .padding(8)
                                        .background(PetalPigment.leaf, in: Circle())
                                        .contentShape(Circle())
                                }
                                .buttonStyle(.plain)
                            }
                            if rows.isEmpty {
                                Text("This plate is waiting.").font(.system(.footnote, design: .rounded)).foregroundStyle(PetalPigment.mist)
                            } else {
                                ForEach(rows) { row in
                                    HStack {
                                        Text(row.name).font(.system(.body, design: .rounded))
                                        Spacer()
                                        Text("\(Int(row.kcal))").foregroundStyle(PetalPigment.moss)
                                        Button { session.dropPlan(row.id) } label: { Image(systemName: "xmark").font(.caption).foregroundStyle(PetalPigment.mist) }
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
        .background(PetalPigment.linen)
        .navigationTitle(DayTag.pretty(tag))
        .navigationBarTitleDisplayMode(.inline)
    }
}
