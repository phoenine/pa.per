import AppKit
import SwiftUI

struct WallpaperList: View {
    let wallpapers: [Wallpaper]
    @ObservedObject var store: WallpaperStore

    var body: some View {
        NoScrollerScrollView {
            LazyVStack(spacing: 0) {
                ForEach(wallpapers) { wallpaper in
                    WallpaperTile(
                        wallpaper: wallpaper,
                        setAllDesktops: { store.setDesktopImage(wallpaper, allDesktops: true) },
                        setCurrentDesktop: { store.setDesktopImage(wallpaper, allDesktops: false) }
                    )
                }
            }
            .frame(width: AppMetrics.panelWidth)
        }
        .frame(width: AppMetrics.panelWidth)
        .overlay(alignment: .bottom) {
            if !store.statusText.isEmpty {
                Text(store.statusText)
                    .font(AppFont.lexend(11))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(.black.opacity(0.72))
                    .clipShape(Capsule())
                    .padding(.bottom, 10)
            }
        }
    }
}

struct NoScrollerScrollView<Content: View>: NSViewRepresentable {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.drawsBackground = false
        scrollView.hasVerticalScroller = false
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.scrollerStyle = .overlay
        scrollView.borderType = .noBorder
        scrollView.contentInsets = NSEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)
        scrollView.automaticallyAdjustsContentInsets = false

        let hostingView = NSHostingView(rootView: content)
        hostingView.translatesAutoresizingMaskIntoConstraints = false
        hostingView.frame = NSRect(x: 0, y: 0, width: AppMetrics.panelWidth, height: 1)
        scrollView.documentView = hostingView

        NSLayoutConstraint.activate([
            hostingView.widthAnchor.constraint(equalToConstant: AppMetrics.panelWidth)
        ])

        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let hostingView = scrollView.documentView as? NSHostingView<Content> else { return }
        hostingView.rootView = content
        scrollView.hasVerticalScroller = false
        scrollView.hasHorizontalScroller = false
        scrollView.contentInsets = NSEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)
        scrollView.scrollerInsets = NSEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)
    }
}
