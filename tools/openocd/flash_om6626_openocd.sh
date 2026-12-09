#!/bin/bash
set -e

# ============================================
# InkTag OM6626 ZKC42B OpenOCD 一键烧录脚本
# 使用 J-Link + OpenOCD 烧录 InkTag BASIC 固件
# 板型: ZK_EL_OM42BA_V1.0
# ============================================

# === 配置（按实际路径修改）===
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
OPENOCD_CFG="${OPENOCD_CFG:-$SCRIPT_DIR/om6626_swd.cfg}"
APP_BIN="${APP_BIN:-application.bin}"
RECOVERY_BIN="${RECOVERY_BIN:-recovery.bin}"
APP_ADDR="0x0042A000"
RECOVERY_ADDR="0x00404000"

echo "=== InkTag OM6626 ZKC42B OpenOCD 烧录脚本 ==="
echo "配置: $OPENOCD_CFG"
echo "App: $APP_BIN -> $APP_ADDR"
echo "Recovery: $RECOVERY_BIN -> $RECOVERY_ADDR"
echo ""

# 检查文件
for f in "$OPENOCD_CFG" "$APP_BIN" "$RECOVERY_BIN"; do
    if [ ! -f "$f" ]; then
        echo "错误: 文件不存在: $f"
        exit 1
    fi
done

# 1. 备份
BACKUP_FILE="stock_backup_$(date +%Y%m%d_%H%M%S).bin"
echo "[1/4] 备份原厂固件到 $BACKUP_FILE ..."
openocd -f "$OPENOCD_CFG" \
  -c "init" -c "halt" \
  -c "dump_image $BACKUP_FILE 0x00400000 0x100000" \
  -c "shutdown"
echo "备份完成: $BACKUP_FILE ($(stat -c%s "$BACKUP_FILE" 2>/dev/null || stat -f%z "$BACKUP_FILE") 字节)"
echo ""

# 2. 烧录 Recovery
echo "[2/4] 烧录 Recovery ..."
openocd -f "$OPENOCD_CFG" \
  -c "init" -c "halt" \
  -c "flash erase_sector 0 4 9" \
  -c "flash write_image $RECOVERY_BIN $RECOVERY_ADDR bin" \
  -c "verify_image $RECOVERY_BIN $RECOVERY_ADDR" \
  -c "shutdown"
echo "Recovery 烧录完成。"
echo ""

# 3. 烧录 App
echo "[3/4] 烧录 App ..."
openocd -f "$OPENOCD_CFG" \
  -c "init" -c "halt" \
  -c "flash erase_sector 0 10 29" \
  -c "flash write_image $APP_BIN $APP_ADDR bin" \
  -c "verify_image $APP_BIN $APP_ADDR" \
  -c "reset run" \
  -c "shutdown"
echo "App 烧录完成。"
echo ""

# 4. 完成
echo "[4/4] 烧录完成！"
echo "备份: $BACKUP_FILE"
echo "断电再上电，设备以 InkTag 启动，蓝牙名类似 IKT_OM_XXXX"
