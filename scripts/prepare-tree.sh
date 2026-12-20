#!/usr/bin/env bash
# 准备crDroid源码树以构建gaokun3，每次repo sync之后运行一次：
#
#   bash vendor/gaokun3-patches/scripts/prepare-tree.sh <源码树> [--manifest <gaokun-android的local manifest>]
#
# --manifest：先核对源码树中的local manifest与给出的文件相同（例如gaokun-android检出中的
# manifests/local_manifest_gaokun3.xml），以免更新gaokun-android后忘记复制，按旧的钉住版本准备源码树。
#
# 前提：已按gaokun-android的docs/BUILDING.zh-CN.md执行repo init，将gaokun-android的
# manifests/local_manifest_gaokun3.xml复制到<源码树>/.repo/local_manifests/并执行repo sync。本仓库
# （vendor/gaokun3-patches）、设备树（device/huawei/gaokun3）、vendor仓库、gk3boot、libcamera
# （external/libcamera）与Mesa（external/mesa3d）均由local manifest按提交钉住，由repo同步。须运行源码树中
# 由repo同步的这份脚本：打入的补丁与下载所依据的钉住版本都取自它所在的提交。
#
# 步骤：
#   1. 本仓库、设备树、vendor仓库、gk3boot、libcamera与Mesa在local manifest钉住的提交上，且没有改动或多出
#      的文件（已忽略的构建输入除外）。其余项目由repo sync与第5步的crdroid-tree-fixes.py负责。
#   2. 不由本脚本获取的构建输入：
#      - 内核（prebuilt-boot/），已放入时检查只有一个DTB、开启了指纹驱动并带扬声器与有线耳机拉取模式所需的补丁，尚未放入时只提示；
#      - 开发构建（GAOKUN3_DEV_BUILD=1）所需的adb_keys。
#   3. 设备树中的XML均可解析（整包构建要到systemfeatures-gen-tool才会报错，约在开始后2分钟）。
#   4. 获取并校验不纳入版本控制的构建输入：统一启动入口（fetch-gk3boot.py，另核对version与二进制中
#      嵌入的版本串）、fcitx5-android（fetch-fcitx5.py）、CatShare（fetch-catshare.py，设备树带有
#      prebuilt-apps/catshare/时）、降噪服务所需的高通文件（fetch-denoise-blobs.py）。
#   5. 应用本仓库patches/下的补丁（crdroid-tree-fixes.py）。
#
# 内核不在这里编译，见gaokun-android的docs/BUILDING.zh-CN.md。运行期间不要同时构建：crdroid-tree-fixes.py会把
# 被修补的项目恢复到清单版本后重新应用补丁。
# 第1步要求本仓库在钉住的提交上且没有改动；编写或修改补丁时，改为直接运行
# python3 vendor/gaokun3-patches/scripts/crdroid-tree-fixes.py <源码树>，它只应用补丁，不核对钉住的版本。
set -euo pipefail
G=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
die() { echo "✗ $*" >&2; exit 1; }
ok()  { echo "✓ $*"; }
usage() { echo "用法：bash $0 <源码树> [--manifest <gaokun-android的local manifest>]" >&2; exit 2; }

T= WANT=
while [ $# -gt 0 ]; do
    case "$1" in
        -h|--help) usage ;;
        --manifest) [ $# -ge 2 ] || usage; WANT=$2; shift 2 ;;
        -*) echo "未知选项：$1" >&2; usage ;;
        *) [ -z "$T" ] || usage; T=$1; shift ;;
    esac
done
[ -n "$T" ] || usage
[ -d "$T/.repo" ] || die "$T 不是repo源码树（没有.repo目录）"
T=$(cd "$T" && pwd)
DT=$T/device/huawei/gaokun3
SELF=vendor/gaokun3-patches
MAN=$T/.repo/local_manifests/local_manifest_gaokun3.xml
[ -f "$MAN" ] || die "未找到 $MAN：将gaokun-android的manifests/local_manifest_gaokun3.xml复制到该目录后执行repo sync"
if [ -n "$WANT" ]; then
    [ -f "$WANT" ] || die "未找到 $WANT"
    cmp -s "$WANT" "$MAN" || die "$MAN 与 $WANT 不同：复制后执行repo sync"
