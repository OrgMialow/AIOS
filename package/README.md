# AIOS 2.1 U 盘完整包（DeepSeek 14B + 联网搜索）

这个压缩包里装的是**可以直接写入 U 盘、插上电脑开机就能用**的完整系统镜像。  
不是把压缩包拷进 U 盘，而是把解压后的 `AIOS-2.1-USB.img` **整盘写入** U 盘。

## 一、包里有什么

| 文件 | 说明 |
|---|---|
| `AIOS-2.1-USB.img` | 单盘启动镜像（14,463,008,768 字节 / 约 14.46 GB），已经包含引导、AIOS 2.1 根系统和 DeepSeek 14B 模型 |
| `write-usb.ps1` | Windows 一键写入脚本（自动列 U 盘、二次确认、整盘写入、回读校验） |
| `SHA256SUMS.txt` | 镜像和脚本的 SHA-256 校验值 |
| `source/` | 系统源码备份：USB 版 `init-2.1-usb.sh`、`fbtui.py`、`selftest.py` |

镜像里的三个分区（写入 U 盘后自动生成）：

| 分区 | 格式 | 大小 | 内容 |
|---|---|---|---|
| 第 1 分区 | FAT32（活动分区） | 64 MB | SYSLINUX 引导 + 内核 `vmlinuz` + `initrd.img` |
| 第 2 分区 | ext4，卷标 `AIOS_ROOT` | 3.91 GB | AIOS 2.1 Linux 根文件系统、`/ai/fbtui.py`、`llama-server` |
| 第 3 分区 | ext4，卷标 `AIOSMODEL` | 9.5 GB | `DeepSeek-R1-Distill-Qwen-14B-Q4_K_M.gguf`（8,988,109,984 字节） |

## 二、写 U 盘前准备

1. **U 盘容量：标称 16 GB 及以上**（镜像 14.46 GB，16 GB U 盘实际容量通常 14.5–14.9 GiB，能写入；为稳妥推荐 32 GB 或更大）。  
   注意：之前那支显示 0 字节 / No Media 的 `ChipsBnk Flash Disk` 是硬件坏了，不能用于写入，请换一支正常的 U 盘。
2. **备份 U 盘里原有数据**：写入会清空整块 U 盘。
3. 解压整个压缩包到电脑硬盘（例如 `D:\AIOS-2.1-USB\`），**不要在压缩软件窗口里直接运行脚本**。硬盘需要至少 17 GB 临时空间放解压出来的镜像。
4. 目标电脑用于启动时，建议在 BIOS 中开启 **CSM / Legacy Boot**，关闭 **Secure Boot**（本系统使用 MBR + SYSLINUX 传统引导，不是 UEFI 引导）。

## 三、Windows 写入步骤（脚本方式，推荐）

1. 插上要写入的 U 盘，关掉 360 等会拦截磁盘写入的软件（如弹出提示请选允许）。
2. 打开**管理员身份**的 PowerShell：开始菜单搜索 `PowerShell` → 右键 → **以管理员身份运行**。
3. 进入解压目录并运行脚本：

   ```powershell
   cd D:\AIOS-2.1-USB
   powershell -NoProfile -ExecutionPolicy Bypass -File .\write-usb.ps1
   ```

   也可以先列磁盘再指定编号：

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\write-usb.ps1 -DiskNumber 2
   ```

4. 脚本会列出所有物理磁盘。看清 `BusType=USB` 和容量，**输入 U 盘对应的磁盘编号**（千万不要选到系统硬盘 C: 所在的磁盘）。
5. 输入大写的 `YES` 确认清空 U 盘，等待写入完成（约 5–15 分钟，取决于 U 盘速度）。  
   脚本最后会自动回读校验关键扇区；看到绿色的“写入完成并校验通过”即可。
