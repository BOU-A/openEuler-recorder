# 发布到 openEuler EUR（用户仓库）

本文说明如何把 openEuler-recorder 发布到 **openEuler EUR**（openEuler User Repo），
让用户用一条 `dnf` 命令就能装上。

- EUR 入口：<https://eur.openeuler.openatom.cn/coprs/>
- EUR 是 Copr 的一个实例：每个账号对应一个命名空间，命名空间下可以建多个项目（copr），
  每个项目再挂若干 chroot（发行版 + 架构）的构建任务。
- 发布产物就是 `packaging/build-rpm.sh --srpm` 生成的源码包。

## 1. 前置条件

| 事项 | 说明 |
| --- | --- |
| openEuler ID | EUR 用 openEuler 统一账号登录，没有账号要先注册 |
| 源码包 | `openEuler-recorder-0.1.0-1.<dist>.src.rpm` |
| 许可证 | MIT，随包携带 `LICENSE` |
| 运行依赖 | `ffmpeg`、`python3-qt5`；openEuler 24.03 LTS 的 everything 源已提供，实测版本为 `ffmpeg-6.1.1-32.oe2403sp4`、`python3-qt5-5.15.6-4.oe2403sp4` |

## 2. 生成 src.rpm

在仓库根目录执行：

```bash
./packaging/build-rpm.sh --srpm
```

脚本做的事情：把工作树（或 `git archive HEAD`）打成 `v0.1.0.tar.gz`、复制到
`~/rpmbuild/SOURCES`、把 spec 复制到 `~/rpmbuild/SPECS`，然后跑 `rpmbuild -bs`。

产物路径形如：

```text
~/rpmbuild/SRPMS/openEuler-recorder-0.1.0-1.<dist>.src.rpm
```

> **发布前必须替换占位符**：仓库里的 `packaging/openEuler-recorder.spec` 中
> `URL: https://github.com/BOU-A/openEuler-recorder` 是占位符，发布前请换成真实仓库地址：
>
> ```bash
> sed -i 's|https://github.com/BOU-A/openEuler-recorder|<你的仓库地址>|g' packaging/openEuler-recorder.spec
> ```
>
> 走"上传 src.rpm"路线时，源码已经打进 src.rpm，构建不依赖外网抓取，占位符不影响
> 能否构建成功；但二进制包的元数据里会记录这个 URL，正式发布前仍应替换。

## 3. 注册 / 登录 openEuler ID

1. 打开 <https://eur.openeuler.openatom.cn/coprs/>
2. 右上角登录，会跳到 openEuler 统一认证；没有账号先注册
3. 首次登录会让你确认用户名。**这个用户名就是用户侧
   `dnf copr enable <用户名>/openEuler-recorder` 的前半段**，取个好记的并记下来

## 4. 新建项目

登录后访问 <https://eur.openeuler.openatom.cn/coprs/new/>。

> **实测结论（照抄，别再猜）**：未登录访问 `/coprs/new/` 返回 **404**，
> 新建项目的按钮只有登录后才可见。打开这个地址看到 404，先检查登录状态，
> 而不是怀疑地址写错。

表单关键字段（字段名以页面实际显示为准）：

| 字段 | 建议值 |
| --- | --- |
| Project name | `openEuler-recorder` |
| Chroots | 勾选 openEuler 24.03 LTS 对应的 chroot（x86_64、aarch64 各一个） |
| Description | 例如：`Lightweight X11 screen recorder built on ffmpeg x11grab` |
| Instructions | 用户侧安装说明，可留空，稍后补 |

## 5. 上传源码包并触发构建

两种方式任选其一。

### 方式 A：上传 src.rpm（推荐，最省事）

1. 进入项目页 → `Builds` → `New Build`
2. 选择上传 SRPM 的方式，上传第 2 步生成的 `.src.rpm`
3. 提交后任务自动排队

源码包已经把 spec 和源码 tarball 一起打进去了，因此这条路线不依赖外网可达，
最不容易失败。

### 方式 B：配置 SCM

1. `Builds` → `New Build` → 选择 `SCM`
2. 填仓库地址（即 `https://github.com/BOU-A/openEuler-recorder` 替换后的真实地址）与分支，
   spec 路径填 `packaging/openEuler-recorder.spec`
3. 如果你的发布流程是先发 GitHub Release，请确认 Release 附带的源码包名是
   `v0.1.0.tar.gz`：spec 里 `Source0` 是 `%{url}/archive/v%{version}.tar.gz`，
   Copr 会按这个 URL 去抓源码，名字对不上会直接失败

SCM 方式的好处是版本更新只需推 tag，坏处是构建机要能访问你的仓库。

## 6. 等构建

项目页的 `Builds` 列表会显示每个 chroot 的状态。构建成功后会变成
`succeeded`，点进去可以看 `build.log`。失败时优先看日志最后 30 行，
常见原因：

| 现象 | 原因 | 处理 |
| --- | --- | --- |
| `Source0 not found` / 404 | 占位符没替换，或 Release 里没有 `v0.1.0.tar.gz` | 替换 URL，或改用方式 A 上传 src.rpm |
| `nothing provides ffmpeg` | 选的 chroot 里没有 ffmpeg | 换 openEuler 24.03 LTS 的 chroot |
| `nothing provides python3-qt5` | chroot 是精简版或版本不对 | 同上，确认 chroot 是 24.03 LTS |
| `%autosetup` 找不到目录 | tarball 顶层目录不是 `openEuler-recorder-0.1.0` | 用 `build-rpm.sh` 重新打包，不要手工 `tar czf` |

## 7. 用户侧安装

把下面这段直接给用户：

```bash
# 1. 装上 copr 插件（openEuler 的 dnf 默认可能没带）
sudo dnf install -y dnf-plugins-core

# 2. 启用仓库
sudo dnf copr enable <你的openEuler ID>/openEuler-recorder

# 3. 安装
sudo dnf install -y openEuler-recorder
```

验证：

```bash
rpm -qi openEuler-recorder      # 看版本、许可证、依赖
openEuler-recorder                # 不带参数会打印用法
openEuler-recorder-gui            # 打开图形界面
```

卸载：

```bash
sudo dnf remove openEuler-recorder
sudo dnf copr disable <你的openEuler ID>/openEuler-recorder
```

## 8. 更新版本

1. 改 `packaging/openEuler-recorder.spec` 的 `Version`，`Release` 回到 `1`
2. 重新跑 `./packaging/build-rpm.sh --srpm`
3. 回到 EUR 项目页新建一次构建，上传新的 src.rpm

EUR 会保留历史构建，用户 `dnf update` 会自动拿到新版本。

## 9. 和官方仓库的关系

EUR 是"用户仓库"，属于社区自助发布，不经过 SIG 评审，也不进官方镜像。
如果要进 openEuler 官方仓库，请看 [openeuler-onboarding.md](openeuler-onboarding.md)。
两者可以并行：先上 EUR 让用户能装，再走官方流程。
