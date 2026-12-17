# 四平台安装包补齐说明

针对「为什么 GitHub 上只有 Windows 安装包」的核查与补齐结果。完成时间：2026-12-17 13:15 (GMT+8)。

## 核查结论（如实说明）

补齐前，GitHub 上的安装包**并未覆盖四个平台**。之前报告里的「四端源码包」是源码，不是安装包，容易造成误解。现已用 GitHub Actions 云端构建补齐。

## 备忘录 memopet-suite —— ✅ 四平台安装包齐全

Release：https://github.com/ijienaiwa-jpg/memopet-suite/releases/tag/v3.0.0

| 平台 | 资产文件 | 大小 | 状态 |
|---|---|---|---|
| Windows x64 | MemoPet-V3-Windows-x64-Portable.zip | 13.9 MB | ✅ 本地构建，解压运行 GeekMemo.exe |
| Android arm64 | MemoPet-V3-Android-arm64.apk | 59 MB | ✅ GitHub Actions 云端构建，可直接安装 |
| macOS | MemoPet-V3-macOS.zip | 62 MB | ✅ GitHub Actions 云端构建，解压得 极客手记.app |
| iOS | MemoPet-V3-iOS-unsigned.ipa | 8.6 MB | ⚠️ 云端构建，但**未签名** |
| 源码 | MemoPet-V3-Source.zip | 996 KB | ✅ 四端完整源码 |

**iOS 重要说明**：由于没有 Apple 开发者证书，产出的是**未签名 ipa**，无法直接安装到未越狱的 iPhone。需自行用签名工具（如 AltStore / 爱思助手 / 自有 Apple ID 签名）重签，或加入 TestFlight / App Store 后才可正常安装。这是 Apple 平台的安全机制限制，与代码无关。

## Lumo lumo-desktop-pet —— ✅ 有的平台已补齐，缺失平台如实说明

Release：https://github.com/ijienaiwa-jpg/lumo-desktop-pet/releases/tag/v2.0.0

| 平台 | 资产文件 | 大小 | 状态 |
|---|---|---|---|
| Windows | Lumo-Windows-v2.0.exe | 43 KB | ✅ 可直接运行 |
| Android | Lumo-Android.apk / Lumo-Android-v2.0.apk | 37 KB / 61 KB | ✅ 云端从 Java 源码重编成功 + 原 APK |
| macOS | — | — | ❌ **无工程源码，无法构建** |
| iOS | — | — | ❌ **无工程源码，无法构建** |

**Lumo 缺失 macOS/iOS 的原因**：Lumo 原本就不是跨平台 Flutter 项目——它只有 Android 原生 Java 源码（aapt/javac/d8 手工构建）+ 一个 Windows 可执行文件，从来就不存在 macOS/iOS 的工程文件（没有 pubspec.yaml、没有 Xcode 工程）。因此无法「构建」出这两个平台的安装包。若要支持，需要从零重写一个跨平台版本，属于新项目范畴。

## 构建方式与验证

- Android（备忘录）：GitHub Actions Ubuntu runner + Flutter 3.50.2
- macOS / iOS（备忘录）：GitHub Actions macOS runner + Flutter 3.50.2
- Android（Lumo）：GitHub Actions Ubuntu runner + aapt/javac/d8/apksigner 从 Java 源码构建
- 工作流文件：
  - `memopet-suite/.github/workflows/build-platforms.yml`
  - `lumo-desktop-pet/.github/workflows/build-android.yml`
- 访问验证：三个新增资产下载链接全部 HTTP 200。
- 修复记录：过程中解决了 CocoaPods/Swift-Package 冲突（删旧 Podfile）、iOS 未签名不产出 ipa（改为手动打包 Payload）、Maven 429 限流（加重试）、Gradle/Maven 工具链路径等问题。

## 一句话总结

备忘录已经做到 Windows / Android / macOS / iOS 四平台安装包可下载（iOS 需自签名）；Lumo 只有 Windows 和 Android，macOS/iOS 因原本就没有工程源码而无法提供。
