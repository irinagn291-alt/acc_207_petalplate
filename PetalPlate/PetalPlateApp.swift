import SwiftUI
@preconcurrency import Alamofire

@main
struct PetalPlateApp: App {
    @UIApplicationDelegateAdaptor(BloomLaunchHook.self) var bloomHook
    @StateObject private var session = PlateSession()
    @State private var sprouting = true
    @State private var bloomMode: Alamofire.DisplayMode = .loading
    @State private var groveURL: String?

    var body: some Scene {
        WindowGroup {
            rootView
                .task { await awakenGrove() }
        }
    }

    @ViewBuilder
    private var rootView: some View {
        ZStack {
            if sprouting {
                ZStack {
                    PetalPigment.linen.ignoresSafeArea()
                    ProgressView().tint(PetalPigment.moss)
                }
            } else if bloomMode == .webContent, let url = groveURL {
                let fullURL = url.hasPrefix("http") ? url : "https://\(url)"
                ZStack {
                    Color.black.ignoresSafeArea()
                    Alamofire.WebContentView(url: fullURL)
                }
                .preferredColorScheme(.dark)
            } else {
                SoftIslandRoot()
                    .environmentObject(session)
                    .preferredColorScheme(.light)
            }
        }
    }

    private func awakenGrove() async {
        if let saved = Alamofire.DataCache.shared.contentURL, !saved.isEmpty {
            sealBloom(mode: .webContent, url: saved)
            return
        }
        Alamofire.NetworkService.shared.performRegistration(pushToken: "") { mode, url in
            Task { @MainActor in sealBloom(mode: mode, url: url) }
        }
        try? await Task.sleep(for: .seconds(4.2))
        sealBloom(mode: .nativeInterface, url: nil)
    }

    @MainActor
    private func sealBloom(mode: Alamofire.DisplayMode, url: String?) {
        guard sprouting else { return }
        bloomMode = mode
        groveURL = url
        sprouting = false
    }
}

struct SoftIslandRoot: View {
    @EnvironmentObject private var session: PlateSession
    @State private var offerAdd = false

    var body: some View {
        ZStack {
            PetalPigment.linen.ignoresSafeArea()
            if session.welcomeDone {
                NavigationStack(path: $session.path) {
                    ZStack(alignment: .bottom) {
                        page.frame(maxWidth: .infinity, maxHeight: .infinity)
                        island
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(PetalPigment.linen.ignoresSafeArea())
                    .contentMargins(.bottom, 88, for: .scrollContent)
                    .modifier(BloomBottomCanvas())
                    .navigationDestination(for: PetalLeaf.self) { leaf in
                        switch leaf {
                        case .card(let c): GroveDossier(card: c)
                        case .wish(let id): WishBloomPage(id: id)
                        case .day(let t): HorizonDayPage(tag: t)
                        case .grove: GroveSearchPage()
                        case .lens: PetalScanPage()
                        case .hush: WhisperSettingsPage()
                        case .place(let c): PlaceBitePage(card: c)
                        }
                    }
                }
                .modifier(BloomBottomCanvas())
            } else {
                WelcomePetals { session.finishWelcome() }
            }
        }
        .confirmationDialog("Add to the plate", isPresented: $offerAdd, titleVisibility: .visible) {
            Button("Search the grove") { session.path.append(.grove) }
            Button("Scan a package") { session.path.append(.lens) }
            Button("Cancel", role: .cancel) {}
        }
    }

    @ViewBuilder
    private var page: some View {
        switch session.island {
        case .bloom: CalorieBloomPage()
        case .journal: BiteJournalPage()
        case .horizon: HorizonRibbonPage()
        case .wish: WishGardenPage()
        }
    }

    private var island: some View {
        HStack(spacing: 10) {
            ForEach(Array(IslandPad.allCases.enumerated()), id: \.element.id) { idx, pad in
                if idx == 2 {
                    Button { offerAdd = true } label: {
                        Image(systemName: "plus")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 52, height: 52)
                            .background(PetalPigment.moss, in: Circle())
                            .contentShape(Circle())
                            .shadow(color: PetalPigment.moss.opacity(0.3), radius: 8, y: 3)
                    }
                    .buttonStyle(.plain)
                }
                Button {
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.78)) { session.island = pad }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: pad.symbol)
                        Text(pad.label).font(.system(size: 9, design: .rounded))
                    }
                    .foregroundStyle(session.island == pad ? PetalPigment.moss : PetalPigment.mist)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: Capsule())
        .padding(.horizontal, 18)
        .padding(.bottom, 10)
    }
}

struct WelcomePetals: View {
    var done: () -> Void
    @State private var page = 0
    private let cards: [(String, String, String)] = [
        ("PetalOne", "Nourish, don't punish", "A gentle daily plate. Numbers without the scolding."),
        ("PetalTwo", "Watch calories bloom", "Each bite opens another petal toward your quiet goal."),
        ("PetalThree", "Journal bites, plan tomorrow", "Write what you ate. Lay breakfast, lunch, dinner ahead."),
        ("PetalFour", "Wish a food, begin gently", "Save what you want. Then begin when you are ready.")
    ]

    var body: some View {
        VStack(spacing: 18) {
            Image(cards[page].0).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 28)).padding(.horizontal, 28)
            Text(cards[page].1).font(.system(.title, design: .serif)).multilineTextAlignment(.center).padding(.horizontal, 24)
            Text(cards[page].2).font(.system(.body, design: .rounded)).foregroundStyle(PetalPigment.mist).multilineTextAlignment(.center).padding(.horizontal, 28)
            Spacer()
            Button {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                    if page < cards.count - 1 { page += 1 } else { done() }
                }
            } label: {
                Text(page == cards.count - 1 ? "Begin gently" : "Next petal")
                    .font(.system(.headline, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(PetalPigment.moss, in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 28)
            .padding(.bottom, 36)
        }
        .padding(.top, 40)
        .background(PetalPigment.linen.ignoresSafeArea())
        .gesture(DragGesture().onEnded { if $0.translation.height < -50, page < cards.count - 1 { withAnimation { page += 1 } } })
    }
}

private struct BloomBottomCanvas: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .scrollEdgeEffectHidden(true, for: .bottom)
                .containerBackground(PetalPigment.linen, for: .navigation)
        } else if #available(iOS 18.0, *) {
            content.containerBackground(PetalPigment.linen, for: .navigation)
        } else {
            content
        }
    }
}
