### AnyKernel3 Ramdisk Mod Script
## KernelSU by Jiaxi

### AnyKernel setup
# global properties
properties() { '
kernel.string=KernelSU by Jiaxi
do.devicecheck=0
do.modules=0
do.systemless=0
do.cleanup=1
do.cleanuponabort=0
device.name1=
device.name2=
device.name3=
device.name4=
device.name5=
supported.versions=
supported.patchlevels=
supported.vendorpatchlevels=
'; } # end properties

### AnyKernel install
## boot shell variables
block=boot
is_slot_device=auto
ramdisk_compression=auto
patch_vbmeta_flag=auto
no_magisk_check=1

# import functions/variables and setup patching
. tools/ak3-core.sh

kernel_version=$(cat /proc/version | awk -F '-' '{print $1}' | awk '{print $3}')
case $kernel_version in
    5.1*) ksu_supported=true ;;
    6.1*) ksu_supported=true ;;
    6.6*) ksu_supported=true ;;
    *) ksu_supported=false ;;
esac

# Locate the encrypted image archive. Do not hard-code a non-ASCII name.
find_7z(){
  for f in *.7z; do
    if [ -f "$f" ]; then
      echo "$f"
      return 0
    fi
  done
  return 1
}

unpack_image(){
  password="501b10728d2cb08abe16eb8b0bdee33c9d2382e1"
  ARCHIVE=$(find_7z)
  if [ -n "$ARCHIVE" ]; then
    tools/magisktool x -p"${password}" "$ARCHIVE"
    if [ $? -eq 0 ]; then
      ui_print "内核镜像解包完成。"
    else
      ui_print "内核镜像解包失败，安装器将退出。"
      abort
    fi
  else
    ui_print "未找到内核镜像压缩包，安装器将退出。"
    abort
  fi
}

soft_prop() {
  _soft_prop_value=""
  if command -v getprop >/dev/null 2>&1; then
    _soft_prop_value=$(getprop "$1" 2>/dev/null)
  fi
  if [ -z "$_soft_prop_value" ]; then
    for _soft_prop_file in /system/build.prop /vendor/build.prop /product/build.prop /odm/build.prop /odm/etc/build.prop; do
      if [ -f "$_soft_prop_file" ]; then
        _soft_prop_value=$(grep "^$1=" "$_soft_prop_file" 2>/dev/null | tail -n 1 | cut -d= -f2-)
        [ -n "$_soft_prop_value" ] && break
      fi
    done
  fi
  printf '%s\n' "$_soft_prop_value"
}

