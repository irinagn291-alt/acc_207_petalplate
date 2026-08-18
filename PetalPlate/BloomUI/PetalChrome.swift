import SwiftUI

struct SoftCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(16)
            .background(PetalPigment.ceramic)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .shadow(color: PetalPigment.moss.opacity(0.10), radius: 14, y: 6)
    }
}

struct QuietEmpty: View {
    let title: String
    let line: String
    var body: some View {
        VStack(spacing: 12) {
            Image("EmptyPlate").resizable().scaledToFit().frame(maxWidth: 210)
            Text(title).font(.system(.title3, design: .serif)).foregroundStyle(PetalPigment.soil)
            Text(line).font(.system(.body, design: .rounded)).foregroundStyle(PetalPigment.mist).multilineTextAlignment(.center)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct BowlFace: View {
    let photo: String
    var body: some View {
        PetalPigment.ceramic
            .overlay { bloom }
            .clipped()
    }

    @ViewBuilder
    private var bloom: some View {
        if photo.hasPrefix("http"), let url = URL(string: photo) {
            AsyncImage(url: url) { p in
                switch p {
                case .success(let i): i.resizable().scaledToFill()
                default: Image("BowlGhost").resizable().scaledToFill()
                }
            }
        } else if !photo.isEmpty {
            Image(photo).resizable().scaledToFill()
        } else {
            Image("BowlGhost").resizable().scaledToFill()
        }
    }
}

struct BlossomRing: View {
    var progress: Double
    var body: some View {
        ZStack {
            ForEach(0..<6, id: \.self) { i in
                Capsule()
                    .fill(i % 2 == 0 ? PetalPigment.leaf : PetalPigment.blush)
                    .frame(width: 22, height: 54)
                    .offset(y: -48)
                    .rotationEffect(.degrees(Double(i) * 60))
                    .opacity(progress > Double(i) / 6 ? 1 : 0.18)
                    .scaleEffect(progress > Double(i) / 6 ? 1 : 0.7)
            }
            Circle().fill(PetalPigment.ceramic).frame(width: 72, height: 72)
                .shadow(color: PetalPigment.moss.opacity(0.12), radius: 8)
        }
        .animation(.spring(response: 0.7, dampingFraction: 0.72), value: progress)
    }
}
