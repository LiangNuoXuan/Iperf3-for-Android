# 📱 Iperf3 for Android

基于 **Flutter** 开发的 Android 端 iperf3 网络测速工具，无需 root，开箱即用。

<p>
  <img src="https://img.shields.io/badge/platform-Android-green" alt="Platform">
  <img src="https://img.shields.io/badge/framework-Flutter-blue" alt="Flutter">
  <img src="https://img.shields.io/badge/license-BSD--3--Clause-orange" alt="License">
</p>

## ✨ 功能

- 🔌 输入服务器 IP / 端口，进行 iperf3 带宽测试
- 🖥️ 实时显示终端输出，查看测试详情
- ⏹️ 一键停止测试进程
- 📦 使用 arm64-v8a 架构二进制，适配现代 64 位设备

## 📥 下载安装

前往 [**Releases**](https://github.com/LiangNuoXuan/Iperf3-for-Android/releases) 页面，
下载 `app-arm64-v8a-release.apk` 直接安装即可。

> 需要在 Android 8.0+ 设备上允许"安装未知来源应用"。

## 🚀 使用方法

1. 在服务器端启动 iperf3 服务：`iperf3 -s`
2. 打开本应用，输入服务器 IP 地址
3. 点击开始，查看实时带宽测试结果

## 🛠️ 本地构建

```bash
# 克隆仓库
git clone https://github.com/LiangNuoXuan/Iperf3-for-Android.git
cd Iperf3-for-Android

# 获取依赖
flutter pub get

# 编译 release APK(按架构拆分)
flutter build apk --release --split-per-abi
```

产物路径：`build/app/outputs/flutter-apk/app-release.apk`

## 📋 依赖

| 组件           | 说明                      | 来源                                                                        |
| -------------- | ------------------------- | --------------------------------------------------------------------------- |
| iperf3         | 网络性能测试工具          | [esnet/iperf](https://github.com/esnet/iperf)                               |
| Android 二进制 | 预编译的 arm64-v8a 二进制 | [davidBar-On/android-iperf3](https://github.com/davidBar-On/android-iperf3) |

## 📄 许可

本项目基于 **[BSD 3-Clause License](LICENSE)** 开源。

本应用内嵌 **iperf3** 二进制文件，iperf3 版权归 ESnet / Lawrence Berkeley 
National Laboratory 所有，同样基于 BSD 3-Clause 许可分发，
完整声明见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

## 🙏 致谢

- [iperf3](https://github.com/esnet/iperf) — ESnet 出品的优秀网络测试工具
- [android-iperf3](https://github.com/davidBar-On/android-iperf3) — 提供了 Android 平台的编译支持
- [Flutter](https://flutter.dev) — 跨平台 UI 框架
