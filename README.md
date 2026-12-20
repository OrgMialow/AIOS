# AIOS 2.2 — U 盘启动的本地 AI 系统

插上 U 盘开机即用的本地 AI 系统：**Linux 5.15 + Qwen3.5-9B Q8_0 + 联网搜索 + 完整开发终端**。

> 注意：不是把压缩包拷进 U 盘，而是解压后把里面的 `AIOS-2.2-USB.img` 整盘写入 U 盘。

## 下载

- **官网直连（推荐）**：[os.natity.org/#aios](https://os.natity.org/#aios) · [AIOS-2.2-USB-Pack.zip](https://os.natity.org/dl/AIOS-2.2-USB-Pack.zip)
- **GitHub Release（分卷下载）**：[v2.2](https://github.com/OrgMialow/AIOS/releases/tag/v2.2)

GitHub Release 单个文件上限 2 GB，所以完整压缩包（10,784,899,464 字节 / 约 10.78 GB）被切成 6 个分卷：

```text
AIOS-2.2-USB-Pack.zip.part0   （1.80 GB）
AIOS-2.2-USB-Pack.zip.part1   （1.80 GB）
AIOS-2.2-USB-Pack.zip.part2   （1.80 GB）
AIOS-2.2-USB-Pack.zip.part3   （1.80 GB）
AIOS-2.2-USB-Pack.zip.part4   （1.80 GB）
AIOS-2.2-USB-Pack.zip.part5   （1.78 GB）
```

### 还原分卷（Windows）

把 6 个分卷下载到同一个文件夹，打开 PowerShell 运行：

```powershell
powershell -ExecutionPolicy Bypass -File .\release\join-parts.ps1
```

脚本会按顺序拼接出 `AIOS-2.2-USB-Pack.zip` 并校验 SHA-256。

### 还原分卷（Linux / macOS）

```bash
sh release/join-parts.sh
```

### 校验

合并后的 `AIOS-2.2-USB-Pack.zip` 必须等于：

```text
大小    10,784,899,464 字节
SHA-256 75f9a91dbeae20302547517d49705e12994e208f2de7aa3acf6a29929c7eb218
```

各分卷哈希见 [`release/PARTS-SHA256SUMS.txt`](release/PARTS-SHA256SUMS.txt)。

## 写入 U 盘与启动

1. 把 `AIOS-2.2-USB-Pack.zip` 解压到电脑硬盘（需要约 17 GB 空间），得到 `AIOS-2.2-USB.img`（14,463,008,768 字节）。
2. 插入正常 U 盘（标称 ≥16 GB，推荐 32 GB），备份原有数据。
3. 管理员 PowerShell 运行解压目录里的 `write-usb.ps1`，选择 U 盘、输入 `YES` 确认。
4. 目标电脑 BIOS 开启 **CSM / Legacy**、关闭 **Secure Boot**，启动菜单选择非 UEFI 的 U 盘项。
5. 首次启动加载 9B 模型约 2–5 分钟；联网搜索需插网线走 DHCP。

详细中文步骤见 [`package/README.md`](package/README.md)。

## 仓库内容

| 路径 | 说明 |
|---|---|
| `package/README.md` | 压缩包内的完整使用说明（写入步骤、BIOS、常用命令、上下文、FAQ） |
| `package/write-usb.ps1` | Windows 管理员写盘脚本 |
| `package/SHA256SUMS.txt` | 包内镜像与脚本的 SHA-256 |
| `package/source/` | `init-2.2-usb.sh`、`fbtui.py`、`selftest.py` 源码备份 |
| `release/join-parts.ps1` | Windows 分卷拼接 + 校验脚本 |
| `release/join-parts.sh` | Linux / macOS 分卷拼接 + 校验脚本 |
| `release/PARTS-SHA256SUMS.txt` | 6 个分卷的 SHA-256 |

## 特性

- 单盘三分区 MBR 镜像：64 MB FAT32 引导分区 + ext4 `AIOS_ROOT` 根分区 + ext4 `AIOSMODEL` 模型分区。
- 本地模型：`Qwen3.5-9B-Q8_0.gguf`（9,527,502,048 字节，2026-12 同体积档位最高强度，Apache-2.0）。
- 联网搜索：终端输入 `/s 问题` 强制搜索并带 `[1] [2]` 引用，`联网 on/off` 切换自动搜索。
- 上下文：当前开机内保留最近 8 条消息（约 4 轮问答），窗口 2048 tokens；重启不保留。

旧版 AIOS 2.1（DeepSeek-R1-Distill-Qwen-14B Q4_K_M）保留在 [v2.1 Release](https://github.com/OrgMialow/AIOS/releases/tag/v2.1)。
