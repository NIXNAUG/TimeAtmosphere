<p align="center">
  <img src="docs/icon.png" width="128" alt="TimeAtmosphere 图标">
</p>

<h1 align="center">TimeAtmosphere</h1>

<p align="center">
  全屏氛围时钟，时间精确到秒，天空与海面随一天的时间变化。<br>
  支持 Windows、macOS 和 Android。
</p>

<p align="center">
  <a href="https://github.com/NIXNAUG/TimeAtmosphere/releases/latest">下载</a> ·
  <a href="#功能">功能</a> ·
  <a href="#使用">使用</a> ·
  <a href="#自定义">自定义</a> ·
  <a href="#从源码构建">从源码构建</a>
</p>

![傍晚 17:36](docs/sunset.jpg)

| 早晨 | 白天 | 晚间 |
|:---:|:---:|:---:|
| ![早晨 07:12](docs/morning.jpg) | ![白天 12:20](docs/noon.jpg) | ![晚间 21:05](docs/night.jpg) |

## 下载

安装包在 [Releases](https://github.com/NIXNAUG/TimeAtmosphere/releases/latest) 页面。

| 平台 | 文件 | 系统要求 |
|:---|:---|:---|
| Windows | `TimeAtmosphere-windows-setup.exe` | Windows 10 或 11（64 位），需要 WebView2 运行时，Windows 11 自带 |
| macOS | `TimeAtmosphere-mac.dmg` | macOS 13 或更新版本，Apple 芯片与 Intel 通用 |
| Android | `TimeAtmosphere-android.apk` | Android 8.0 或更新版本 |

Windows 和 macOS 安装包没有代码签名，首次打开时系统会拦截：

- Windows：点“更多信息”，再点“仍要运行”。
- macOS：打开“系统设置 → 隐私与安全性”，点“仍要打开”。

## 功能

- **精确到秒。** 数字对准系统时钟的整秒更新，不依赖画面刷新，画面卡顿时读数也不会延迟。
- **位置固定。** 时间始终在屏幕水平正中，字宽一致，跳秒时不抖动。
- **随时间变化的画面。** 太阳和月亮的位置、天空颜色、星星与岸上灯光按当天的日出日落时间计算，月相与实际日期对应。
- **当日进度。** 顶部进度条显示一天走到哪里，只读，平时自动隐藏。
- **适配各种屏幕。** 从手机横屏到 32:9 带鱼屏，文字大小按屏幕比例计算。
- **适合常亮。** 运行时屏幕不休眠；时钟在垂直方向有幅度 0.8% 的缓慢漂移，减轻烧屏。
- **离线运行。** 不联网，字体随程序附带。

画面分六个时段，各有一句短句：

| 时段 | 时间 | 短句 |
|:---|:---|:---|
| 黎明 | 05:00 – 06:59 | 晨光熹微，万物初醒 |
| 早晨 | 07:00 – 09:59 | 一日之计在于晨 |
| 白天 | 10:00 – 16:59 | 阳光正好，微风不燥 |
| 傍晚 | 17:00 – 19:59 | 落日余晖，待你而归 |
| 晚间 | 20:00 – 22:59 | 夜幕降临，万家灯火 |
| 深夜 | 23:00 – 04:59 | 万籁俱寂，星河长明 |

## 使用

| 操作 | Windows / macOS | Android |
|:---|:---|:---|
| 显示进度条 | 移动鼠标 | 点一下屏幕 |
| 切换全屏 | `F` | 始终全屏 |
| 60 秒演示一整天 | `D`，再按一次停止 | 无 |
| 退出 | `Esc` | 返回键 |

接了多块屏幕时，默认显示在长宽比最大的一块上。Windows 版可以用启动参数 `--screen 2` 指定第二块。

不安装也可以使用：下载源码，用浏览器打开 `windows/web/index.html`。

## 自定义

三个平台共用同一个画面文件 `windows/web/index.html`，修改开头的常量后重新构建即可：

| 常量 | 含义 | 默认值 |
|:---|:---|:---|
| `LAT` | 所在地纬度，决定日出日落时间 | `22.3`（香港） |
| `NOON` | 当地正午的钟表时间，单位为小时 | `12.4` |
| `CLOCK_X` | 时钟中心的水平位置，0 为最左，1 为最右 | `0.5` |

调试时可以在网址后加参数：`?t=17:36:48` 定格在某一刻，`?at=19:59:50` 从某一刻开始走，`?day=60` 用 60 秒走完一天。

## 从源码构建

| 平台 | 命令 | 依赖 |
|:---|:---|:---|
| Windows | `./windows/build.sh` | Go 1.27、NSIS 3；首次构建前在 `windows/app` 运行 `go mod download` |
| macOS | `./mac/build.sh` | Xcode 命令行工具 |
| Android | `./android-sea/build.sh` | JDK、Android SDK（build-tools 34.0.0、platform android-34），并设置 `ANDROID_HOME` |

三个脚本都可以在 macOS 上运行，产物输出到 `dist/`。Android 脚本首次运行时会在 `~/.android/timeatmosphere-sea/` 生成签名密钥，请自行备份，不要提交到仓库。

### 实现

画面是一个不依赖框架的 HTML 文件，用 WebGL2 分两步绘制：先把天空和云渲染到低分辨率纹理，再绘制海面与倒影。各平台只有一层很薄的原生外壳，负责全屏、屏幕常亮和退出。

### 目录

```
windows/web/      画面与字体授权文件，三个平台共用
windows/app/      Windows 外壳（Go、WebView2）与安装脚本（NSIS）
windows/shell/    Windows 外壳的 C# 版本，需要 .NET 10 SDK，未用于发布
mac/              macOS 外壳（Swift、WKWebView）
android-sea/      Android 外壳（Java、WebView）
app/              Android 初版（Kotlin、Jetpack Compose）
assets/           图标原图
docs/             文档图片
```

## Android 初版

`app/` 是项目最初的 Android 应用，用 Kotlin 和 Jetpack Compose 编写，以渐变天空和粒子表现六个时段。它与现在的 Android 版是两个独立的应用，可以同时安装，安装包见 [v1.0](https://github.com/NIXNAUG/TimeAtmosphere/releases/tag/v1.0)。

构建需要 JDK 17 和 Android SDK 34。用 Android Studio 打开项目根目录，同步 Gradle 后运行即可。

## 许可

代码以 MIT License 发布。

画面使用的字体 Newsreader 和 Noto Serif SC 以 SIL Open Font License 1.1 授权，授权文件在 `windows/web/fonts/`。Windows 版使用的第三方组件及其许可随安装包附带，见安装目录中的 `THIRD-PARTY.txt`。

谢谢你能看到这里。
