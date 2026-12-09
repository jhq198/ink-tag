#!/bin/bash
set -e

# ============================================
# InkTag GR5513 ZKC42V V1.1 OpenOCD 烧录脚本
# 使用 J-Link + OpenOCD 烧录 InkTag BASIC 固件
# 板型: ZK_EL_GR42V_V1.1
# ============================================
# 注意: GR5513 生产固件会早期禁用 SWD
# 可能需要冷捕获：上电前打开探针，降低 SWD 速率
# ============================================

# === 配置（按实际路径修改）===
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
OPENOCD_CFG="${OPENOCD_CFG:-$SCRIPT_DIR/gr5513_swd.cfg}"
APP_BIN="${APP_BIN:-application.bin}"
META_BIN="${META_BIN:-metadata.bin}"
APP_ADDR="0x0100A000"
META_ADDR="0x01002000"

echo "=== InkTag GR5513 ZKC42V V1.1 OpenOCD 烧录脚本 ==="
echo "配置: $OPENOCD_CFG"
echo "App: $APP_BIN -> $APP_ADDR"
echo "Metadata: $META_BIN -> $META_ADDR"
echo ""

# 检查文件
for f in "$OPENOCD_CFG" "$APP_BIN"; do
    if [ ! -f "$f" ]; then
        echo "错误: 文件不存在: $f"
        exit 1
    fi
done

# 1. 备份
BACKUP_FILE="stock_backup_$(date +%Y%m%d_%H%M%S).bin"
echo "[1/3] 备份原厂固件到 $BACKUP_FILE ..."
openocd -f "$OPENOCD_CFG" \
  -c "init" -c "halt" \
  -c "dump_image $BACKUP_FILE 0x01000000 0x80000" \
  -c "shutdown"
echo "备份完成: $BACKUP_FILE ($(stat -c%s "$BACKUP_FILE" 2>/dev/null || stat -f%z "$BACKUP_FILE") 字节)"
echo ""

# 2. 写入元数据 (V1.1 特有)
if [ -f "$META_BIN" ]; then
    echo "[2/3] 写入元数据 ..."
    openocd -f "$OPENOCD_CFG" \
      -c "init" -c "halt" \
      -c "flash erase_sector 0 2 2" \
      -c "flash write_image $META_BIN $META_ADDR bin" \
      -c "verify_image $META_BIN $META_ADDR" \
      -c "shutdown"
    echo "元数据写入完成。"
else
    echo "[2/3] 跳过元数据（文件不存在: $META_BIN）"
fi
echo ""

# 3. 烧录 App
echo "[3/3] 烧录 App ..."
openocd -f "$OPENOCD_CFG" \
  -c "init" -c "halt" \
  -c "flash erase_sector 0 10 47" \
  -c "flash write_image $APP_BIN $APP_ADDR bin" \
  -c "verify_image $APP_BIN $APP_ADDR" \
  -c "reset run" \
  -c "shutdown"
echo "App 烧录完成。"
echo ""

echo "=== 烧录完成！==="
echo "备份: $BACKUP_FILE"
echo "断电再上电，设备以 InkTag 启动，蓝牙名类似 IKT_GR_XXXX"
