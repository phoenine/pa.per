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
                    store.screen = .feed
                }
            } label: {
                Image(systemName: showsBack ? "chevron.left" : "photo.on.rectangle")
                    .font(.system(size: 21, weight: .semibold))
                    .frame(width: 30, height: 30)
            }
            .buttonStyle(.plain)
            .opacity(showsBack ? 1 : 0)

            Spacer()

            if title == "pap.er" {
                HStack(alignment: .lastTextBaseline, spacing: 8) {
                    Text("pap.er")
                        .font(AppFont.lexend(30, weight: .black))
                    VStack(alignment: .leading, spacing: 0) {
                        Text("v5.3.1")
                            .font(AppFont.lexend(9, weight: .bold))
                        Text("20230322")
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
        .padding(.top, title == "pap.er" ? 16 : 12)
        .padding(.bottom, title == "pap.er" ? 14 : 12)
    }
}
