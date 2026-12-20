#!/bin/bash
# AIOS-lite 2.1 —— Linux + 本地 DeepSeek 14B + 联网搜索 + 完整开发环境的裸机系统 init
# 2.1：增加第二块模型盘 /dev/sdb（ext4 → /mnt/models），自动识别 DeepSeek-R1-Distill-Qwen-14B Q4_K_M

export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export HOME=/root LANG=C.UTF-8 LC_ALL=C.UTF-8 TERM=linux
export LD_LIBRARY_PATH=/ai/llama

LOG=/var/log/aios-boot.log
mkdir -p /var/log /run /dev/pts
: > "$LOG" 2>/dev/null

mount -t devtmpfs devtmpfs /dev 2>/dev/null
mount -t proc proc /proc 2>/dev/null
mount -t sysfs sysfs /sys 2>/dev/null
mount -t devpts -o gid=5,mode=620,ptmxmode=666 devpts /dev/pts 2>/dev/null
mount -t tmpfs -o size=768m,mode=1777 tmpfs /tmp 2>/dev/null
mount -t tmpfs -o size=64m tmpfs /run 2>/dev/null

ln -sf /proc/self/fd /dev/fd 2>/dev/null
ln -sf /proc/self/fd/0 /dev/stdin 2>/dev/null
ln -sf /proc/self/fd/1 /dev/stdout 2>/dev/null
ln -sf /proc/self/fd/2 /dev/stderr 2>/dev/null

# ---- 把 U 盘第 1 分区（64MB FAT32 引导分区）挂上，日志落盘，Windows 可读 ----
ROOTDEV=$(findmnt -no SOURCE / 2>/dev/null)
ROOTDISK=$(echo "$ROOTDEV" | sed -E 's/p?[0-9]+$//')
BOOTDEV=""
[ -b "${ROOTDISK}1" ] && BOOTDEV="${ROOTDISK}1"
[ -z "$BOOTDEV" ] && [ -b "${ROOTDISK}p1" ] && BOOTDEV="${ROOTDISK}p1"
[ -z "$BOOTDEV" ] && BOOTDEV=$(ls /dev/sd?1 2>/dev/null | head -1)
mkdir -p /mnt/boot
mount -t vfat -o rw,umask=000 "$BOOTDEV" /mnt/boot 2>/tmp/mnt_boot.err || mount -t vfat -o rw,umask=000 "$BOOTDEV" /mnt/boot 2>>/tmp/mnt_boot.err
[ -e /dev/ttyS0 ] && echo "[aios] early-boot: ROOTDEV=$ROOTDEV ROOTDISK=$ROOTDISK BOOTDEV=$BOOTDEV mounts=$(grep -E 'sda|boot' /proc/mounts | tr '\n' ' ') berr=$(cat /tmp/mnt_boot.err 2>/dev/null | tr '\n' '|')" > /dev/ttyS0 2>/dev/null
BLOG=/mnt/boot/aioslog.txt
DIAG=/mnt/boot/aiosdig.txt
rm -f "$BLOG" "$DIAG" /mnt/boot/aifatal.txt /mnt/boot/aiosfbt.txt 2>/dev/null
touch "$BLOG" 2>/dev/null

# ---- 模型盘：优先同一 U 盘第 3 分区（AIOSMODEL），兼容第二块磁盘 /dev/sdb ----
mkdir -p /mnt/models
MERR=/tmp/mnt_models.err
MODELDEV=""
try_model() {
  local dev="$1"
  [ -n "$dev" ] || return 1
  [ -b "$dev" ] || return 1
  [ "$dev" = "$ROOTDEV" ] && return 1
  if mountpoint -q /mnt/models 2>/dev/null; then return 0; fi
  mount -t ext4 -o noatime "$dev" /mnt/models 2>>"$MERR" || return 1
  if [ -f "/mnt/models/DeepSeek-R1-Distill-Qwen-14B-Q4_K_M.gguf" ]; then
    MODELDEV="$dev"
    return 0
  fi
  umount /mnt/models 2>/dev/null
  return 1
}
i=0
while [ -z "$MODELDEV" ] && [ $i -lt 60 ]; do
  for c in /dev/disk/by-label/AIOSMODEL /dev/disk/by-label/aiosmodel /dev/sdb /dev/sdb1 /dev/sdc /dev/sdc1 "${ROOTDISK}3" "${ROOTDISK}p3" "${ROOTDISK}2" "${ROOTDISK}p2"; do
    if try_model "$c"; then break; fi
  done
  if [ -z "$MODELDEV" ]; then
    for c in $(ls ${ROOTDISK}* 2>/dev/null); do
      [ "$c" = "$ROOTDEV" ] && continue
      if try_model "$c"; then break; fi
    done
  fi
  if [ -z "$MODELDEV" ]; then sleep 0.5; i=$((i+1)); fi
