## What changed

<!-- 一句话说清改了什么。多个不相关的改动请拆成多个 PR。 -->

## Why

<!-- 解决什么问题？关联的 issue：Fixes #123 -->

## How tested

<!-- 贴命令和关键输出，不要只写「测过了」 -->

```text
$ bash -n openEuler-recorder
$ ./openEuler-recorder start smoke.mp4 && sleep 5 && ./openEuler-recorder stop
```

- 环境（发行版 / 桌面 / X11 或 Wayland / ffmpeg 版本）：

## Checklist

- [ ] `bash -n openEuler-recorder` 与 `bash -n install.sh` 通过（改了脚本的话）
- [ ] 图形界面能启动，并完成一次录制与回放（改了 GUI 的话）
- [ ] `CHANGELOG.md` 已更新
- [ ] 没有新增运行时依赖
- [ ] 没有改动安装路径布局
