# pa.per like

A small native macOS menu bar wallpaper app inspired by pap.er's interaction model.

## Build

```sh
make build
```

The app bundle is created at:

```text
.build/pa.per.app
```

You can also open `pa.per.xcodeproj` in Xcode and build the `pa.per` scheme.

## DMG

```sh
make dmg
```

The disk image is created at:

```text
.build/pa.per.dmg
```

## Run

```sh
make run
```

The app appears in the macOS menu bar. It can browse remote sample wallpapers, import local images, and set a selected wallpaper on the current or all desktops.
