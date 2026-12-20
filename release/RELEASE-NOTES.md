# AIOS 2.1 U 盘启动完整包

AIOS 2.1：Linux 5.15 + DeepSeek-R1-Distill-Qwen-14B-Q4_K_M + 联网搜索 + 开发终端，插上 U 盘开机即用。

## 下载说明

GitHub Release 单文件上限 2 GB，完整压缩包（10,418,564,457 字节 / 约 10.42 GB）拆成 6 个分卷：

- `AIOS-2.1-USB-Pack.zip.part0` ~ `AIOS-2.1-USB-Pack.zip.part5`

请把 6 个分卷下载到同一文件夹后运行仓库里的 `release/join-parts.ps1`（Windows）或 `release/join-parts.sh`（Linux/macOS）合并并校验。

合并后的 `AIOS-2.1-USB-Pack.zip` SHA-256：

```text
722ff22086103cee3f4b2a5ced62ddf8d8ed61eb4d6ad2df4d06fd9a71c762f9
```

分卷哈希见 `PARTS-SHA256SUMS.txt`。

## 压缩包内文件

- `AIOS-2.1-USB.img`：单盘 raw 镜像 14,463,008,768 字节（引导分区 64 MB + `AIOS_ROOT` ext4 4 GB + `AIOSMODEL` ext4 9.5 GiB，含 DeepSeek 14B Q4_K_M）
- `write-usb.ps1`：Windows 写盘脚本（UAC、清盘、整盘写入、回读校验）
- `README.md`：完整中文使用流程
- `SHA256SUMS.txt`：包内校验值
- `source/`：USB 版 init、`fbtui.py`、`selftest.py`

## 安装提示

1. 解压 zip 到硬盘；
2. 管理员 PowerShell 运行 `write-usb.ps1`，确认 U 盘后输入大写 `YES`；
3. BIOS 开启 CSM/Legacy、关闭 Secure Boot，从非 UEFI U 盘启动；
4. 首次加载 14B 模型约 2–5 分钟；联网搜索需插网线（DHCP）。

官网页面：https://os.natity.org/#aios