soft_feature_explain() {
  ui_print "以下为本包实际功能逐项说明："
  if [ -z "$target_features" ] || [ "$target_features" = "未提供" ]; then
    ui_print "未找到功能参数记录，请以包根目录说明文档为准。"
    return
  fi

  _soft_old_ifs="$IFS"
  IFS=';'
  for _soft_item in $target_features; do
    _soft_key="${_soft_item%%=*}"
    _soft_value="${_soft_item#*=}"
    case "$_soft_key" in
      bbr)
        case "$_soft_value" in
          default) ui_print "BBR：已加入 BBR 等拥塞控制算法，并设为默认 TCP 拥塞控制。" ;;
          true) ui_print "BBR：已加入 BBR 等算法，默认算法不强制改变。" ;;
          false) ui_print "BBR：未额外加入 BBR 等拥塞控制算法。" ;;
          *) ui_print "BBR：当前值为 $_soft_value。" ;;
        esac
        ;;
      kpm)
        case "$_soft_value" in
          true) ui_print "KPM：已启用 KPM 扩展功能。" ;;
          *) ui_print "KPM：未启用 KPM 扩展功能。" ;;
        esac
        ;;
      susfs)
        case "$_soft_value" in
          true) ui_print "SUSFS：已启用，用于增强挂载隐藏相关能力。" ;;
          *) ui_print "SUSFS：未启用。" ;;
        esac
        ;;
      lz4)
        case "$_soft_value" in
          true) ui_print "LZ4/Zstd：已加入 LZ4 1.10.0 与 zstd 1.5.7 相关补丁。" ;;
          *) ui_print "LZ4/Zstd：未加入额外 LZ4/Zstd 补丁。" ;;
        esac
        ;;
      lz4kd)
        case "$_soft_value" in
          true) ui_print "LZ4KD：已加入 LZ4KD 压缩支持。" ;;
          *) ui_print "LZ4KD：未启用。" ;;
        esac
        ;;
      droidspaces)
        case "$_soft_value" in
          extend) ui_print "Droidspaces：已启用扩展模式，包含 namespace、NTSync、EVDI 等容器相关配置。" ;;
          standard) ui_print "Droidspaces：已启用标准容器支持。" ;;
          *) ui_print "Droidspaces：未启用。" ;;
        esac
        ;;
      rekernel)
        case "$_soft_value" in
          true) ui_print "Re-Kernel：已启用。" ;;
          *) ui_print "Re-Kernel：未启用。" ;;
        esac
        ;;
      adios)
        case "$_soft_value" in
          true) ui_print "ADIOS：已加入 ADIOS IO 调度器。" ;;
          *) ui_print "ADIOS：未启用。" ;;
        esac
        ;;
      scx)
        case "$_soft_value" in
          true) ui_print "风驰/SCX：已加入风驰调度相关补丁，会改变部分任务调度和 CPU 放置策略。" ;;
          *) ui_print "风驰/SCX：未启用。" ;;
        esac
        ;;
      better_net)
        case "$_soft_value" in
          true) ui_print "better_net：已启用 ipset、iptables、扩展 netfilter/BPF 等网络功能配置。" ;;
          *) ui_print "better_net：未启用。" ;;
        esac
        ;;
      bbg)
        case "$_soft_value" in
          true) ui_print "BBG：已启用基带守护，会拦截不受信任进程写入受保护分区。"; ui_print "BBG 例外：仅放行进程 lpadd_auto，路径 /dev/tmp/opbatt/lpadd_auto。" ;;
          *) ui_print "BBG：未启用。" ;;
        esac
        ;;
      *) ui_print "功能项 $_soft_key：当前值 $_soft_value。" ;;
    esac
  done
  IFS="$_soft_old_ifs"
}
soft_device_check() {
  target_device="未提供"
  target_label="未提供"
  target_source="未提供"
  target_scheduler="未提供"
  target_kernel="未提供"
  target_release="未提供"
  target_suffix="未提供"
  target_build_time="未提供"
  target_ksu_type="未提供"
  target_ksu_version="未提供"
  target_build_id="未提供"
  target_build_commit="未提供"
  target_features="未提供"

  if [ -f "$home/jiaxi-build-info" ]; then
    while IFS= read -r _soft_line; do
      [ -n "$_soft_line" ] || continue
      _soft_key="${_soft_line%%=*}"
      _soft_value="${_soft_line#*=}"
      case "$_soft_key" in
        target_device) target_device="$_soft_value" ;;
        target_label) target_label="$_soft_value" ;;
        source_branch) target_source="$_soft_value" ;;
        scheduler_patch) target_scheduler="$_soft_value" ;;
        kernel_version) target_kernel="$_soft_value" ;;
        kernel_release) target_release="$_soft_value" ;;
        kernel_suffix) target_suffix="$_soft_value" ;;
        kernel_build_time) target_build_time="$_soft_value" ;;
        ksu_type) target_ksu_type="$_soft_value" ;;
        ksu_version) target_ksu_version="$_soft_value" ;;
        build_id) target_build_id="$_soft_value" ;;
        build_commit) target_build_commit="$_soft_value" ;;
        features) target_features="$_soft_value" ;;
      esac
    done < "$home/jiaxi-build-info"
  fi

  current_device=$(soft_prop ro.product.device)
  current_model=$(soft_prop ro.product.model)
  current_build=$(soft_prop ro.build.display.id)
  current_release=$(soft_prop ro.build.version.release)
  current_hardware=$(soft_prop ro.boot.hardware)
  current_kernel=$(uname -r 2>/dev/null)
  [ -n "$current_kernel" ] || current_kernel=$(awk '{print $3}' /proc/version 2>/dev/null)

  ui_print " "
  ui_print "=============================================="
  ui_print "  Re-Jiaxi 内核刷入前信息核对"
  ui_print "=============================================="
  ui_print "这个包是为以下目标设备构建的："
  ui_print "目标设备：$target_label"
  ui_print "设备标识：$target_device"
  ui_print "源码分支：$target_source"
  ui_print "风驰补丁：$target_scheduler"
  ui_print "内核版本：$target_kernel"
  ui_print "完整版本：$target_release"
  ui_print "内核后缀：$target_suffix"
  ui_print "KernelSU：$target_ksu_type / $target_ksu_version"
  ui_print "构建时间：$target_build_time"
  ui_print "构建 ID：$target_build_id"
  ui_print "构建提交：$target_build_commit"
  ui_print "功能参数：$target_features"
  soft_feature_explain
  ui_print "----------------------------------------------"
  ui_print "当前设备：${current_device:-未知}"
  ui_print "当前型号：${current_model:-未知}"
  ui_print "当前系统：${current_build:-未知}"
  ui_print "当前 Android：${current_release:-未知}"
  ui_print "当前硬件：${current_hardware:-未知}"
  ui_print "当前内核：${current_kernel:-未知}"
  ui_print "----------------------------------------------"
  ui_print "目标设备是构建时选择的设备，当前设备是本次刷入所在设备。"
  ui_print "两者不一致时，请先退出并核对，不要直接继续。"
  ui_print "接下来会写入当前设备的 boot/init_boot 分区。"
  ui_print "功能参数的完整解释见包根目录的说明与更新日志。"
  ui_print "未获得明确确认前，安装器不会执行任何写入操作。"
  ui_print "=============================================="
}

