import SwiftUI

struct FeedView: View {
    @ObservedObject var store: WallpaperStore
    @State private var isSwitchingSection = false

    var body: some View {
        VStack(spacing: 0) {
            FeedHeader(store: store)
            SectionTabs(selection: $store.selectedSection, strings: store.strings)
            WallpaperList(wallpapers: store.visibleWallpapers, store: store, showsDiscoverRefresh: true)
                .overlay {
                    SectionSwitchOverlay(isVisible: isSwitchingSection || store.isLoading(store.selectedSection))
                }
                .onChange(of: store.selectedSection) { _ in
                    isSwitchingSection = true
                    Task {
                        try? await Task.sleep(nanoseconds: 220_000_000)
                        await MainActor.run {
                            withAnimation(.easeOut(duration: 0.16)) {
                                isSwitchingSection = false
                            }
                        }
                    }
                }
        }
    }
}

struct FeedHeader: View {
    @ObservedObject var store: WallpaperStore

    var body: some View {
        HStack(spacing: 12) {
            Text("pa.per")
                .font(AppFont.lexend(34, weight: .black))
                .foregroundStyle(Color.black.opacity(0.64))

            Spacer()

            IconOnlyButton(systemName: "circle.grid.3x3.fill") {
                withAnimation(.interactiveSpring(response: 0.28, dampingFraction: 0.92)) {
                    store.screen = .library
                }
            }
            .help(store.strings.myWallpapers)

            IconOnlyButton(systemName: "gearshape.fill") {
                withAnimation(.interactiveSpring(response: 0.28, dampingFraction: 0.92)) {
                    store.screen = .settings
                }
            }
            .help(store.strings.settings)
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
    @State private var localAnimating = false

    private var isAnimating: Bool {
        isLoading || localAnimating
    }

    var body: some View {
        Button {
            guard !isAnimating else { return }
            refreshCount += 1
            localAnimating = true
            action()
            Task {
                try? await Task.sleep(nanoseconds: 900_000_000)
                await MainActor.run {
                    localAnimating = false
                }
            }
        } label: {
            RefreshGlyph(
                isLoading: isAnimating,
                reduceMotion: reduceMotion,
                refreshCount: refreshCount
            )
        }
        .buttonStyle(RefreshButtonStyle(isLoading: isAnimating))
        .disabled(isAnimating)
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
                refreshImage(
                    globeName: globeName(at: timeline.date),
                    rotation: loadingRotation(at: timeline.date)
                )
            }
        } else {
            refreshImage(
                globeName: Self.globeNames[refreshCount % Self.globeNames.count],
                rotation: Double(refreshCount) * (reduceMotion ? 0 : 18)
            )
        }
    }

    private func refreshImage(globeName: String, rotation: Double) -> some View {
        ZStack {
            Circle()
                .trim(from: 0.08, to: 0.92)
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.08),
                            Color.white.opacity(0.48),
                            Color.white.opacity(0.08)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(lineWidth: 0.9, lineCap: .round)
                )
                .frame(width: 21, height: 21)
                .rotationEffect(.degrees(-rotation * 0.7))

            Image(systemName: globeName)
                .font(.system(size: 16.5, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(
                    Color.white.opacity(isLoading ? 0.98 : 0.88),
                    Color.white.opacity(0.44)
                )

            Image(systemName: "sparkle")
                .font(.system(size: 5.8, weight: .bold))
                .foregroundStyle(Color.white.opacity(isLoading ? 0.95 : 0.62))
                .offset(x: 8.5, y: -8.4)
        }
        .rotationEffect(.degrees(rotation))
        .scaleEffect(isLoading ? 0.94 : 1)
        .animation(.snappy(duration: 0.16), value: isLoading)
        .animation(.snappy(duration: 0.22), value: refreshCount)
        .frame(width: 30, height: 30)
    }

    private func loadingRotation(at date: Date) -> Double {
        (date.timeIntervalSinceReferenceDate * 120).truncatingRemainder(dividingBy: 360)
    }

