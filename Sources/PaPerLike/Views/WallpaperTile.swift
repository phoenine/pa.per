import AppKit
import SwiftUI

struct WallpaperTile: View {
    let wallpaper: Wallpaper
    let isHovered: Bool
    let strings: AppStrings
    let setAllDesktops: () -> Void
    let setCurrentDesktop: () -> Void
    @State private var showingSetMenu = false

    var body: some View {
        ZStack {
            WallpaperPreviewImage(url: wallpaper.displayURL)
            .frame(width: AppMetrics.panelWidth, height: 160)
            .clipped()

            if isHovered || showingSetMenu {
                VStack {
                    HStack {
                        Spacer()
                        if !wallpaper.resolutionLabel.isEmpty {
                            Text(wallpaper.resolutionLabel)
                                .font(AppFont.lexend(12, weight: .bold))
                                .foregroundStyle(Color(red: 0.5, green: 0.78, blue: 1))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(Color.black.opacity(0.18))
                                .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                                .padding(.top, 8)
                                .padding(.trailing, 8)
                        }
                    }
                    Spacer()
                    Text(wallpaper.attributionText)
                        .font(AppFont.lexend(10, weight: .bold))
                        .foregroundStyle(.white.opacity(0.88))
                        .shadow(color: .black.opacity(0.65), radius: 2, x: 0, y: 1)
                        .lineLimit(1)
                        .padding(.horizontal, 8)
                        .padding(.bottom, 12)
                }
            }

            if isHovered || showingSetMenu {
                if showingSetMenu {
                    VStack(spacing: 0) {
                        WallpaperActionRow(title: strings.setDesktop, systemName: "display") {
                            setAllDesktops()
                            showingSetMenu = false
                        }
                        Divider()
                            .background(Color.white.opacity(0.12))
                        WallpaperActionRow(title: strings.setCurrentDesktop, systemName: "rectangle.on.rectangle") {
                            setCurrentDesktop()
                            showingSetMenu = false
                        }
                    }
                    .frame(width: 130)
                    .background(.black.opacity(0.7))
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .shadow(color: .black.opacity(0.35), radius: 8, x: 0, y: 3)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                } else {
                    Button {
                        withAnimation(.snappy(duration: 0.16)) {
                            showingSetMenu = true
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "display")
                                .font(.system(size: 13, weight: .semibold))
                            Text(strings.setDesktop)
                                .font(AppFont.lexend(12, weight: .bold))
                            Image(systemName: "chevron.down")
                                .font(.system(size: 8, weight: .heavy))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .frame(height: 30)
                        .background(.black.opacity(0.7))
                        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .help(strings.wallpaperHelp)
                }
            }
        }
        .frame(width: AppMetrics.panelWidth, height: 160)
        .contentShape(Rectangle())
        .onChange(of: isHovered) { hovering in
            if !hovering {
                showingSetMenu = false
            }
        }
        .contextMenu {
            Button(strings.setDesktop, action: setAllDesktops)
            Button(strings.setCurrentDesktop, action: setCurrentDesktop)
        }
    }
}

private struct WallpaperPreviewImage: View {
    let url: URL?
    @State private var image: NSImage?
    @State private var didFail = false

    var body: some View {
        ZStack {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFill()
            } else if didFail {
                Color.gray.overlay(Image(systemName: "exclamationmark.triangle"))
            } else {
                Color.black.opacity(0.18).overlay(ProgressView())
            }
        }
        .task(id: url) {
            await loadImage()
        }
    }

    @MainActor
    private func loadImage() async {
        image = nil
        didFail = false

        guard let url else {
            didFail = true
            return
        }

        do {
            let loadedImage: NSImage?
            if url.isFileURL {
                loadedImage = NSImage(contentsOf: url)
            } else {
                let (data, response) = try await URLSession.shared.data(from: url)
                if let httpResponse = response as? HTTPURLResponse,
                   !(200..<300).contains(httpResponse.statusCode) {
                    throw URLError(.badServerResponse)
                }
                loadedImage = NSImage(data: data)
            }

            guard let loadedImage else {
                throw CocoaError(.fileReadCorruptFile)
            }
            image = loadedImage
        } catch {
            didFail = true
        }
    }
}

struct WallpaperActionRow: View {
    let title: String
    let systemName: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: systemName)
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 18)
                Text(title)
                    .font(AppFont.lexend(12, weight: .bold))
                Spacer(minLength: 0)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .frame(height: 30)
        }
        .buttonStyle(.plain)
    }
}