done
[ -z "$MODELDEV" ] && MODELDEV="(not found)"
[ -e /dev/ttyS0 ] && echo "[aios] early-blk: sys=$(ls /sys/block 2>&1 | tr '\n' ' ') dev=$(ls /dev/sd* /dev/vd* /dev/hd* 2>&1 | tr '\n' ' ') MODELDEV=$MODELDEV mounts=$(grep -E 'sda|sdb|models|boot' /proc/mounts 2>/dev/null | tr '\n' ' ') merr=$(cat "$MERR" 2>/dev/null | tr '\n' '|')" > /dev/ttyS0 2>/dev/null
[ -e /dev/ttyS0 ] && echo "[aios] early-blkid: $(blkid "$ROOTDEV" "$BOOTDEV" "$MODELDEV" 2>&1 | tr '\n' '|')" > /dev/ttyS0 2>/dev/null
dmesg | grep -iE 'EXT4|FAT|vfat|VFS|sdb|sda1|mount|block' | tail -25 | while IFS= read -r l; do [ -e /dev/ttyS0 ] && echo "[aios] md: $l" > /dev/ttyS0 2>/dev/null; done

upsec() { cut -d' ' -f1 /proc/uptime 2>/dev/null | cut -d. -f1; }
log() {
  local line="[aios $(date +%H:%M:%S) +$(upsec)s] $*"
  echo "$line" >> "$LOG" 2>/dev/null
  echo "$line" >> "$BLOG" 2>/dev/null && sync "$BLOG" 2>/dev/null
  [ -e /dev/ttyS0 ] && echo "[aios] $*" > /dev/ttyS0 2>/dev/null
  if [ ! -e /run/ui_active ] && [ -w /dev/tty0 ]; then echo "[aios] $*" > /dev/tty0 2>/dev/null; fi
  return 0
}

# 诊断快照：把和显示相关的内核状态整体写到 FAT 分区
dump_diag() {
  local tag="$1"
  {
    echo "======== DIAG [$tag] $(date '+%F %T') uptime=$(upsec)s ========"
    echo "-- cmdline: $(cat /proc/cmdline 2>&1)"
    echo "-- uname: $(uname -a 2>&1)"
    echo "-- /proc/fb: $(cat /proc/fb 2>&1 | tr '\n' ' ')"
    echo "-- /dev/fb* /dev/dri: $(ls -l /dev/fb* /dev/dri/ 2>&1 | tr '\n' '|')"
    local f
    for f in name virtual_size bits_per_pixel stride modes mode; do
      echo "-- fb0/$f: $(cat /sys/class/graphics/fb0/$f 2>&1 | tr '\n' ' ')"
    done
    local c
    for c in /sys/class/drm/card*/status /sys/class/drm/card*-*/status /sys/class/drm/card*-*/enabled /sys/class/drm/card*-*/modes; do
      [ -e "$c" ] && echo "-- $c: $(tr '\n' ' ' < "$c" 2>/dev/null | cut -c1-300)"
    done
    local v
    for v in /sys/class/vtconsole/vtcon*; do
      [ -e "$v" ] && echo "-- vtcon $(basename "$v"): $(cat "$v/name" 2>/dev/null) bind=$(cat "$v/bind" 2>/dev/null)"
    done
    echo "-- lsmod: $(lsmod 2>&1 | tr '\n' '|' | cut -c1-1500)"
    echo "-- dmesg grep: $(dmesg 2>/dev/null | grep -iE 'radeon|drm|fb0|fbcon|framebuffer|console|panic|oops|bug|oom|firmware' | tail -50 | tr '\n' '|')"
    echo "-- dmesg tail 25:"
    dmesg 2>/dev/null | tail -25
    echo "-- bootlog tail 40:"
    tail -40 "$LOG" 2>/dev/null
    echo
  } >> "$DIAG" 2>/dev/null
  sync "$DIAG" 2>/dev/null
  return 0
}

hostname ai-os 2>/dev/null
log "modeldisk: $MODELDEV mount=$(mountpoint -q /mnt/models && echo yes || echo no) model=$([ -f /mnt/models/DeepSeek-R1-Distill-Qwen-14B-Q4_K_M.gguf ] && echo yes || echo no)"
log "init start, kernel $(uname -r), root $(findmnt -no SOURCE / 2>/dev/null), boot=$BOOTDEV fat=$(mountpoint -q /mnt/boot && echo mounted || echo NO)"
dump_diag "early"

