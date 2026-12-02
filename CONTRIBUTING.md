# 贡献指南 / Contributing

感谢你愿意改进这个项目。它刻意保持很小——两个脚本、一个安装脚本、一份打包配置——所以改动通常也很小。下面几条约定是为了让 review 快一点。

## 开始之前 / Before You Start

- 动手前先搜一遍 issue，包括已经关闭的。同一个 bug 被追两遍对谁都没好处。
- 小改动（错别字、文档、一眼能看出的 bug）直接开 PR 就行。
- 大改动（新依赖、改命令行参数、改环境变量、改安装路径、重构 GUI）请先开 issue 说清楚动机，避免写完被否。

## 提交 Issue / Filing an Issue

请用仓库里的模板：[`.github/ISSUE_TEMPLATE/bug_report.yml`](.github/ISSUE_TEMPLATE/bug_report.yml) 和 [`.github/ISSUE_TEMPLATE/feature_request.yml`](.github/ISSUE_TEMPLATE/feature_request.yml)。

Bug 报告请务必带上：

| 信息 | 怎么拿 |
|---|---|
| 发行版与版本 | `cat /etc/openEuler-release` |
| 桌面环境 | UKUI / GNOME / KDE / 其他 |
| 会话类型 | `echo $XDG_SESSION_TYPE`（X11 还是 Wayland） |
| ffmpeg 版本 | `ffmpeg -version` 的第一行 |
| 复现步骤 | 具体命令或点击顺序 |

日志方面：命令行版把 `ffmpeg` 的输出写到 `$XDG_RUNTIME_DIR` 下的日志文件（该变量未设置时退回 `/tmp`），录制文件在 `~/Videos/Recordings/`；图形界面版**不写日志**，请在终端里启动 `openEuler-recorder-gui`，把终端输出贴上来。录制意外结束时 GUI 会弹窗显示 `ffmpeg` 输出的最后一段，那段也很有用。

一个 issue 只讲一件事。顺手夹带的问题通常会被要求拆开。

## 提交 PR / Pull Request

### 流程

1. Fork 本仓库。
2. 从 `main` 拉一个分支，分支名用 `类型/简短描述`：`fix/tray-icon-crash`、`feat/audio-device-select`、`docs/readme-en`。
3. 提交，commit message 见下。
4. 推到你的 fork，开 PR，按模板填写 What changed / Why / How tested。
5. 一个 PR 只做一件事。格式化、重构、功能混在一起会显著拖慢 review。

### Commit Message

