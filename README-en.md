# Jiaxi OnePlus/Realme SM8750 Kernel Build

Personal build branch for OnePlus/Realme SM8750 kernels, including OnePlus 13.

Highlights:

- Removes the previous previous upstream promotional text;
- Uses `Re-Jiaxi` as the displayed KernelSU name;
- Adds BBR selection: `false`, `true`, and `default`;
- Keeps CUBIC, SUSFS, KPM, LZ4, LZ4KD, Droidspaces, ADIOS, scheduling, and BBG options;
- Cleans and verifies the generated Image and AnyKernel3 package.

## Branch

```text
main             unmodified baseline
jiaxi-bbr-clean  current build changes
```

## BBR

```text
false    do not add extra congestion control algorithms
true     add BBR/CUBIC/Vegas/NV/Westwood/HTCP; default remains CUBIC
default  add the algorithms and make BBR the default
```

For `default`, the workflow verifies the generated kernel config contains:

```text
CONFIG_TCP_CONG_BBR=y
CONFIG_DEFAULT_TCP_CONG="bbr"
```

After flashing:

```sh
su -c 'sysctl -n net.ipv4.tcp_congestion_control'
```

Expected:

```text
bbr
```

## Build

Run the `Build_oneplus_sm8750` workflow, choose `oneplus_13`, and configure the feature options as needed. For a first build, set `enable_release=false` and download the AK3 artifact after a successful run.

## Branding cleanup

Before packaging, the workflow patches the kernel Image. After AnyKernel3 is generated, it rewrites text prompts and fails if original branding remains.

## Safety

Back up `boot` and `init_boot` before flashing a custom kernel and always keep a recovery path available.
