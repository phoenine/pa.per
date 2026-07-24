import SwiftUI

struct FeedView: View {
    @ObservedObject var store: WallpaperStore

    var body: some View {
        VStack(spacing: 0) {
            FeedHeader(store: store)
            SectionTabs(selection: $store.selectedSection)
            WallpaperList(wallpapers: store.visibleWallpapers, store: store, showsDiscoverRefresh: true)
        }
    }
}

struct FeedHeader: View {
    @ObservedObject var store: WallpaperStore

    var body: some View {
        HStack(spacing: 14) {
            Text("pap.er")
                .font(AppFont.lexend(34, weight: .black))
                .foregroundStyle(Color.black.opacity(0.62))

            Spacer()

            IconOnlyButton(systemName: "rectangle.stack.fill") {
                store.screen = .library
            }
            .help("我的壁纸")

            IconOnlyButton(systemName: "slider.horizontal.3") {
                store.screen = .settings
            }
            .help("设置")
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 10)
    }
}

struct RefreshButton: View {
    let isLoading: Bool
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var refreshCount = 0

    var body: some View {
        Button {
            guard !isLoading else { return }
            refreshCount += 1
            action()
        } label: {
            RefreshGlyph(
                isLoading: isLoading,
                reduceMotion: reduceMotion,
                refreshCount: refreshCount
            )
        }
        .buttonStyle(RefreshButtonStyle(isLoading: isLoading))
        .disabled(isLoading)
    }
}

private struct RefreshGlyph: View {
    let isLoading: Bool
    let reduceMotion: Bool
    let refreshCount: Int

    @ViewBuilder
    var body: some View {
        if isLoading && !reduceMotion {
            TimelineView(.animation) { timeline in
                refreshImage(rotation: loadingRotation(at: timeline.date))
            }
        } else {
            refreshImage(rotation: Double(refreshCount) * (reduceMotion ? 45 : 180))
        }
    }

    private func refreshImage(rotation: Double) -> some View {
        Image(systemName: "arrow.clockwise")
            .font(.system(size: 13, weight: .bold))
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(Color.white.opacity(isLoading ? 0.95 : 0.72))
            .rotationEffect(.degrees(rotation))
            .scaleEffect(isLoading ? 0.94 : 1)
            .animation(.snappy(duration: 0.16), value: isLoading)
            .animation(.snappy(duration: 0.22), value: refreshCount)
            .frame(width: 34, height: 34)
    }

    private func loadingRotation(at date: Date) -> Double {
        (date.timeIntervalSinceReferenceDate * 420).truncatingRemainder(dividingBy: 360)
    }
}

private struct RefreshButtonStyle: ButtonStyle {
    let isLoading: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                Circle()
                    .fill(.ultraThinMaterial)
                    .overlay {
                        Circle()
                            .fill(Color.black.opacity(backgroundOpacity(isPressed: configuration.isPressed)))
                    }
                    .overlay {
                        Circle()
                            .strokeBorder(Color.white.opacity(isLoading ? 0.38 : 0.2), lineWidth: 1)
                    }
                    .overlay {
                        if isLoading {
                            Circle()
                                .trim(from: 0.08, to: 0.72)
                                .stroke(
                                    Color.white.opacity(0.78),
                                    style: StrokeStyle(lineWidth: 1.5, lineCap: .round)
                                )
                                .rotationEffect(.degrees(-72))
                                .padding(4)
                                .transition(.opacity)
                        } else {
                            Circle()
                                .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5)
                                .padding(5)
                        }
                    }
            }
            .shadow(color: .black.opacity(isLoading ? 0.28 : 0.18), radius: 11, x: 0, y: 5)
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .opacity(isLoading ? 0.95 : 1)
            .animation(.snappy(duration: 0.14), value: configuration.isPressed)
            .animation(.easeOut(duration: 0.18), value: isLoading)
    }

    private func backgroundOpacity(isPressed: Bool) -> Double {
        if isPressed {
            return 0.24
        }
        if isLoading {
            return 0.19
        }
        return 0.11
    }
}

struct SectionTabs: View {
    @Binding var selection: AppSection

    var body: some View {
        HStack {
            ForEach(AppSection.allCases) { section in
                Button {
                    selection = section
                } label: {
                    VStack(spacing: 5) {
                        Text(section.rawValue)
                            .font(AppFont.lexend(13, weight: .bold))
                            .foregroundStyle(selection == section ? Color.white.opacity(0.9) : Palette.muted)
                        Rectangle()
                            .fill(selection == section ? Color.white.opacity(0.9) : Color.clear)
                            .frame(width: 22, height: 2)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 44)
        .padding(.bottom, 8)
    }
}
