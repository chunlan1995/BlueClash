# BlueClash

A modern, cross-platform proxy client powered by ClashMeta (mihomo), built with Flutter, Go, and Rust.

## Highlights

- **Cross-Platform**: Android, Windows, macOS (Apple Silicon & Intel), and Linux.
- **Standalone Brand & Isolation**: Independent identifiers, directories, services, and data storage across every platform.
- **Smart Guardian & Multi-Subscription Merging**: Automatic health monitoring, region-aware routing, latency/speed testing, and sanitized multi-subscription merging.
- **Multi-Theme Skins**: Adaptive Material & desktop-native themed skins including Classical, Liquid Glass, Cyberpunk, Win98, and WinXP.
- **Built-in Security**: Deep-link allowlist validation, HTTPS GeoIP/egress probing, atomic disk persistence, and credential redaction in logs and backups.

## Download

Download the latest release from [GitHub Releases](https://github.com/chunlan1995/BlueClash/releases).

## Development

```bash
git submodule update --init --recursive
flutter pub get
flutter analyze --no-fatal-infos
```

## License

See [LICENSE](LICENSE).
