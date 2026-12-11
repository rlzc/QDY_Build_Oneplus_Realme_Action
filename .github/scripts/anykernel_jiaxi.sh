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
      ui_print "Image unpack complete"
    else
      ui_print "Image unpack failed"
      abort
    fi
  else
    ui_print "Kernel archive not found"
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

soft_device_check() {
  target_device="unknown"
  target_label="unknown"
  target_source="unknown"
  target_scheduler="unknown"
  target_kernel="unknown"
  target_release="unknown"
  target_suffix="unknown"
  target_build_time="unknown"
  target_ksu_type="unknown"
  target_ksu_version="unknown"
  target_build_id="unknown"
  target_build_commit="unknown"
  target_features="unknown"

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
  ui_print "  Re-Jiaxi soft device check"
  ui_print "=============================================="
  ui_print "Target device : $target_label"
  ui_print "Target id     : $target_device"
  ui_print "Source branch : $target_source"
  ui_print "Scheduler     : $target_scheduler"
  ui_print "Kernel        : $target_kernel"
  ui_print "Release       : $target_release"
  ui_print "Kernel suffix : $target_suffix"
  ui_print "KSU           : $target_ksu_type / $target_ksu_version"
  ui_print "Build time    : $target_build_time"
  ui_print "Build id      : $target_build_id"
  ui_print "Commit        : $target_build_commit"
  ui_print "Features      : $target_features"
  ui_print "----------------------------------------------"
  ui_print "Current device: ${current_device:-unknown}"
  ui_print "Current model : ${current_model:-unknown}"
  ui_print "Current build : ${current_build:-unknown}"
  ui_print "Android       : ${current_release:-unknown}"
  ui_print "Hardware      : ${current_hardware:-unknown}"
  ui_print "Current kernel: ${current_kernel:-unknown}"
  ui_print "----------------------------------------------"
  ui_print "This is a SOFT check, not a hard device lock."
  ui_print "Compare the target and current device yourself."
  ui_print "=============================================="
}

soft_confirm_continue() {
  _soft_result=""
  if command -v getevent >/dev/null 2>&1; then
    _soft_events=""
    for _soft_event in /dev/input/event*; do
      [ -e "$_soft_event" ] && _soft_events="$_soft_events $_soft_event"
    done
    if [ -n "$_soft_events" ]; then
      _soft_key_file="$home/.jiaxi-soft-key"
      rm -f "$_soft_key_file"
      getevent -ql $_soft_events > "$_soft_key_file" 2>/dev/null &
      _soft_pid=$!
      _soft_wait=0
      while [ "$_soft_wait" -lt 20 ]; do
        if grep -q 'KEY_VOLUMEUP' "$_soft_key_file" 2>/dev/null; then
          _soft_result=continue
          break
        fi
        if grep -q 'KEY_VOLUMEDOWN' "$_soft_key_file" 2>/dev/null; then
          _soft_result=cancel
          break
        fi
        sleep 1
        _soft_wait=$((_soft_wait + 1))
      done
      kill "$_soft_pid" 2>/dev/null
      wait "$_soft_pid" 2>/dev/null
      rm -f "$_soft_key_file"
      if [ "$_soft_result" = "continue" ]; then
        ui_print "Volume UP received: continuing."
      elif [ "$_soft_result" = "cancel" ]; then
        ui_print "Volume DOWN received: cancelling."
      else
        ui_print "No volume key received within 20 seconds."
        ui_print "Soft-check fallback: continuing installation."
        _soft_result=continue
      fi
    fi
  fi

  if [ -z "$_soft_result" ] && [ -t 0 ]; then
    ui_print "Type y to continue or n to cancel:"
    read -r _soft_answer
    case "$_soft_answer" in
      y|Y|yes|YES) _soft_result=continue ;;
      *) _soft_result=cancel ;;
    esac
  fi

  if [ -z "$_soft_result" ]; then
    ui_print "No interactive key input available."
    ui_print "Soft-check fallback: continuing installation."
    _soft_result=continue
  fi

  if [ "$_soft_result" = "cancel" ]; then
    abort "Installation cancelled by user."
  fi
}

unpack_image
ui_print "  -> ksu_supported: $ksu_supported"
$ksu_supported || abort "  -> Non-GKI device, abort."

soft_device_check
soft_confirm_continue

# boot install
if [ -L "/dev/block/bootdevice/by-name/init_boot_a" -o -L "/dev/block/by-name/init_boot_a" ]; then
    split_boot
    flash_boot
else
    dump_boot
    write_boot
fi
## end boot install