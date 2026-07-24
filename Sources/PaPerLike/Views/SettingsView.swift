import AppKit
import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: WallpaperStore
    @State private var notchExpanded = false
    @State private var randomExpanded = false

    var body: some View {
        let strings = store.strings

        VStack(spacing: 0) {
            Header(store: store, title: "pa.per", showsBack: true, trailingSystemImage: nil, action: {})

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 9) {
                    ChevronRow(title: strings.adaptNotch, checked: $store.hideLiuHaiScreen, expanded: $notchExpanded) {
                        Divider().background(Color.white.opacity(0.12))
                        CheckRow(title: strings.builtInDisplayOnly, isOn: $store.builtInScreenOnly)
                    }

                    ChevronRow(title: strings.automaticWallpaper, checked: $store.randomWallpaper, expanded: $randomExpanded) {
                        Divider().background(Color.white.opacity(0.12))
                        CheckRow(title: strings.preferDiscoverWallpapers, isOn: $store.pinnedRandomWallpaper)
                        CheckRow(title: strings.onlyMyWallpapers, isOn: $store.randomOnlyLocalLibrary)
                        RandomFrequencyPicker(selection: $store.randomFrequency, strings: strings)
                    }

                    SettingsCard {
                        HStack(spacing: 8) {
                            Text(strings.storageLocation)
                                .font(AppFont.lexend(13, weight: .bold))
                            Spacer()
                            Button(strings.choose) { store.chooseStorageFolder() }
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
                        Text("\(strings.storageUsagePrefix) \(store.storageUsageText)")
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
                                Text(strings.importLocalWallpapers)
                                    .font(AppFont.lexend(13, weight: .bold))
                                Spacer()
                            }
                        }
                        .buttonStyle(.plain)
                    }

                    SettingsCard {
                        CheckRow(title: strings.syncAllDesktops, isOn: $store.syncAllDesktops)
                        CheckRow(title: strings.launchAtLogin, isOn: $store.launchAtLogin)
                    }

                    SettingsCard {
                        HStack {
                            Text(strings.languageTitle)
                                .font(AppFont.lexend(13, weight: .bold))
                            Spacer()
                            LanguagePicker(selection: $store.language)
                        }
                    }

                    Button(strings.brandTagline) {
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
                Button(strings.quit) { NSApp.terminate(nil) }
                Spacer()
                Button(strings.about) {
                    if let url = URL(string: "https://github.com/phoenine/pa.per") {
                        NSWorkspace.shared.open(url)
                    }
                }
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
    let strings: AppStrings

    var body: some View {
        Menu {
            ForEach(RandomWallpaperFrequency.allCases) { frequency in
                Button(strings.title(for: frequency)) {
                    selection = frequency
                }
            }
        } label: {
            HStack {
                Text(strings.title(for: selection))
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
            ForEach(AppLanguage.allCases) { language in
                Button(language.rawValue) {
                    selection = language.rawValue
                }
            }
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