fi
[ -d "$T/$SELF" ] && [ "$(cd "$T/$SELF" && pwd -P)" = "$(cd "$G" && pwd -P)" ] ||
    die "须运行 $T/$SELF/scripts/prepare-tree.sh（源码树中由repo同步的本仓库），而不是 $G 中的副本"

echo "═══ 1. 钉住的项目 ═══"
[ -z "$WANT" ] || ok "local manifest与 $WANT 相同"
# 只核对本项目自己的仓库。其余按提交钉住的项目（如external/hexagonrpc）由crdroid-tree-fixes.py修补：
# repo sync因这些改动无法检出时，第5步会把它们恢复到清单版本，这里不能先拦下。
for path in "$SELF" device/huawei/gaokun3 vendor/huawei/gaokun3 bootable/gk3boot external/libcamera external/mesa3d; do
    rev=$(python3 -I - "$MAN" "$path" <<'PY'
import sys, xml.etree.ElementTree as ET
for p in ET.parse(sys.argv[1]).getroot().iter("project"):
    if p.get("path") == sys.argv[2]:
        print(p.get("revision") or "")
PY
)
    [[ $rev =~ ^[0-9a-f]{40}$ ]] || die "local manifest没有按提交钉住 $path"
    got=$(git -C "$T/$path" rev-parse HEAD 2>/dev/null) || die "未找到 $path：执行repo sync"
    [ "$got" = "$rev" ] || die "$path 在 ${got:0:12}，local manifest钉住的是 ${rev:0:12}：执行repo sync $path"
    dirty=$(git -C "$T/$path" status --porcelain) || die "无法读取 $path 的状态"
    [ -z "$dirty" ] || { echo "$dirty" | head -10 >&2; die "$path 有改动或多出的文件（见上）：提交或移走后再运行"; }
    ok "$path 在钉住的提交上（${rev:0:12}），没有改动"
done

echo "═══ 2. 不由本脚本获取的构建输入 ═══"
# 内核：BOARD_PREBUILT_DTBIMAGE_DIR会拼接目录中的全部.dtb；指纹HAL总会装入，内核缺驱动时录入才会失败。
PB=$DT/prebuilt-boot
if [ -f "$PB/vmlinuz.efi" ]; then
    n=0
    [ -d "$PB/dtb" ] && n=$(find "$PB/dtb" -maxdepth 1 -name '*.dtb' | wc -l)
    [ "$n" = 1 ] || die "prebuilt-boot/dtb/中有 $n 个.dtb，应恰好为1个"
    kcfg=$(python3 -I "$G/scripts/extract-kconfig.py" "$PB/vmlinuz.efi") ||
        die "无法读取prebuilt-boot/vmlinuz.efi的内核配置（见上）"
    grep -qx 'CONFIG_GAOKUN3_FPCMD=y' <<<"$kcfg" ||
        die "prebuilt-boot/vmlinuz.efi未开启CONFIG_GAOKUN3_FPCMD（指纹驱动）：用gaokun-android的scripts/kernel-prepare.sh重新配置并编译内核"
    # vendor仓库的拓扑中扬声器与有线耳机为拉取模式，内核须带linux-patches:patches/audio/0015–0018；缺少时
    # 构建照样通过，每次开始播放却会连续欠载重启数秒，欠载后还会回放环形缓冲里的旧数据。0017、0018没有可辨认的
    # 字符串，以0015的报错文字与0016的线程名格式串代表这一组（2–3ms块另需0019，但0019在镜像中无独立字符串可检）；
    # 镜像解压同scripts/extract-kconfig.py。
    kpull=$(python3 -I - "$PB/vmlinuz.efi" <<'PY'
import gzip, struct, sys
d = open(sys.argv[1], "rb").read()
if d[:2] == b"MZ" and d[4:8] == b"zimg":
    off, size = struct.unpack_from("<II", d, 8)
    d = gzip.decompress(d[off:off + size])
print(int(b"Failed to start Rx worker" in d and b"q6apm_pp%d\0" in d))
PY
    ) || die "无法读取prebuilt-boot/vmlinuz.efi的内核镜像（见上）"
    [ "$kpull" = 1 ] ||
        die "prebuilt-boot/vmlinuz.efi缺少linux-patches:patches/audio/0015–0018（扬声器与有线耳机拉取模式所需）：用gaokun-android的scripts/kernel-prepare.sh按钉住的linux-patches重新准备并编译内核"
    ok "内核：vmlinuz.efi与1个DTB，已开启指纹驱动，带拉取模式音频所需的补丁（0015–0018）"
    KERNEL=1
