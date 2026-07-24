import SwiftUI

struct Header: View {
    @ObservedObject var store: WallpaperStore
    let title: String
    let showsBack: Bool
    let trailingSystemImage: String?
    let action: () -> Void

    var body: some View {
        HStack {
            Button {
                if showsBack {
                    withAnimation(.interactiveSpring(response: 0.28, dampingFraction: 0.92)) {
                        store.screen = .feed
                    }
                }
            } label: {
                Image(systemName: showsBack ? "chevron.left" : "photo.on.rectangle")
                    .font(.system(size: showsBack ? 11 : 18, weight: .bold))
                    .foregroundStyle(Color.white.opacity(showsBack ? 0.62 : 0.5))
                    .frame(width: 22, height: 22)
                    .background {
                        if showsBack {
                            Circle()
                                .strokeBorder(Color.white.opacity(0.48), lineWidth: 1.6)
                        }
                    }
            }
            .buttonStyle(.plain)
            .opacity(showsBack ? 1 : 0)

            Spacer()

            if title == "pa.per" {
                HStack(alignment: .lastTextBaseline, spacing: 8) {
                    Text("pa.per")
                        .font(AppFont.lexend(31, weight: .black))
                    VStack(alignment: .leading, spacing: 0) {
                        Text(AppInfo.version)
                            .font(AppFont.lexend(9, weight: .bold))
                        Text(AppInfo.buildDate)
                            .font(AppFont.lexend(7, weight: .bold))
                    }
                    .foregroundStyle(Color.white.opacity(0.74))
                }
            } else {
                Text(title)
                    .font(AppFont.lexend(16, weight: .bold))
            }

            Spacer()

            if let trailingSystemImage {
                IconOnlyButton(systemName: trailingSystemImage, action: action)
            } else {
                Color.clear.frame(width: 30, height: 30)
            }
        }
        .foregroundStyle(Palette.text)
        .padding(.horizontal, 14)
        .padding(.top, title == "pa.per" ? 15 : 12)
        .padding(.bottom, title == "pa.per" ? 13 : 12)
    }
}
