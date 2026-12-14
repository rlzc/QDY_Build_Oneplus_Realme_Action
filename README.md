# Jiaxi OnePlus/Realme SM8750 Kernel Build

基于公开的 OnePlus/Realme SM8750 内核构建流程整理的个人分支，目标设备包括一加 13 等 SM8750 机型。

本分支的重点：

- 清理原有的 原有上游推广信息；
- 内核和管理器显示名称统一为 `Re-Jiaxi`；
- 加入可选的 BBR 三档配置；
- 保留 CUBIC、SUSFS、KPM、LZ4、Droidspaces、ADIOS、风驰和 BBG 等选项；
- 生成 AK3 包后再做品牌清理和校验，避免只改 workflow 文本但产物仍有残留。

## 分支

```text
main             原仓库基线
jiaxi-bbr-clean  当前修改分支
```

本分支不会修改 `main`，需要确认后再合并。

## 主要输入

| 输入 | 说明 |
|---|---|
| `device_name` | 目标机型，一加 13 选择 `oneplus_13` |
| `ksu_type` | `bakasu` / `sukisu` / `ksunext` / `ksu` / `none` |
| `enable_susfs` | 是否启用 SUSFS |
| `kpm_enable` | 是否启用 KPM |
| `lz4_enable` | lz4 1.10.0 + zstd 1.5.7 |
| `lz4kd_enable` | LZ4KD 补丁 |
| `droidspaces_enable` | `false` / `standard` / `extend` |
| `enable_ReKernel` | Re-Kernel |
| `enable_Adios` | ADIOS 调度器 |
| `enable_scx` | 风驰调度 |
| `better_net` | 网络功能增强 |
| `enable_bbg` | BBG 基带守护 |
| `bbr_enable` | `false` / `true` / `default` |
| `ccache_update` | 更新 ccache |
| `ccache_debug` | 上传 ccache 调试日志 |

## BBR 选项

```text
false    不加入额外拥塞控制算法
true     加入 BBR/CUBIC/Vegas/NV/Westwood/HTCP，但默认仍为 CUBIC
default  加入上述算法，并将 BBR 设为默认
```

`default` 会在构建时检查生成的 `out/.config`，必须包含：

```text
CONFIG_TCP_CONG_BBR=y
CONFIG_DEFAULT_TCP_CONG="bbr"
```

刷入后验证：

```sh
su -c 'sysctl -n net.ipv4.tcp_congestion_control'
su -c 'sysctl -n net.ipv4.tcp_available_congestion_control'
```

## 构建

1. 打开 GitHub Actions；
2. 选择 `Build_oneplus_sm8750`；
3. 选择机型 `oneplus_13`；
4. 需要 BBR 默认时选择 `bbr_enable=default`；
5. 首次建议将 `enable_release` 设为 `false`，只检查构建；
6. 构建成功后下载 AK3 artifact。

## 品牌清理

构建流程会在打包前处理内核 Image 和后处理 AK3：

- 删除/替换 原有上游推广字符串；
- `kernel.string` 统一为 `KernelSU by Jiaxi`；
- `AnyKernel3` 显示为 `AnyKernel3 by Jiaxi`；
- 内核版本显示目标为 `...-Re-Jiaxi`；
- 打包后执行残留检查，发现原上游推广字符串会直接让构建失败。

## 刷入前信息核对

所有通过工作流生成的 AK3 包都会携带 `jiaxi-build-info`，刷入阶段会显示：

- 目标机型和源码分支；
- 当前设备的 `ro.product.device`、型号、系统版本和内核版本；
- KSU 类型/版本、构建 ID、提交和功能状态。

这不是硬性机型校验，但必须先明确确认。SukiSU Ultra 的 AK3 执行环境会通过绝对路径 `/system/bin/getevent` 监听全部输入设备，音量上键确认继续刷入，音量下键退出刷写；只有确实无法打开输入设备或 getevent 返回错误时才退出，不会自动继续。最终是否刷入由使用者自行核对决定。

## 包内说明与更新日志

每个 AK3 包根目录都会生成 `Re-Jiaxi-说明与更新日志.md`，内容包括目标设备、源码分支、内核版本、KSU 版本、全部功能参数解释、BBG 电池模块白名单、刷入前中文核对、强制确认菜单、刷入流程和校验信息。该文档是静态说明，不参与刷入流程。

## 安全提醒

刷入第三方内核前备份 `boot`/`init_boot`，确认 fastboot 可用，并确保有回档方案。