用 [Conventional Commits](https://www.conventionalcommits.org/)：`<type>(<scope>): <subject>`。

| type | 用途 |
|---|---|
| `feat` | 新功能 |
| `fix` | 修 bug |
| `docs` | 只改文档 |
| `refactor` | 不改行为的重构 |
| `chore` | 构建、脚本、杂项 |
| `test` | 测试相关 |

scope 建议用 `cli`、`gui`、`install`、`docs`、`pkg`。示例：

```text
fix(cli): keep the state file when ffmpeg fails its liveness check
feat(gui): remember the last used region between sessions
docs(readme): document the RPM install path
```

subject 用祈使句、小写开头、不加句号。正文说明「为什么」，而不是重复「改了什么」。

## 代码风格 / Code Style

### Bash（`openEuler-recorder`、`install.sh`、`packaging/build-rpm.sh`）

- 保持 `set -euo pipefail`，新逻辑要能在失败时干净退出。
- 变量一律加引号：`rm -f "$STATE_FILE"`，不是 `rm -f $STATE_FILE`。
- 4 空格缩进，与现有文件一致。
- 只用 bash 内建与常见 coreutils，**不要引入新的运行时依赖**——这是项目的卖点。
- 提交前用 [ShellCheck](https://www.shellcheck.net/) 过一遍（`shellcheck openEuler-recorder install.sh`）。有意的告警可以用 `# shellcheck disable=SCxxxx` 加注释说明。

### Python（`openEuler-recorder-gui`）

- 遵循 PEP 8：4 空格缩进，函数与类之间两个空行。
- 只依赖 PyQt5 与标准库。**不要引入 pip 包**，openEuler 上装不上的依赖会直接毁掉这个项目。
- 界面文案保持中文，与现有字符串一致；不要混用中英文标签。
- 保持单文件可运行（`python3 openEuler-recorder-gui` 直接跑起来），不要拆成包。
- 长任务不要阻塞 UI 线程；录制已经在用 `QProcess`，新的外部调用也照这个来。

### 通用

- 不要改安装路径布局（`/usr/bin`、`/usr/share/applications`、`/usr/share/doc` 等），打包依赖它。
- 不要顺手重排整个文件。diff 越小越好。

## 本地测试 / Testing Locally

提交前至少跑一遍：

```bash
# 语法检查
bash -n openEuler-recorder
bash -n install.sh
python3 -m py_compile openEuler-recorder-gui

# 命令行冒烟测试（输出到临时目录，别污染 ~/Videos）
export SCREEN_RECORD_DIR=/tmp/rec-test
./openEuler-recorder start smoke.mp4
sleep 5
./openEuler-recorder status
./openEuler-recorder stop
ffprobe -v error -show_entries format=duration -of csv=p=0 /tmp/rec-test/smoke.mp4

# 区域录制：确认尺寸确实是 1280x720
./openEuler-recorder start area.mp4 1280x720+100+100
sleep 3
./openEuler-recorder stop
ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 /tmp/rec-test/area.mp4

# 非法区域应当直接报错退出，而不是起一个坏掉的 ffmpeg
./openEuler-recorder start bad.mp4 1280by720 ; echo "exit=$?"

# 系统声音（需要 PulseAudio）
SCREEN_RECORD_AUDIO=1 ./openEuler-recorder start audio.mp4
sleep 3
./openEuler-recorder stop
```

图形界面要手动过一遍：

1. `python3 openEuler-recorder-gui` 能起来，不报 `ModuleNotFoundError`。
2. 开始录制后计时器在走、设置项变灰。
3. 停止后状态行显示文件名和大小，点「播放最新录制」能播。
4. 录制中关窗口会弹确认框。
5. 托盘图标单击能开始/停止（没有托盘的环境可以跳过）。
6. 故意填一个非法区域，应当弹「输入错误」而不是崩掉。

测完删掉临时目录（`rm -rf /tmp/rec-test`），别把 mp4 提上来（`.gitignore` 已经忽略，但别依赖它）。

## 构建 RPM / Building the RPM

仓库里没有需要编译的东西，spec 只做文件安装。推荐用辅助脚本：

```bash
./packaging/build-rpm.sh
rpm -qlp ~/rpmbuild/RPMS/*/*.rpm                  # 确认文件清单
rpm -q --requires -p ~/rpmbuild/RPMS/*/*.rpm      # 确认 ffmpeg / python3-qt5
```

改 spec 时的要点：

- `Requires: ffmpeg` 与 `Requires: python3-qt5`，用 Requires 而不是 Recommends，保证 `dnf install` 一次就能用。
- `%install` 段必须复现固定布局：两个脚本进 `/usr/bin`，桌面条目进 `/usr/share/applications`，图标进 `/usr/share/icons/hicolor/scalable/apps`，文档由 `%doc` 落到 `/usr/share/doc/openEuler-recorder/README.md`。
- 包名 `openEuler-recorder`，版本与 `CHANGELOG.md` 保持一致。

有条件的话在干净容器里 `dnf install` 一遍，再跑一次录屏，确认没有漏装的依赖。

## Signed-off-by（DCO）

**不强制。** 如果你愿意，用 `git commit -s` 在 commit 末尾加一行：

```text
Signed-off-by: Your Name <you@example.com>
```

它表示你有权按本项目的许可证提交这份代码。名字和邮箱要真实、与 `git config` 一致。

## 许可证归属 / Licensing

本项目以 **MIT** 发布，版权人为 **BOUA**（见 [LICENSE](LICENSE)）。**你提交 PR 即表示同意你的贡献以同样的 MIT 条款发布。**

请不要粘贴来源不明或许可证不兼容（GPL、专有代码等）的代码片段。从别处借用的思路或代码请在 PR 里注明出处。
