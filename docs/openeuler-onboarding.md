# 进入 openEuler 官方仓库：完整路径与材料清单

本文只回答一个问题：**怎么让 `dnf install openEuler-recorder` 从 openEuler 官方仓库装上**。
如果你只想让用户先能用，走 EUR 就够了（见 [EUR.md](EUR.md)）；本文讲的是官方仓库这条路。

> **时效提示**：openEuler 社区基础设施做过迁移，网上大量旧教程已经失效。
> 代码托管平台已从 Gitee 迁移至 AtomGit（<https://atomgit.com/openeuler/community>）。
> 旧文档里的 <https://build.openeuler.org/> 现已 403，实际构建走 EulerMaker
> （<https://eulermaker.openeuler.openatom.cn/>）。

## 1. 全局路线图

| 阶段 | 你要做的事 | 入口 | 产出 |
| --- | --- | --- | --- |
| 0 | 注册 AtomGit 账号 | <https://atomgit.com> | 可登录的账号 |
| 1 | 签 CLA | <https://clasign.osinfra.cn/sign/6983225bdcbb19710248ccf0?lang=zh> | 账号与 openEuler 组织关联 |
| 2 | 提交建仓申请 Issue | <https://atomgit.com/openeuler/community/issues>（选"创建仓库申请"模板） | 待审批的 Issue |
| 3 | 自助申请（并行可用） | <https://software-pkg.openeuler.openatom.cn/zh/apply-package> | 审批状态流转 |
| 4 | 等 owner 审批 + TC/SIG maintainer 合入 | Issue 评论区 | Issue 关闭，仓库自动创建 |
| 5 | 提交 spec 到 src-openeuler 同名仓 | 新建的仓库 | 一个 PR |
| 6 | PR 通过评审合入 | PR | 进入 openEuler:Factory 构建 |

## 2. 第 1 步：先签 CLA（不签什么都做不了）

签署地址：

<https://clasign.osinfra.cn/sign/6983225bdcbb19710248ccf0?lang=zh>

用 AtomGit 账号登录后按页面提示签署即可。**未签署时提交的 PR 会被打上
`openeuler-cla/no` 标签并阻断合入**，表现为 CI 检查不通过、评审无法推进。
这个标签不是代码问题，签完 CLA 后重新触发检查即可。

## 3. 第 2 步：提交建仓申请 Issue

入口：<https://atomgit.com/openeuler/community/issues>

点"新建 Issue"，模板选 **"创建仓库申请"**。仓库名与软件包名保持一致，
即 `openEuler-recorder`。

权威流程文档（提交前请通读一遍）：

<https://atomgit.com/openeuler/community/blob/master/zh/contributors/create-package.md>

### 3.1 可直接粘贴的 Issue 正文模板

```text
【创建仓库申请】openEuler-recorder

一、软件包名
openEuler-recorder

二、所属 SIG 建议
建议 sig-UKUI（备选 sig-epol）。

理由：
1. 本软件是 X11 桌面录屏工具，图形界面基于 PyQt5，属于桌面环境直接面向用户的
   应用，功能上与 UKUI 桌面自带的截图/录屏能力互补，归 sig-UKUI 便于统一维护
   桌面体验与依赖版本（python3-qt5）。
2. 若评审认为它更接近"桌面之外的工具类软件"，也可归 sig-epol（Extra Packages
   for openEuler）：sig-epol 承接的是主仓之外、社区维护的额外软件包，本软件
   体量小（一个 bash 脚本 + 一个 PyQt5 脚本，noarch，无编译），符合 epol 的定位。

三、上游地址
https://github.com/BOU-A/openEuler-recorder

四、许可证
MIT（LICENSE 中版权人为 BOUA）

五、依赖
运行依赖：ffmpeg（x11grab 抓屏 + libx264 编码 + pulse 音频）、python3-qt5（PyQt5 界面）。
构建依赖：仅 rpm-build，无编译步骤（BuildArch: noarch）。
openEuler 24.03 LTS 的 everything 源已提供上述依赖，实测版本为 ffmpeg-6.1.1-32.oe2403sp4、
python3-qt5-5.15.6-4.oe2403sp4，无需额外引入新依赖。

六、为何需要
1. openEuler 桌面（UKUI 等）当前缺少开箱即用的录屏工具，用户需自行编译或从
   第三方源安装 ffmpeg 前端。
2. 本工具零额外 Python 依赖，仅调用系统 ffmpeg，包体极小（< 50 KB），维护成本低。
3. 提供命令行与图形界面两种形态，覆盖脚本化录制与普通用户操作两类场景。
4. 已在 openEuler 24.03 LTS SP4 上完成功能验证（全屏/区域录制、PulseAudio 录音、
   系统托盘）。

七、其他
仓库根目录已包含 packaging/openEuler-recorder.spec（openEuler/Fedora 通用）、
packaging/build-rpm.sh（一键出包）、share/icons 与 desktop 文件，
可直接用于 src-openeuler 建仓后的首次提交。
```

## 4. 第 3 步：自助申请入口（可与 Issue 并行）

