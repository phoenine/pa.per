# pa.per

A small native macOS menu bar wallpaper app for browsing remote wallpapers, importing local images, and setting the current or all desktops from a compact menu bar panel.

pa.per is currently built for Apple Silicon Macs only.

![alt text](image.png)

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

## CI

GitHub Actions builds the DMG on every push to `main`, pull request, and manual workflow run.

Workflow file:

```text
.github/workflows/build-dmg.yml
```

The CI artifact is uploaded as:

```text
pa.per-dmg
```

## Run

```sh
make run
```

The app appears in the macOS menu bar. It can browse remote sample wallpapers, import local images, and set a selected wallpaper on the current or all desktops.