6. 写入完成后如果 Windows 弹窗说“需要格式化”，**点取消**，不要格式化（第 2、3 分区是 Linux ext4，Windows 不识别是正常的）。
7. 安全弹出 U 盘。

## 四、备用写入方式：Rufus

如果不想用 PowerShell 脚本，可以用 Rufus 4.x：

1. 设备选择目标 U 盘；
2. 引导类型选择 `AIOS-2.1-USB.img`；
3. 分区类型选 **MBR**，目标系统类型选 **BIOS（或 UEFI-CSM）**；
4. 提示写入模式时一定选 **DD 镜像模式**（不要选 ISO 模式）；
5. 点开始，等待完成。

## 五、从 U 盘启动 AIOS 2.1

1. U 盘插到目标电脑，开机连续按 `F12`（不同主板可能是 `F11` / `Esc`）打开启动菜单。
2. 选择你的 U 盘，**优先选不带 UEFI 前缀的那一项**（传统 Legacy 启动）。  
   如果启动菜单只显示 UEFI 项，进 BIOS 打开 CSM/Legacy、关闭 Secure Boot 后再试。
3. 启动后会看到黑底终端启动日志，接着加载 DeepSeek 14B 模型。  
   首次启动加载模型约 **2–5 分钟**（4 核 CPU 约 2–3 分钟），请耐心等待，不要断电。
4. 看到顶部 `AIOS 2.1 · 本地 AI 终端`、底部 `aios >` 就绪后即可直接打字聊天。

## 六、AIOS 2.1 常用操作

| 输入 | 作用 |
|---|---|
| 直接输入文字，回车 | 和本地 DeepSeek 14B 对话；默认开启“自动判断是否联网搜索” |
| `/s 今天科技新闻` | 强制联网搜索，回答会带 `[1] [2]` 来源 |
| `/s` 或 `/search` | 同上，强制搜索 |
| `联网 on` / `联网 off` | 打开 / 关闭自动联网搜索 |
| `> 查看磁盘` | 让 AI 以 root 权限执行系统操作（示例需求） |
| `$ df -h` | 直接执行一条 shell 命令 |
| `shell` | 进入完整 bash（`exit` 返回 AI 终端） |
| `help` | 查看全部命令 |

网络：插网线（DHCP 自动获取 IP/DNS）即可联网搜索；系统启动时会自动配置 DNS。

## 七、上下文说明

- AIOS 的 AI 对话**有上下文**：当前开机运行期间会保留多轮对话历史（`fbtui.py` 保留最近 8 条消息，约等于最近 4 轮问答；底层 llama-server 上下文窗口 `-c 2048` tokens）。
- **重启 / 重新插拔 U 盘后上下文不保留**，会开始新对话。如果需要长期记忆，需要另外加存储功能。
- AIOS 2.1 首次启动不会重跑自检（镜像里已预置 `.selftest_v21_ok`，这套配置已在 VMware 里验证 T1 本地问答、T2 联网搜索 4 条结果、T3 带来源回答全部 PASS）。

## 八、常见问题

- **启动后黑屏/停在某个界面**：确认 BIOS 用的是 Legacy/CSM 启动；确认插了网线；耐心等模型加载完。日志会写到 U 盘第 1 分区（FAT32）的 `aioslog.txt`、`aiosdig.txt`，Windows 可以打开查看。
- **联网搜索失败**：检查网线是否插好、路由器是否为 DHCP；系统里没有 Wi-Fi 配置，建议有线网络。
- **回答很慢**：DeepSeek 14B Q4_K_M 在 4 核 CPU 上生成一个回答可能要几十秒到几分钟，属于正常；CPU 核心越多越快。
- **U 盘写不进去 / 容量 0**：说明 U 盘硬件故障或主控坏，换 U 盘。
- **镜像校验**：在解压目录 PowerShell 执行 `Get-FileHash -Algorithm SHA256 .\AIOS-2.1-USB.img`，对比 `SHA256SUMS.txt`。
