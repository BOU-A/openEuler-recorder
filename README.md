# Screen Recorder

**简体中文** | [English](README.en.md)

一个轻量级、零额外依赖的 Linux X11 屏幕录制工具。

底层用 **ffmpeg 的 `x11grab`** 抓屏、**libx264** 编码，提供命令行和图形界面两种用法。
图形界面基于 **PyQt5**（发行版自带），适合 openEuler / UKUI 等桌面环境。

![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Platform](https://img.shields.io/badge/platform-Linux%20X11-lightgrey.svg)

---

## 为什么有这个项目

在 openEuler 24.03 LTS 上想录个屏，会遇到一个尴尬局面：

| 方案 | 问题 |
|------|------|
| `deepin-screen-recorder` | 在 **EPOL 源**里，默认未启用；且是 DDE 组件，会拖入一批 deepin-qt5 依赖 |
| `kylin-recorder` | 同样在 EPOL，绑定 Kylin 桌面栈 |
| `obs-studio` / `kazam` / `peek` | 官方源和 EPOL 里都**没有** |
| 现成 deb/rpm 包 | 跨发行版依赖地狱 |

于是就有了这个项目：**只要能跑 ffmpeg，就能录屏**。不绑任何桌面栈，不装任何 Python 第三方包，两个可读可改的脚本，出问题自己就能改。

> 本项目**不是**说 openEuler 没有录屏软件——EPOL 里确实有上面那两个。它们的代价是"绑定一整个桌面栈"，本项目的取舍是"只依赖 ffmpeg"。

---

## 特性

- 全屏录制，或自定义区域录制（`宽x高+X+Y`）
- 帧率可调（1–60 fps，默认 30）
- 可选录制系统声音（PulseAudio）
- 输出 H.264 MP4，`+faststart`，浏览器/手机都能直接播
- 图形界面：开始/停止、实时时长、系统托盘、播放、打开文件夹
- 命令行：后台录制 + 优雅停止，脚本可编排
- **零第三方 Python 依赖**（只要系统自带的 PyQt5 + ffmpeg）

---

## 依赖

| 依赖 | 说明 | openEuler 包名 |
|------|------|----------------|
| ffmpeg | 需支持 `x11grab` 与 `libx264` | `ffmpeg` |
| Python 3 + PyQt5 | **仅图形界面**需要 | `python3-qt5` |
| X11 | 显示服务器 | 系统自带 |

```bash
# openEuler / Fedora / RHEL 系
sudo dnf install ffmpeg python3-qt5

# Debian / Ubuntu
sudo apt install ffmpeg python3-pyqt5
```

> openEuler 24.03 LTS SP4 实测：`ffmpeg-6.1.1`、`python3-qt5-5.15.6` 均在 `everything` 源中，可直接安装。

---

## 安装

### 方式一：源码安装（推荐）

```bash
git clone https://github.com/BOU-A/openEuler-recorder.git
cd openEuler-recorder
./install.sh
```

默认装到 `~/.local`；`./install.sh --system` 装到 `/usr/local`（需 root）；
`./install.sh --uninstall` 卸载。

### 方式二：RPM 包

```bash
sudo dnf install ./openEuler-recorder-0.1.0-1.*.noarch.rpm
```

自行构建见 [packaging/build-rpm.sh](packaging/build-rpm.sh)。

### 方式三：手动

```bash
install -m 755 openEuler-recorder     ~/.local/bin/
install -m 755 openEuler-recorder-gui ~/.local/bin/
```

---

## 使用

### 图形界面

```bash
openEuler-recorder-gui
```

或在应用菜单里搜索 **"openEuler 录屏工具"**（英文界面搜 "openEuler Recorder"）。

| 功能 | 说明 |
|------|------|
| 文件名 | 可自定义，留空自动生成 `rec-日期时间.mp4` |
| 范围 | 全屏 / 自定义区域 |
| 帧率 | 1–60 fps |
| 音频 | 无声音 / 系统声音（PulseAudio） |
| 托盘 | 单击托盘图标可快捷开始/停止 |
| 播放最新 | 用 `ffplay` 播放刚录的视频 |

### 命令行

```bash
openEuler-recorder start                        # 录全屏，自动命名
openEuler-recorder start demo.mp4               # 指定文件名
openEuler-recorder start demo.mp4 1280x720+100+100   # 只录一块区域
openEuler-recorder stop                         # 停止（务必用它停，保证文件完整）
openEuler-recorder status                       # 查看状态
openEuler-recorder list                         # 列出录制文件
openEuler-recorder play                         # 播放最新
```

录制文件默认保存在 `~/Videos/Recordings/`。

| 命令 | 说明 |
|------|------|
| `start [文件名] [区域]` | 后台开始录制；区域格式 `WxH+X+Y` |
| `stop` | 发送 SIGINT 优雅收尾；超时自动升级 SIGTERM/SIGKILL |
| `status` | 进程、已录时长、当前文件大小 |
| `list` | 最近 20 个录制文件 |
| `play [文件名]` | 用 ffplay 播放 |

### 环境变量

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `SCREEN_RECORD_DIR` | `~/Videos/Recordings` | 输出目录 |
| `SCREEN_RECORD_FPS` | `30` | 帧率（仅 CLI） |
| `SCREEN_RECORD_AUDIO` | `0` | 设为 `1` 时同时录系统声音（仅 CLI） |
| `DISPLAY` | `:0` | X 显示 |

---

## 打包与分发

| 目标 | 文档 |
|------|------|
| 构建 RPM | [packaging/build-rpm.sh](packaging/build-rpm.sh) |
| 构建 AppImage | [packaging/appimage/build-appimage.sh](packaging/appimage/build-appimage.sh) |
| 发布到 openEuler EUR（个人 dnf 源） | [docs/EUR.md](docs/EUR.md) |
| 进入 openEuler 官方仓库 | [docs/openeuler-onboarding.md](docs/openeuler-onboarding.md) |

---

## 故障排查

**录出来是黑屏 / 只有光标**
Wayland 会话下 `x11grab` 只能抓到 XWayland 的窗口，抓不到整个桌面。
登录时切到 "X11" 会话即可。

**没有声音**
本项目用 PulseAudio 采集。PipeWire 系统需要 `pipewire-pulse` 兼容层；
在 `pavucontrol` 里把 `Monitor of ...` 设为默认输入源。

**装完菜单里点了没反应**
`install.sh` 会把桌面文件的 `Exec` 改成绝对路径。
如果手动安装的，检查 `~/.local/share/applications/openEuler-recorder-gui.desktop` 里的 `Exec` 是否存在该文件。

**`ffmpeg: command not found`**
openEuler 上 `ffmpeg` 在 `everything` 源里；若使用最小安装，确认该源已启用。

**录制中途关窗口，文件坏了**
CLI 请用 `openEuler-recorder stop` 停止；GUI 关窗口会先询问并优雅收尾。

---

## 目录结构

```
openEuler-recorder/
├── openEuler-recorder                      # 命令行版（bash）
├── openEuler-recorder-gui                  # 图形界面版（Python + PyQt5）
├── install.sh                         # 安装/卸载脚本
├── share/
│   ├── applications/openEuler-recorder-gui.desktop
│   └── icons/hicolor/scalable/apps/openEuler-recorder.svg
├── packaging/
│   ├── openEuler-recorder.spec           # RPM spec
│   ├── build-rpm.sh
│   └── appimage/build-appimage.sh
├── docs/
│   ├── EUR.md                         # 发到 openEuler EUR
│   └── openeuler-onboarding.md        # 进 openEuler 官方仓库
├── CHANGELOG.md
├── CONTRIBUTING.md
├── LICENSE
├── README.md
└── README.en.md
```

---

## 许可证

[MIT](LICENSE)