# 心跳：每 2 秒往屏幕打一个点，用于判断内核是否还活着
rm -f /run/hb_stop 2>/dev/null
( while [ ! -e /run/hb_stop ] && [ ! -e /run/ui_active ]; do echo -n "." > /dev/tty0 2>/dev/null; sleep 2; done ) &

# 网络：先加载网卡驱动，再配置回环与 DHCP（开发环境需要 apt/git 联网）
ip link set lo up 2>/dev/null
i=0
while [ -z "$(ls /sys/class/net | grep -v '^lo$')" ] && [ $i -lt 30 ]; do
  for m in e1000e e1000 igb igc ixgbe r8169 alx atl1c tg3 sky2 virtio_net; do
    modprobe "$m" 2>/dev/null
  done
  sleep 0.3; i=$((i+1))
done
netup() {
  local n="$1" t=0
  while [ $t -lt 20 ]; do
    timeout 20 dhclient -1 -q "$n" >>"$LOG" 2>&1
    ip -4 addr show "$n" 2>/dev/null | grep -q 'inet ' && {
      if ! ip route show default 2>/dev/null | grep -q '^default'; then
        GW=$(ip -4 -br addr show "$n" | awk '{print $3}' | cut -d/ -f1 | awk -F. '{print $1"."$2"."$3".2"}')
        ip route replace default via "$GW" dev "$n" 2>/dev/null
      fi
      printf 'nameserver 223.5.5.5\nnameserver 119.29.29.29\nnameserver 8.8.8.8\n' > /etc/resolv.conf 2>/dev/null
      log "network: $n $(ip -4 -br addr show "$n" | awk '{print $3}') route=$(ip route 2>/dev/null | tr '\n' ';') resolv=$(tr '\n' ' ' < /etc/resolv.conf 2>/dev/null)"; return 0; }
    sleep 3; t=$((t+1))
  done
  log "network: $n no-ip (dhcp failed)"
}
for nic in /sys/class/net/*; do
  n=$(basename "$nic")
  [ "$n" = "lo" ] && continue
  ip link set "$n" up 2>/dev/null
  (netup "$n" &)
  log "network: $n up, dhcp in background"
done
[ -z "$(ls /sys/class/net | grep -v '^lo$')" ] && log "WARN: no ethernet device found"

# 显示 / 输入设备驱动（逐步打屏 + 落盘）
# 本机显示器接在 AMD Radeon R7 350 独显上，所以先 radeon
log "display: phase start"
for m in radeon i915 bochs simpledrm; do
  log "display: modprobe $m ..."
  OUT=$(timeout -k 2 30 modprobe "$m" 2>&1); rc=$?
  echo "modprobe $m rc=$rc out=$OUT" >>"$LOG" 2>&1
  fbv=no; [ -e /dev/fb0 ] && fbv=yes
  log "display: $m rc=$rc fb0=$fbv dri=$(ls /dev/dri 2>/dev/null | tr '\n' ',') out=${OUT:0:260}"
  dump_diag "after-modprobe-$m"
  [ -e /dev/fb0 ] && break
done
for m in amdgpu nouveau vmwgfx usbhid hid-generic; do
  OUT=$(timeout -k 2 15 modprobe "$m" 2>&1); rc=$?
  echo "modprobe $m rc=$rc out=$OUT" >>"$LOG" 2>&1
  log "display: other $m rc=$rc fb0=$([ -e /dev/fb0 ] && echo yes || echo no) out=${OUT:0:260}"
done
log "display: other drivers done"

i=0
while [ ! -e /dev/fb0 ] && [ $i -lt 300 ]; do
  sleep 0.1
  i=$((i+1))
  if [ $((i % 50)) -eq 0 ]; then
    modprobe radeon 2>/dev/null; modprobe i915 2>/dev/null; modprobe simpledrm 2>/dev/null
  fi
done
if [ -e /dev/fb0 ]; then
  log "framebuffer: $(cat /sys/class/graphics/fb0/name 2>/dev/null) $(cat /sys/class/graphics/fb0/virtual_size 2>/dev/null) bpp=$(cat /sys/class/graphics/fb0/bits_per_pixel 2>/dev/null) stride=$(cat /sys/class/graphics/fb0/stride 2>/dev/null)"
else
  log "WARN: no /dev/fb0"
  log "display: diag mods=$(lsmod 2>/dev/null | grep -E 'vmwgfx|drm|fb' | tr '\n' '|')"
  log "display: lspci=$(lspci -nn 2>&1 | tr '\n' '|')"
  log "display: sysbus=$(ls /sys/bus/pci/drivers/vmwgfx 2>&1 | tr '\n' ' ')"
  dmesg | tail -40 | while IFS= read -r l; do [ -e /dev/ttyS0 ] && echo "[aios] dm: $l" > /dev/ttyS0 2>/dev/null; done
  log "--- dmesg tail ---"
  dmesg | tail -15 > /dev/tty0 2>/dev/null
  log "--- end dmesg ---"
fi
log "display: phase done"
dump_diag "after-display-phase"

# 保留内核控制台（bash 需要它），只关掉闪烁光标，避免在 AI 终端界面上留下闪烁标记
echo 0 > /sys/class/graphics/fbcon/cursor_blink 2>/dev/null
touch /run/hb_stop 2>/dev/null
sleep 0.5
printf '\033[2J\033[H' > /dev/tty0 2>/dev/null

# 联网诊断：把 curl / Python HTTPS 的结果打到串口，便于定位搜索失败原因
(
  UR=$(timeout 8 curl -sS -o /dev/null -w 'http=%{http_code}' https://www.bing.com 2>&1); RC=$?
  echo "[aios] netdiag: date=$(date -u '+%Y-%m-%d %H:%M:%S' 2>/dev/null) curl rc=$RC out=$UR" > /dev/ttyS0 2>/dev/null
  PR=$(timeout 12 /usr/bin/python3 -c "import urllib.request; print('pyhttp', urllib.request.urlopen('https://www.bing.com',timeout=6).status)" 2>&1); RC=$?
  echo "[aios] netdiag: python rc=$RC out=$PR" > /dev/ttyS0 2>/dev/null
) &

# 本地推理服务：DeepSeek 14B 优先 mmap（大模型不强制 mlock），失败回退 auto
MODEL=/ai/models/qwen2.5-1.5b-instruct-q4_k_m.gguf
MODES="mlock mmap auto"
if [ -f /mnt/models/DeepSeek-R1-Distill-Qwen-14B-Q4_K_M.gguf ]; then
  MODEL=/mnt/models/DeepSeek-R1-Distill-Qwen-14B-Q4_K_M.gguf
  MODES="mmap auto"
fi
log "model: $MODEL"
READY=0
for MODE in $MODES; do
  log "llama-server start (load-mode=$MODE)"
  /ai/llama/llama-server --model "$MODEL" --host 127.0.0.1 --port 8080 \
      -t "$(nproc)" -c 2048 -lm "$MODE" --no-webui >>/ai/server.log 2>&1 &
  SPID=$!
  i=0
  while [ $i -lt 2400 ]; do
    if curl -sf --max-time 2 http://127.0.0.1:8080/health 2>/dev/null | grep -q ok; then
      READY=1; break
    fi
    kill -0 $SPID 2>/dev/null || break
    sleep 1
    i=$((i+1))
  done
  if [ $READY -eq 1 ]; then log "llama-server ready ($MODE)"; break; fi
  log "llama-server failed ($MODE, waited ${i}s)"
  tail -n 25 /ai/server.log 2>/dev/null | while IFS= read -r l; do echo "[aios] srv: $l" > /dev/ttyS0 2>/dev/null; done
  kill -9 $SPID 2>/dev/null
  w=0
  while [ $w -lt 10 ] && kill -0 $SPID 2>/dev/null; do sleep 1; w=$((w+1)); done
done
dump_diag "after-llama-ready$READY"

# 首次启动无图形自检（结果写串口与 FAT 分区，全程后台验证）
if [ $READY -eq 1 ] && [ -f /ai/selftest.py ] && [ ! -e /ai/.selftest_v21_ok ]; then
  log "selftest start (headless verification)"
  timeout 480 /usr/bin/python3 /ai/selftest.py >>"$LOG" 2>&1
  log "selftest finished rc=$?"
fi

log "start AI terminal UI"
FAILCNT=0
while true; do
  rm -f /run/ui_active 2>/dev/null
  /usr/bin/python3 /ai/fbtui.py >>"$BLOG" 2>&1
  RC=$?
  touch /run/ui_active 2>/dev/null
  rm -f /run/ui_active 2>/dev/null
  log "fbtui exited rc=$RC, restart in 2s"
  FAILCNT=$((FAILCNT+1))
  if [ $FAILCNT -le 3 ]; then dump_diag "fbtui-exit-$FAILCNT-rc$RC"; fi
  sleep 2
done