else
    echo "· prebuilt-boot/中尚无内核：构建前按prebuilt-boot/README.md编译并放入"
    KERNEL=0
fi
if [ "${GAOKUN3_DEV_BUILD:-}" = 1 ]; then
    [ -f "$DT/adb_keys" ] && [ "$(wc -c < "$DT/adb_keys")" -gt 500 ] ||
        die "开发构建（GAOKUN3_DEV_BUILD=1）需要adb公钥：cp ~/.android/adbkey.pub $DT/adb_keys"
    ok "adb_keys（开发构建）"
fi

echo "═══ 3. 设备树中的XML ═══"
(cd "$DT" && git ls-files -z '*.xml' | python3 -I -c '
import sys, xml.etree.ElementTree as ET
bad = 0
for p in sys.stdin.read().split("\0"):
    if not p:
        continue
    try:
        ET.parse(p)
    except ET.ParseError as e:
        print("  ✗ %s: %s" % (p, e))
        bad += 1
sys.exit(1 if bad else 0)') || die "设备树中有无法解析的XML（见上）"
ok "设备树中的XML均可解析"

echo "═══ 4. 不纳入版本控制的构建输入 ═══"
python3 -I "$G/scripts/fetch-gk3boot.py" "$DT/prebuilt-gk3boot" || die "无法获取gk3boot.lock钉住的统一启动入口（见上）"
# version须与二进制中的androidboot.bootloader=gk3boot-<version>一致。发布版的版本串以数字开头；二进制里另有第二级的标记
# gk3boot-second，按数字开头取就不会把它算进来。
v=$(head -n 1 "$DT/prebuilt-gk3boot/version")
e=$(LC_ALL=C grep -ao 'gk3boot-[0-9][A-Za-z0-9._+-]*' "$DT/prebuilt-gk3boot/gk3boot.efi" | sort -u | tr '\n' ' ')
[ "$e" = "gk3boot-$v " ] || die "prebuilt-gk3boot/version为 $v，gk3boot.efi中嵌入的是 ${e% }"
python3 -I "$G/scripts/fetch-fcitx5.py" "$DT/prebuilt-apps/fcitx5" || die "无法获取fcitx5-android（见上）"
# 设备树尚未带有prebuilt-apps/catshare/时（较早的设备仓库提交）跳过。
catshare=
if [ -d "$DT/prebuilt-apps/catshare" ]; then
    python3 -I "$G/scripts/fetch-catshare.py" "$DT/prebuilt-apps/catshare" || die "无法获取CatShare（见上）"
    catshare="、CatShare"
fi
python3 -I "$G/scripts/fetch-denoise-blobs.py" "$DT/denoise/prebuilt" || die "无法获取降噪服务所需的高通文件（见上）"
ok "统一启动入口 $v、fcitx5-android${catshare}与降噪服务所需的文件均已就位"

echo "═══ 5. patches/下的补丁 ═══"
python3 "$G/scripts/crdroid-tree-fixes.py" "$T" || die "应用patches/下的补丁失败（见上）"

echo
if [ "$KERNEL" = 1 ]; then
    ok "源码树已准备完成：source build/envsetup.sh && lunch lineage_gaokun3-cp2a-userdebug && m bacon superimage"
else
    ok "源码树已准备完成；将内核放入prebuilt-boot/后即可构建（见prebuilt-boot/README.md）"
fi
