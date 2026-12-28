# ATK-DLRK3568B V1.0 · CLRK3568B 2+32

[一键云编译](https://github.com/mini3006/project-atk-rk3568/actions/workflows/build.yml) · [固件下载](https://github.com/mini3006/project-atk-rk3568/releases/latest)

在 **RK3568 Cloud Build** 选择 **Run workflow → main → Run workflow**。GitHub 托管的 Ubuntu 24.04 x64 服务器启动 Ubuntu 22.04 编译容器。电脑和虚拟机可关机。独立的 Cloud environment check 只检查环境。

每次启动时会在 `release/rk3568-运行编号` 分支固定源码提交。构建期间不要删除该分支。通过校验后自动创建 `rk3568-运行编号-尝试次数` 标签和正式 Release。如果只有发布失败，可在一天内选择 **Re-run failed jobs** 复用固件。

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
