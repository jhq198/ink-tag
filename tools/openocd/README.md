# OpenOCD + J-Link 烧录工具

本目录提供使用 [OpenOCD](https://openocd.org/) 配合 SEGGER J-Link 调试器烧录 InkTag 固件的配置文件和脚本。

与项目原生方案（`flash.bat` + JFlash.exe，仅 Windows）相比，OpenOCD 方案支持 Windows / Linux / macOS 三平台。

## 支持的板型

| 板型 | 主控 | 配置文件 | 烧录脚本 |
|------|------|----------|----------|
| ZKC42B (ZK_EL_OM42BA_V1.0) | OM6626 | `om6626_swd.cfg` | `flash_om6626_openocd.sh` |
| ZKC42V V1.1 (ZK_EL_GR42V_V1.1) | GR5513 | `gr5513_swd.cfg` | `flash_gr5513_v11_openocd.sh` |
| ZKC42V V1.2 (ZK_EL_GR42V_V1.2) | GR5513 | `gr5513_swd.cfg` | 同 V1.1（改地址） |

## 文件说明

| 文件 | 说明 |
|------|------|
| `om6626_swd.cfg` | OM6626 (Cortex-M4) SWD 配置，含 flash bank |
| `om6626_swd_simple.cfg` | OM6626 简化配置，仅连接/备份/探测 |
| `gr5513_swd.cfg` | GR5513 (Cortex-M4F) SWD 配置，含 flash bank |
| `flash_om6626_openocd.sh` | OM6626 ZKC42B 一键烧录脚本 |
| `flash_gr5513_v11_openocd.sh` | GR5513 ZKC42V V1.1 烧录脚本 |

## 使用方法

```bash
# 1. 安装 OpenOCD
#   Ubuntu/Debian: sudo apt install openocd
#   macOS: brew install open-ocd
#   Windows: 从 openocd.org 下载

# 2. 连接 J-Link SWD 线（SWDIO, SWCLK, GND, VTref）

# 3. 备份原厂固件
openocd -f om6626_swd_simple.cfg \
  -c "init" -c "halt" \
  -c "dump_image stock_backup.bin 0x00400000 0x100000" \
  -c "shutdown"

# 4. 烧录固件
bash flash_om6626_openocd.sh
```

详细说明见 [docs/openocd-flashing.md](../../docs/openocd-flashing.md)。
