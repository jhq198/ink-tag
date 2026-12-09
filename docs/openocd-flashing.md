# 使用 J-Link + OpenOCD 烧录 InkTag 固件

本文档介绍如何使用 SEGGER J-Link 调试器配合 OpenOCD 开源工具，跨平台烧录 InkTag BASIC 固件。项目原生方案（[flash.bat](../release/firmware/)）仅支持 Windows + JFlash.exe，OpenOCD 方案额外支持 Linux 和 macOS。

配置文件和脚本位于 [tools/openocd/](../tools/openocd/)。

[English summary below](#english-summary)

## 支持的板型

| 板型 | 主控 | 构建目标 | 屏幕 | 配置文件 |
|------|------|----------|------|----------|
| ZKC42B (`ZK_EL_OM42BA_V1.0`) | OM6626 | `om6626_zkel` | 4.2" 400x300 BWRY | `om6626_swd.cfg` |
| ZKC42V V1.1 (`ZK_EL_GR42V_V1.1`) | GR5513 | `gr551x_zkel` | 4.2" 400x300 BWR | `gr5513_swd.cfg` |
| ZKC42V V1.2 (`ZK_EL_GR42V_V1.2`) | GR5513 | `gr551x_zkel` | 4.2" 400x300 BWR | `gr5513_swd.cfg` |

## 前置准备

### 硬件

- J-Link 调试器（BASE / EDU / PLUS / ULTRA 均可）
- SWD 接线：SWDIO、SWCLK、GND、VTref (3.3V)

### 软件

安装 OpenOCD 0.12.0+：

```bash
# Ubuntu/Debian
sudo apt install openocd
# macOS
brew install open-ocd
# Windows: 从 openocd.org 下载或 MSYS2
pacman -S mingw-w64-x86_64-openocd
```

安装 J-Link USB 驱动（[SEGGER 下载页](https://www.segger.com/downloads/jlink/)）。

## OM6626 ZKC42B 烧录

### Flash 地址映射

| 区域 | 物理地址 | XIP 地址 | 扇区 | 策略 |
|------|----------|----------|------|------|
| 厂家启动区 | 0x00000 | 0x400000 | 0-3 | **保留** |
| Recovery | 0x04000 | 0x404000 | 4-9 | 烧录 |
| App | 0x2A000 | 0x42A000 | 10-29 | 烧录 |
| 日志/图片/设置 | 0x82000 | 0x482000 | 33-254 | 可擦除 |
| ZK CONF | 0xFF000 | 0x4FF000 | 255 | **保留** |

每扇区 4 KiB，共 256 扇区。

### 备份

```bash
openocd -f tools/openocd/om6626_swd_simple.cfg \
  -c "init" -c "halt" \
  -c "dump_image stock_backup.bin 0x00400000 0x100000" \
  -c "shutdown"
```

### 烧录

```bash
# 一键脚本
bash tools/openocd/flash_om6626_openocd.sh

# 或手动分步：
# 1. Recovery
openocd -f tools/openocd/om6626_swd.cfg -c "init" -c "halt" \
  -c "flash erase_sector 0 4 9" \
  -c "flash write_image recovery.bin 0x00404000 bin" \
  -c "verify_image recovery.bin 0x00404000" -c "shutdown"

# 2. App
openocd -f tools/openocd/om6626_swd.cfg -c "init" -c "halt" \
  -c "flash erase_sector 0 10 29" \
  -c "flash write_image application.bin 0x0042A000 bin" \
  -c "verify_image application.bin 0x0042A000" \
  -c "reset run" -c "shutdown"
```

### ROM ISP 模式

正常上电无法 SWD 连接时：GPIO4/BOOT 接 GND -> 上电 -> 连接 -> 松开 BOOT。

## GR5513 ZKC42V V1.1/V1.2 烧录

### V1.1 与 V1.2 差异

| 项目 | V1.1 | V1.2 |
|------|------|------|
| 控制器 | SSD1683 | UC8176 |
| 水平镜像 | 需要 | 不需要 |
| RGB LED | 无 | 有 |
| App 地址 | 0x0100A000 | 0x01020000 |
| 引脚 | 相同 | 相同 |

### Flash 地址映射 (GR5513)

| 区域 | 地址 | 说明 |
|------|------|------|
| Boot 区 | 0x01000000 | **保留** |
| 元数据 | 0x01002000 | 40 字节 (V1.1) |
| App | 0x0100A000 | 应用固件 |
| 产品配置 | 0x01057000 | **保留** |
| NVDS | 0x0107F000 | **保留** |

### 备份

```bash
openocd -f tools/openocd/gr5513_swd.cfg \
  -c "init" -c "halt" \
  -c "dump_image stock_backup.bin 0x01000000 0x80000" \
  -c "shutdown"
```

### 烧录

```bash
# 一键脚本 (V1.1)
bash tools/openocd/flash_gr5513_v11_openocd.sh

# 或手动：
openocd -f tools/openocd/gr5513_swd.cfg -c "init" -c "halt" \
  -c "flash erase_sector 0 10 47" \
  -c "flash write_image application.bin 0x0100A000 bin" \
  -c "verify_image application.bin 0x0100A000" \
  -c "reset run" -c "shutdown"
```

### 冷捕获

GR5513 生产固件会早期禁用 SWD。连接方法：
1. 目标断电状态下先打开 OpenOCD 探针
2. 使用 `reset halt` 或 nRST 引脚辅助
3. 降低 SWD 速率到 50-100 kHz

## 固件文件获取

从 [Releases](https://github.com/solar2ain/ink-tag/releases) 下载或从源码编译（见 [构建固件](build-firmware.md)）：

- OM6626: `InkTag-BASIC-0.2.2.3-om6626_zkel-full.zip`（含 application.bin + recovery.bin）
- GR5513: `InkTag-BASIC-0.2.2.3-gr551x_zkel-full.zip`

## 故障排查

| 问题 | 解决 |
|------|------|
| SWD 连接失败 | 检查接线、驱动；降低 `adapter speed` 到 100 |
| Flash 写入失败 | 使用 HEX + `program` 命令；确认 flash bank 配置 |
| GR5513 SWD 丢失 | 冷捕获：上电前打开探针，降到 50 kHz |
| OM6626 探测不到 | GPIO4/BOOT 接 GND 进 ROM ISP 模式 |

## English Summary

Use OpenOCD with a SEGGER J-Link probe to flash InkTag firmware on Linux/macOS/Windows. Config files and scripts are in `tools/openocd/`. Supported boards: ZKC42B (OM6626), ZKC42V V1.1/V1.2 (GR5513). Always backup before flashing. See [flash.md](zh-CN/flash.md) for the Windows-native JFlash approach.
