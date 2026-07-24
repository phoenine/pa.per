import AppKit
import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: WallpaperStore
    @State private var notchExpanded = true
    @State private var randomExpanded = false

    var body: some View {
        VStack(spacing: 0) {
            Header(store: store, title: "pa.per", showsBack: true, trailingSystemImage: nil, action: {})

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 9) {
                    ChevronRow(title: "隐藏刘海屏", checked: $store.hideLiuHaiScreen, expanded: $notchExpanded) {
                        Divider().background(Color.white.opacity(0.12))
                        CheckRow(title: "只在 MacBook 内置屏幕使用", isOn: $store.builtInScreenOnly)
                    }

                    ChevronRow(title: "随机换壁纸", checked: $store.randomWallpaper, expanded: $randomExpanded) {
                        Divider().background(Color.white.opacity(0.12))
                        CheckRow(title: "置顶随机壁纸", isOn: $store.pinnedRandomWallpaper)
                        CheckRow(title: "只使用我的壁纸库图片", isOn: $store.randomOnlyLocalLibrary)
                        RandomFrequencyPicker(selection: $store.randomFrequency)
                    }

                    SettingsCard {
                        HStack(spacing: 8) {
                            Text("壁纸库存储位置")
                                .font(AppFont.lexend(13, weight: .bold))
                            Spacer()
                            Button("选择") { store.chooseStorageFolder() }
                                .buttonStyle(SoftButtonStyle())
                        }
                        Text(store.storageFolder.path)
                            .font(AppFont.lexend(11))
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 4)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.black.opacity(0.28))
                            .overlay(
                                RoundedRectangle(cornerRadius: 5)
                                    .stroke(Color.white.opacity(0.28), lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 5))
                        Text("壁纸库占用 \(store.storageUsageText)")
                            .font(AppFont.lexend(11, weight: .semibold))
                            .foregroundStyle(Color.white.opacity(0.55))
                        Button {
                            store.importLocalWallpapers()
                        } label: {
                            HStack(spacing: 9) {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Palette.blue)
                                    .frame(width: 15, height: 15)
                                    .overlay {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 10, weight: .heavy))
                                            .foregroundStyle(.white)
                                    }
                                Text("导入本地壁纸")
                                    .font(AppFont.lexend(13, weight: .bold))
                                Spacer()
                            }
                        }
                        .buttonStyle(.plain)
                    }

                    SettingsCard {
                        CheckRow(title: "同步壁纸设置到所有桌面", isOn: $store.syncAllDesktops)
                        CheckRow(title: "登录时启动", isOn: $store.launchAtLogin)
                    }

                    SettingsCard {
                        HStack {
                            Text("语言")
                                .font(AppFont.lexend(13, weight: .bold))
                            Spacer()
                            LanguagePicker(selection: $store.language)
                        }
                    }

                    Button("pa.per 优雅壁纸") {
                        store.screen = .feed
                    }
                    .buttonStyle(.plain)
                    .font(AppFont.lexend(13, weight: .bold))
                    .foregroundStyle(Color.white.opacity(0.18))
                    .padding(.top, 14)
                    .padding(.bottom, 52)
                }
                .frame(width: AppMetrics.panelWidth - 28)
                .padding(.horizontal, 14)
                .padding(.bottom, 8)
            }
            .scrollIndicators(.hidden)
            .frame(width: AppMetrics.panelWidth + AppMetrics.hiddenScrollerWidth, alignment: .leading)
            .frame(width: AppMetrics.panelWidth, alignment: .leading)
            .clipped()

            HStack {
                Button("退出 pa.per") { NSApp.terminate(nil) }
                Spacer()
                Button("关于我们") { store.statusText = "pa.per like 0.1.0" }
            }
            .buttonStyle(.plain)
            .font(AppFont.lexend(13, weight: .bold))
            .foregroundStyle(Color.white.opacity(0.62))
            .padding(.horizontal, 18)
            .frame(height: 46)
            .background(Color.black.opacity(0.14))
        }
    }
}

private struct RandomFrequencyPicker: View {
    @Binding var selection: RandomWallpaperFrequency

    var body: some View {
        Menu {
            ForEach(RandomWallpaperFrequency.allCases) { frequency in
                Button(frequency.rawValue) {
                    selection = frequency
                }
            }
        } label: {
            HStack {
                Text(selection.rawValue)
                    .font(AppFont.lexend(12, weight: .bold))
                    .foregroundStyle(.white.opacity(0.88))
                    .lineLimit(1)
                Spacer()
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 17, height: 17)
                    .background(Palette.blue)
                    .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
            }
            .padding(.leading, 8)
            .padding(.trailing, 4)
            .frame(maxWidth: .infinity)
            .frame(height: 22)
            .background(Color.white.opacity(0.20))
            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
    }
}

private struct LanguagePicker: View {
    @Binding var selection: String

    var body: some View {
        Menu {
            Button("简体中文") { selection = "简体中文" }
            Button("English") { selection = "English" }
        } label: {
            HStack(spacing: 8) {
                Text(selection)
                    .font(AppFont.lexend(11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.86))
                    .lineLimit(1)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(.white.opacity(0.55))
            }
            .padding(.horizontal, 9)
            .frame(width: 118, height: 22)
            .background(Color.black.opacity(0.16))
            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
    }
}