<https://software-pkg.openeuler.openatom.cn/zh/apply-package>

在这个页面填写软件包名、上游地址、许可证等信息提交申请。状态机是三段式：

```text
审批中  →  创建软件仓库中  →  完成
```

- **审批中**：等待 SIG owner 处理
- **创建软件仓库中**：审批通过，平台正在自动建仓
- **完成**：src-openeuler 下已出现同名仓库，可以提 PR 了

状态停在"审批中"超过一周属于正常排队，可以在对应 Issue 里礼貌 ping 一下
SIG maintainer，不要重复提交申请。

## 5. 第 4 步：审批与合入规则

建仓申请的审批规则原文：

> 至少一位 owner 成员同意，且无 owner 成员反对；只有 TC 成员和该 SIG maintainer
> 可以执行合入。

也就是说：

- 普通贡献者的 `+1` 不算数，必须是 **owner 成员**同意
- 任何一位 owner 反对都会卡住
- 最终执行合入（merge）的只能是 **TC 成员**或**该 SIG 的 maintainer**

合入之后，平台会自动做两件事：

1. 在 **src-openeuler** 组织下创建同名仓库（`src-openeuler/openEuler-recorder`）
2. 在 **EulerMaker** 上创建 **openEuler:Factory** 工程

## 6. 第 5 步：提 PR 到 src-openeuler

仓库建好后，把 `packaging/openEuler-recorder.spec` 按 src-openeuler 的目录约定提交
（spec 放仓库根目录，源码包由构建系统按 Source0 拉取）。

PR 的合入条件是固定的两步：

1. 至少一个 **`/lgtm`** 才能 **`/approve`**
2. 有 `/approve` 之后才会进入合入队列

常用指令：

```text
/lgtm       # 评审通过（至少一个才允许 approve）
/approve    # 批准合入
/check-cla  # 检查 CLA 状态
```

如果 PR 上出现 `openeuler-cla/no` 标签，回到第 2 节补签 CLA。

## 7. 第 6 步：构建

**旧文档里的 <https://build.openeuler.org/> 现已 403，不要再用。**
实际构建走 EulerMaker：<https://eulermaker.openeuler.openatom.cn/>

合入后 `openEuler:Factory` 工程会自动触发构建，在 EulerMaker 上可以看到
各架构的构建结果与日志。

## 8. SPEC 提交前自查清单

提交 PR 之前逐条打勾，能省掉至少一轮评审往返：

- [ ] `Name` 与仓库名一致：`openEuler-recorder`
- [ ] `Version` / `Release` 正确，`Release` 为 `1%{?dist}`，`%changelog` 有对应条目
- [ ] `License` 是 SPDX 标识符 `MIT`，且 `%files` 里有 `%license LICENSE`
- [ ] `URL` 已把占位符 `https://github.com/BOU-A/openEuler-recorder` 替换成真实地址
- [ ] `Source0` 可访问：`%{url}/archive/v%{version}.tar.gz` 对应的文件真实存在
- [ ] `%autosetup -n %{name}-%{version}` 与 tarball 顶层目录名一致
- [ ] `BuildArch: noarch`（本包无编译产物）
- [ ] `Requires` 用 `Requires` 而非 `Recommends`，保证装完即用：`ffmpeg`、`python3-qt5`
- [ ] `%install` 使用 `install -Dm755` / `-Dm644`，不出现 `cp -r` 之类的粗暴拷贝
- [ ] `%files` 覆盖全部安装路径，没有 `%{_bindir}/*` 这类通配
- [ ] 安装路径符合 FHS：可执行文件在 `/usr/bin`，desktop 在 `/usr/share/applications`，
      图标在 `/usr/share/icons/hicolor/scalable/apps`，文档在 `/usr/share/doc/openEuler-recorder`
- [ ] desktop 文件里 `Exec` 是程序名而非绝对路径，`Icon` 与安装的图标名一致
- [ ] 没有 `BuildRequires` 里写死版本号、没有网络访问、没有 `%post` 脚本
- [ ] 用 `rpmlint packaging/openEuler-recorder.spec` 自查无 error
- [ ] 在 openEuler 24.03 LTS 容器里用 `build-rpm.sh` 实际构建过一次并装上验证

## 9. 常见卡点

| 卡点 | 现象 | 处理 |
| --- | --- | --- |
| 没签 CLA | PR 带 `openeuler-cla/no`，CI 红 | 去第 2 节的链接签署，重新触发检查 |
| 找错平台 | 打开 `build.openeuler.org` 得到 403 | 用 EulerMaker：<https://eulermaker.openeuler.openatom.cn/> |
| 在 Gitee 找仓库 | Gitee 上找不到 community 仓 | 已迁到 AtomGit：<https://atomgit.com/openeuler/community> |
| 审批一直不动 | 状态停在"审批中" | 在 Issue 里 @ 对应 SIG maintainer，别重复提交 |
| 只有 +1 没有 owner 同意 | 合入按钮灰的 | 规则要求至少一位 owner 成员同意 |
