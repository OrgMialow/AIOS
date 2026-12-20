# AIOS 2.2 U 盘启动完整包（Qwen3.5-9B Q8_0）

AIOS 2.2：Linux 5.15 + Qwen3.5-9B Q8_0（2026-12 同体积档位最高强度）+ 联网搜索 + 开发终端，插上 U 盘开机即用。

## 下载说明

GitHub Release 单文件上限 2 GB，完整压缩包（10,784,899,464 字节 / 约 10.78 GB）拆成 6 个分卷：

- `AIOS-2.2-USB-Pack.zip.part0` ~ `AIOS-2.2-USB-Pack.zip.part5`

请把 6 个分卷下载到同一文件夹后运行仓库里的 `release/join-parts.ps1`（Windows）或 `release/join-parts.sh`（Linux/macOS）合并并校验。

合并后的 `AIOS-2.2-USB-Pack.zip` SHA-256：

```text
75f9a91dbeae20302547517d49705e12994e208f2de7aa3acf6a29929c7eb218
```

分卷哈希见 `PARTS-SHA256SUMS.txt`。

## 压缩包内文件

- `AIOS-2.2-USB.img`：单盘 raw 镜像 14,463,008,768 字节（引导分区 64 MB + `AIOS_ROOT` ext4 4 GB + `AIOSMODEL` ext4 9.5 GiB，含 Qwen3.5-9B Q8_0）
- `write-usb.ps1`：Windows 写盘脚本（UAC、清盘、整盘写入、回读校验）
- `README.md`：完整中文使用流程
- `SHA256SUMS.txt`：包内校验值
- `source/`：USB 版 init `init-2.2-usb.sh`、`fbtui.py`、`selftest.py`

## 关键校验值

- 镜像 `AIOS-2.2-USB.img` 大小：14,463,008,768 字节；SHA-256：`be5aded28d811bcc613a93deb80fa31e2b0fd9eed4f407ed8c6d7a8e83b89789`
- 模型 `Qwen3.5-9B-Q8_0.gguf` 大小：9,527,502,048 字节；SHA-256：`809626574d0cb43d4becfa56169980da2bb448f2299270f7be443cb89d0a6ae4`

## 安装提示

1. 解压 zip 到硬盘（约需 17 GB 空间）；
2. 管理员 PowerShell 运行 `write-usb.ps1`，确认 U 盘后输入大写 `YES`；
3. BIOS 开启 CSM/Legacy、关闭 Secure Boot，从非 UEFI U 盘启动；
4. 首次加载 9B 模型约 2–5 分钟；联网搜索需插网线（DHCP）。

官网页面：https://os.natity.org/#aios