soft_find_getevent() {
  for _soft_candidate in /system/bin/getevent /system/xbin/getevent /vendor/bin/getevent; do
    if [ -x "$_soft_candidate" ]; then
      printf '%s\n' "$_soft_candidate"
      return 0
    fi
  done
  if command -v getevent >/dev/null 2>&1; then
    command -v getevent
    return 0
  fi
  return 1
}

soft_confirm_continue() {
  _soft_result=""
  _soft_getevent="$(soft_find_getevent || true)"
  _soft_has_input=0
  for _soft_event in /dev/input/event*; do
    if [ -e "$_soft_event" ]; then
      _soft_has_input=1
      break
    fi
  done

  if [ -n "$_soft_getevent" ] && [ "$_soft_has_input" -eq 1 ]; then
    _soft_key_file="$home/.jiaxi-soft-key"
    rm -f "$_soft_key_file"
    ui_print " "
    ui_print "=============================================="
    ui_print "  请选择本次操作"
    ui_print "  1. 音量上键：确认继续刷入"
    ui_print "  2. 音量下键：退出刷写"
    ui_print "=============================================="
    ui_print "继续刷入会写入当前设备的 boot/init_boot 分区。"
    ui_print "未收到明确按键前，不会解包或执行任何写入操作。"
    ui_print "安装器正在监听全部输入设备，请现在按音量上键或音量下键。"
    while [ -z "$_soft_result" ]; do
      "$_soft_getevent" -qlc 1 > "$_soft_key_file" 2>/dev/null
      _soft_getevent_rc=$?
      if [ "$_soft_getevent_rc" -ne 0 ]; then
        ui_print "无法读取音量键输入。"
        ui_print "诊断：getevent=$_soft_getevent，返回值=$_soft_getevent_rc。"
        ui_print "为防止误刷，安装器将退出，不执行写入。"
        rm -f "$_soft_key_file"
        abort "未获得明确确认，安装已取消。"
      fi
      if grep -q 'KEY_VOLUMEUP' "$_soft_key_file" 2>/dev/null; then
        _soft_result=continue
      elif grep -q 'KEY_VOLUMEDOWN' "$_soft_key_file" 2>/dev/null; then
        _soft_result=cancel
      fi
    done
    rm -f "$_soft_key_file"
  elif [ -t 0 ]; then
    ui_print " "
    ui_print "=============================================="
    ui_print "  请选择本次操作"
    ui_print "  1 = 确认继续刷入"
    ui_print "  2 = 退出刷写"
    ui_print "=============================================="
    while [ -z "$_soft_result" ]; do
      ui_print "请输入 1 或 2："
      read -r _soft_answer || { _soft_result=cancel; break; }
      case "$_soft_answer" in
        1|y|Y) _soft_result=continue ;;
        2|n|N) _soft_result=cancel ;;
        *) ui_print "输入无效，请重新输入 1 或 2。" ;;
      esac
    done
  else
    ui_print "无法读取音量键，也无法读取终端输入。"
    ui_print "为防止误刷，安装器不会自动继续，将退出刷写。"
    abort "未获得明确确认，安装已取消。"
  fi

  if [ "$_soft_result" = "cancel" ]; then
    ui_print "已选择退出刷写。"
    abort "刷写已取消，未写入任何分区。"
  fi
  ui_print "已确认继续刷入。"
}
ui_print "  -> 内核支持检查：$( [ "$ksu_supported" = true ] && echo 通过 || echo 不通过 )"
$ksu_supported || abort "  -> 当前设备不是受支持的 GKI 内核，已退出。"

soft_device_check
soft_confirm_continue

unpack_image

# boot install
if [ -L "/dev/block/bootdevice/by-name/init_boot_a" -o -L "/dev/block/by-name/init_boot_a" ]; then
    split_boot
    flash_boot
else
    dump_boot
    write_boot
fi
## end boot install