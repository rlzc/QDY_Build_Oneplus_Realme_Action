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

unpack_image
ui_print "  -> ksu_supported: $ksu_supported"
$ksu_supported || abort "  -> Non-GKI device, abort."

# boot install
if [ -L "/dev/block/bootdevice/by-name/init_boot_a" -o -L "/dev/block/by-name/init_boot_a" ]; then
    split_boot
    flash_boot
else
    dump_boot
    write_boot
fi
## end boot install