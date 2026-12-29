# ATK-DLRK3568B V1.0 · CLRK3568B 2+32

[一键云编译](https://github.com/mini3006/project-atk-rk3568/actions/workflows/build.yml) · [固件下载](https://github.com/mini3006/project-atk-rk3568/releases/latest)

在 **RK3568 Cloud Build** 选择 **Run workflow → main → Run workflow**。GitHub 托管的 Ubuntu 24.04 x64 服务器启动 Ubuntu 22.04 编译容器。电脑和虚拟机可关机。独立的 Cloud environment check 只检查环境。

## 增量构建

默认使用 GitHub Actions 缓存，成功后发布正式版。无需保留本地虚拟机的 SDK 临时目录。

| Run workflow 选项 | 默认 | 用法 |
| --- | --- | --- |
| 强制全量构建 | 关 | 开启后绕过缓存，既不读取也不写入，适合排查构建差异 |
| 校验通过后发布到 Releases | 开 | 关闭后仍执行编译和校验，生成保留一天的 Actions 固件附件，不创建分支或发布版本 |

缓存按组件复用。打开运行摘要，查看 Recovery 和 packages 的命中情况。

- `system-cache` 复用经过验证的 boot、DTB、包含匹配内核模块的 rootfs 及其校验工具。仍编译 U-Boot，重新打包并校验固件。
- `component-cache` 复用 Recovery 镜像或 Buildroot 的 Qt、工具链等依赖。未命中系统缓存时会继续编译内核和剩余软件包。
- `compile` 从 SDK 构建该组件。首次构建、配置变动或缓存被清理时可能需要数小时。

提交到 `overlay/` 的文件会复制进 my-board 的根文件系统覆盖目录。例如 `overlay/etc/product.conf` 对应板端 `/etc/product.conf`。这类修改使系统缓存失效，仍可复用依赖和 Recovery。不要提交密钥或其他私密文件，也不要覆盖板型标识。板级校验清单、板型生成器、工具链环境和 SDK 恢复脚本等发生变更时，三类缓存全部失效。仅修改 README 不影响缓存。详细规则见 [cache-keys.py](scripts/cache-keys.py)。

缓存只存加密文件，按精确键匹配。GitHub 可能清理长期未访问或超过容量的缓存。详见 [GitHub 缓存策略](https://docs.github.com/en/actions/reference/workflows-and-actions/dependency-caching#usage-limits-and-eviction-policy)。需要重建某项缓存时，在 Actions → Caches 删除对应的 atk-v1 条目，再运行默认构建。改变构建输入或归档格式时同步更新缓存键。

发布构建会在 `release/rk3568-运行编号` 分支固定源码提交。构建期间不要删除该分支。通过校验后自动创建 `rk3568-运行编号-尝试次数` 标签和正式 Release。如果只有发布失败，可在一天内选择 **Re-run failed jobs** 复用固件。

## 构建和发布

1. 恢复 SDK v1.3.0 离线快照与 Buildroot 下载缓存。预发布 sdk-1.3.0-encrypted 中的 68 个分卷是加密的构建依赖，不可烧录。解密需要仓库 Actions Secret `ATK_SDK_KEY`，仅由恢复步骤读取。
2. 从厂商 01 自动 MIPI + HDMI 配置生成 my-board，核对 14 个板级文件。保留双 RGMII、8 位 eMMC 和厂商 DDR 初始化。SARADC 通道 2 的 12、341、702 分别选择 720×1280、1080×1920、800×1280。
3. 并行构建 Recovery 和 Buildroot 依赖。中间产物加密后通过 Actions Artifacts 传递，保留一天。整包任务构建 U-Boot、Linux 6.1、其余 Buildroot 包和 update.img，检查三份 DTB、RKFW 标记、Recovery、分区表、主机名和板级文件。根文件系统由同版本的 Buildroot e2fsprogs 校验。
4. 独立发布任务验证压缩及原始镜像的 SHA-256，上传到草稿后公开为正式 Release。任务失败时不会把草稿设为最新版本。

默认仅允许仓库所有者在 main 手动运行，或由所有者推送 build-* 标签。每个编译任务独立计时，上限为 355 分钟。工作盘使用 Btrfs 压缩。删除 SDK 预发布或更换密钥会导致快照无法恢复。旧的本地脚本仅供历史工程参考，云构建不调用它们。

## 下载与校验

下载同一正式 Release 的全部附件，在 Linux 下运行以下命令。仅当镜像分卷时才执行第一行的拼接。

```bash
if [ -f update.img.zst.part-000 ]; then cat update.img.zst.part-* > update.img.zst; fi
sha256sum -c SHA256SUMS
zstd -d update.img.zst
sha256sum -c update.img.sha256
```

Windows 可用 7-Zip 解压单个 zst 文件，用 PowerShell 的 `Get-FileHash update.img` 对照 update.img.sha256。通过 Rockchip 升级工具使用 update.img，切勿按裸盘镜像写入。32 GB eMMC 保留原厂 GPT，rootfs 16 GiB，userdata 自 0x020B8000 扇区扩展。

烧录前备份 eMMC，核对板本、内存、存储、屏幕和分区。上板后先在隔离网络修改厂商默认密码，检查串口、网络、触摸及显示。构建通过不代表已完成上板测试。
