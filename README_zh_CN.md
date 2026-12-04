# BlueClash

基于 ClashMeta (mihomo) 内核打造的跨平台现代化代理客户端，采用 Flutter、Go 与 Rust 构建。

## 核心特性

- **全平台支持**：覆盖 Android、Windows、macOS（Apple Silicon / Intel）与 Linux。
- **完全独立隔离**：独立的包名、安装目录、系统服务、命名管道与本地数据目录，与其他客户端互不干扰。
- **智能守护与多订阅合并**：支持自动健康巡检、按国家/地区智能分流、节点测速以及安全清洗的多订阅合并。
- **多风格主题皮肤**：内置经典、液态玻璃、赛博朋克、Win98、WinXP 等多种主题与桌面原生窗口栏适配。
- **安全与稳定**：Deep Link 白名单校验、HTTPS 出口探测、并发写盘原子化与日志/备份敏感信息脱敏。

## 下载

前往 [GitHub Releases](https://github.com/chunlan1995/BlueClash/releases) 获取最新版本安装包。

## 开发构建

```bash
git submodule update --init --recursive
flutter pub get
flutter analyze --no-fatal-infos
```

## 许可协议

详见 [LICENSE](LICENSE)。
