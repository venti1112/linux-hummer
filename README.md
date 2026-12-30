# linux-hummer

OnePlus Ace 5 Pro（`hummer` / `PKR110`）Linux 7.4 构建与 Skyward 双系统打包仓库。

仓库由 GitHub Actions 工作流、Python 辅助脚本和 chroot 内脚本组成。工作流步骤直接写在 `.github/workflows/build.yml` 中，只有 Python 逻辑放在 `scripts/` 下；进入 Arch Linux ARM chroot 后执行 `packages/install-in-chroot.sh`。

## 目录

| 路径 | 内容 |
| --- | --- |
| `packages/hummer-firmware/` | 固件文件与 `PKGBUILD`，文件直接放在包目录的 `usr/lib/firmware/` 下 |
| `packages/hummer-kernel-modules/` | 模块包 `PKGBUILD`；内核模块由工作流传入，在 chroot 内解到包目录的 `usr/lib/modules/` |
| `packages/hummer-config/` | 配置文件和 `PKGBUILD`，`etc/`、`usr/` 直接放在包目录内 |
| `packages/install-in-chroot.sh` | chroot 内脚本：安装官方包、执行 `makepkg -si`、启用/屏蔽 systemd 单元 |
| `scripts/` | Python 辅助脚本：生成 boot/init_boot 镜像与 AVB footer、打包 Skyward zip |
| `initramfs/` | 第一阶段 `/init` 与静态 BusyBox 包 |
| `rootfs/` | 官方包列表和 `pacman.conf` |
| `config/kernel.fragment` | 内核尚未包含 `CONFIG_BLK_DEV_DM=y` 时的备用 fragment |
| `keys/` | Denial 仓库签名公钥 |

## 工作流

`ubuntu-26.04`：

- 用 Clang/LLVM（`LLVM=1`）构建内核、模块和 Hummer DTB。
- 生成 `boot.img`、`kernel-modules.tar.zst` 和内核元数据；模块 tar 只作为跨 job 的传输文件。

`ubuntu-26.04-arm`：

- 生成 `initramfs.cpio.lz4` 和 `init_boot.img`。
- 解包 Arch Linux ARM，把仓库的 `packages/`、模块传输包、`pacman.conf` 和 Denial 公钥放入 chroot。
- 只执行一次 `packages/install-in-chroot.sh`：
  - 初始化 keyring 并安装官方 Arch/Denial 包；
  - 在包目录中分别运行 `makepkg -si --noconfirm` 构建并安装 `hummer-firmware`、`hummer-config`、`hummer-kernel-modules`；
  - 配置 systemd 启停和 `alarm` 用户组。
- 用 `mkfs.ext4 -d` 生成 `rootfs.img`，再打包 `skyward-linux-hummer-*.zip`。

工作流中的 action 均固定为对应 GitHub Releases 的最新版本：

- `actions/checkout@v7.0.1`
- `actions/upload-artifact@v7.0.2`
- `actions/download-artifact@v8.0.2`
- `actions/cache@v6.1.0`

工作流不操作设备，也不使用 `qbootctl`；`critical unlock` 和槽位切换留给人工应急。
