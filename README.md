# ATK-DLRK3568B V1.0 · CLRK3568B 2+32

正点原子 Linux 6.1 SDK v1.3.0，Buildroot，ARM64。使用已有 my-board 工程，生成瑞芯微升级包 update.img。

## 一键编译

打开 [RK3568 Buildroot](https://github.com/mini3006/project-atk-rk3568/actions/workflows/build.yml)，点 **Run workflow**，选 main，保留 **vm-request**，再点 **Run workflow**。仅仓库所有者的首次手动运行有效。重试请新建运行。

| 模式 | 执行位置 | 结果 |
| --- | --- | --- |
| vm-request | 已部署监听器的 Linux 虚拟机 | 全量构建并校验，在本地 releases/时间戳/ 归档 |
| vm-check | 同一虚拟机 | 只读检查 14 个文件、板型、U-Boot 和三份 DTB |
| runner-check | 可选独立 Runner | 在 Actions 中显示检查结果 |
| runner-image | 可选独立 Runner | 编译并上传公开 Artifact，保留 3 天 |

**默认模式的绿色对勾仅表示请求已提交。** 登录编译机并保持联网。空闲时每两分钟取一次最近 24 小时内的请求，最多读取最近 30 条。已有构建占用锁时等待下一轮。监听器只运行本地脚本，不执行来自 GitHub 的代码或命令，不需要令牌。仓库变更需审核后在本地重新部署。

查看日志时把 RUN_ID 替换为 Actions 运行网址末尾的数字。

```bash
systemctl --user list-timers atk-rk3568.timer
journalctl --user -u atk-rk3568.service -n 20
tail -f ~/.local/state/atk-rk3568/RUN_ID
# 最后一行 exit 0 表示成功。进入输出的 Release 目录检查
sha256sum -c SHA256SUMS
```

## 板级配置

从 01_atk_dlrk3568_automipi_hdmi_defconfig 派生。底板 LCD_ID 接 SARADC 通道 2。SDK 映射为 12 → 720×1280，341 → 1080×1920，702 → 800×1280，保留 HDMI。保留厂商双 RGMII、8 位 eMMC 和 DDR 初始化。2 GB RAM 由启动链识别，32 GB eMMC 使用原厂 GPT，rootfs 16 GiB，userdata 从 0x020B8000 扇区扩展。未针对未确认的屏幕或无线模块改引脚。

烧录前备份 eMMC，核实板本、串口启动日志和实际容量。update.img 用于 Rockchip 升级工具，不能当作裸盘镜像写入。首次启动检查 /etc/my-board-release、/proc/device-tree/model、内存、分区、双网口、屏显和触摸。在隔离网络中更改厂商默认密码后再联网。文件校验无法证明硬件已通过实测。

## 复用已有工程

将 BOARD_HOME 指向已准备好的 my-board 目录，里面需要 sdk、rk、build-my-board、logs 和已编译的 U-Boot/DTB。保留相邻 rk-sdk/host 下的开发工具。仓库未分发 SDK、厂商工具、缓存或原理图。

```bash
export BOARD_HOME=/absolute/path/to/my-board
bash scripts/build.sh local-check
bash scripts/install.sh
# 停止接收后续请求
# systemctl --user disable --now atk-rk3568.timer
```

迁移到同版本的干净 SDK 时，在新的 my-board/sdk 完成厂商检出和下载缓存准备。将 scripts 下的 create-board.py、rk、build-my-board、check.sh 复制到 my-board 根目录，进入该目录执行以下命令。生成器修改 Makefile 和多屏注册文件，只能在干净副本运行一次。rk 依赖原开发环境的 host/layer/usr、host/merged、用户命名空间和 CPU 0–2。

```bash
mkdir -p logs
chmod +x rk build-my-board check.sh
python3 create-board.py
./check.sh
```

board.sha256 固定已验证的板级文件。如果改动了设备树或配置，先审查差异并重做检查，再更新清单。全量构建会重建 sdk/output/firmware，请保留 releases 中的历史归档。

## 可选独立 Runner

仅在受隔离的可丢弃 Linux x64 编译机上使用，设置标签 atk-rk3568 和环境变量 BOARD_HOME，并提前准备上述工程。避免将日常开发机注册到公共仓库。runner-image 将公开固件和分区表，使用前须确认分发权限、密码、密钥和日志内容。默认 vm-request 不上传固件。