    private func globeName(at date: Date) -> String {
        let phase = Int(date.timeIntervalSinceReferenceDate * 8) % Self.globeNames.count
        return Self.globeNames[phase]
    }

    private static let globeNames = [
        "globe.americas.fill",
        "globe.europe.africa.fill",
        "globe.asia.australia.fill",
        "globe.central.south.asia.fill"
    ]
}

private struct RefreshButtonStyle: ButtonStyle {
    let isLoading: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                Circle()
                    .fill(Color.black.opacity(configuration.isPressed ? 0.9 : 0.76))
                    .overlay {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(configuration.isPressed ? 0.1 : 0.2),
                                        Color.white.opacity(configuration.isPressed ? 0.04 : 0.06),
                                        Color.clear
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }
                    .overlay {
                        Circle()
                            .strokeBorder(Color.white.opacity(isLoading ? 0.38 : 0.2), lineWidth: 0.8)
                    }
                    .overlay {
                        Circle()
                            .strokeBorder(Color.black.opacity(0.38), lineWidth: 1)
                            .padding(1.4)
                    }
                    .overlay {
                        if isLoading {
                            Circle()
                                .trim(from: 0.08, to: 0.72)
                                .stroke(
                                    Color.white.opacity(0.78),
                                    style: StrokeStyle(lineWidth: 1.35, lineCap: .round)
                                )
                                .rotationEffect(.degrees(-72))
                                .padding(3.5)
                                .transition(.opacity)
                        } else {
                            Circle()
                                .fill(.white.opacity(0.72))
                                .frame(width: 3.2, height: 3.2)
                                .offset(x: -8, y: -6.6)
                            .allowsHitTesting(false)
                        }
                    }
            }
            .shadow(color: .black.opacity(isLoading ? 0.38 : 0.3), radius: 8, x: 0, y: 3)
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .opacity(isLoading ? 0.95 : 1)
            .animation(.snappy(duration: 0.14), value: configuration.isPressed)
            .animation(.easeOut(duration: 0.18), value: isLoading)
    }
}

struct SectionTabs: View {
    @Binding var selection: AppSection
    let strings: AppStrings
    @Namespace private var underlineNamespace

    var body: some View {
        HStack {
            ForEach(AppSection.allCases) { section in
                Button {
                    withAnimation(.interactiveSpring(response: 0.25, dampingFraction: 0.88)) {
                        selection = section
                    }
                } label: {
                    VStack(spacing: 5) {
                        Text(strings.title(for: section))
                            .font(AppFont.lexend(13, weight: .bold))
                            .foregroundStyle(selection == section ? Color.white.opacity(0.9) : Palette.muted)
                        ZStack {
                            if selection == section {
                                Capsule()
                                    .fill(Color.white.opacity(0.9))
                                    .matchedGeometryEffect(id: "section-underline", in: underlineNamespace)
                            } else {
                                Capsule()
                                    .fill(Color.clear)
                            }
                        }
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

private struct SectionSwitchOverlay: View {
    let isVisible: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if isVisible {
                Rectangle()
                    .fill(Palette.panel.opacity(0.58))
                    .overlay {
                        if reduceMotion {
                            Circle()
                                .fill(Color.white.opacity(0.72))
                                .frame(width: 5, height: 5)
                        } else {
                            TimelineView(.animation) { timeline in
                                let rotation = timeline.date.timeIntervalSinceReferenceDate * 160
                                Circle()
                                    .trim(from: 0.12, to: 0.78)
                                    .stroke(
                                        Color.white.opacity(0.62),
                                        style: StrokeStyle(lineWidth: 1.4, lineCap: .round)
                                    )
                                    .frame(width: 22, height: 22)
                                    .rotationEffect(.degrees(rotation))
                            }
                        }
                    }
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.14), value: isVisible)
        .allowsHitTesting(false)
    }
}
