#!/usr/bin/env python3
"""Generate a user-facing README/changelog inside an AnyKernel3 package."""

from __future__ import annotations

import argparse
import hashlib
from datetime import datetime, timezone
from pathlib import Path

DOC_NAME = "Re-Jiaxi-说明与更新日志.md"

FEATURES = {
    "bbr": (
        "BBR 拥塞控制",
        {
            "default": "加入 BBR/CUBIC/Vegas/NV/Westwood/HTCP 等算法，并将默认 TCP 拥塞控制设为 bbr。",
            "true": "加入 BBR 等算法，但默认算法仍由内核原有配置决定。",
            "false": "不额外加入 BBR 选项，保持源码原有拥塞控制配置。",
        },
    ),
    "kpm": (
        "KPM",
        {
            "true": "启用 KPM 支持。",
            "false": "未启用 KPM。",
        },
    ),
    "susfs": (
        "SUSFS",
        {
            "true": "启用 SUSFS 相关挂载隐藏能力。",
            "false": "未启用 SUSFS。",
        },
    ),
    "lz4": (
        "LZ4/Zstd",
        {
            "true": "加入 LZ4 1.10.0 与 zstd 1.5.7 相关补丁。",
            "false": "不加入额外 LZ4/Zstd 补丁。",
        },
    ),
    "lz4kd": (
        "LZ4KD",
        {
            "true": "加入 LZ4KD 压缩支持。",
            "false": "未加入 LZ4KD。",
        },
    ),
    "droidspaces": (
        "Droidspaces",
        {
            "extend": "启用完整扩展容器支持，包含额外的 namespace、NTSync、EVDI 等配置。",
            "standard": "启用基础容器支持。",
            "false": "不启用 Droidspaces 容器支持。",
        },
    ),
    "rekernel": (
        "Re-Kernel",
        {
            "true": "启用 Re-Kernel 支持。",
            "false": "未启用 Re-Kernel。",
        },
    ),
    "adios": (
        "ADIOS IO 调度器",
        {
            "true": "加入 ADIOS IO 调度器。",
            "false": "不加入 ADIOS。",
        },
    ),
    "scx": (
        "风驰/SCX",
        {
            "true": "加入风驰 SCX 调度相关支持。",
            "false": "不加入风驰 SCX 补丁。",
        },
    ),
    "better_net": (
        "better_net",
        {
            "true": "加入 ipset、iptables、扩展 netfilter/BPF 等网络功能配置。",
            "false": "保持基础网络配置，不加入高级网络扩展。",
        },
    ),
    "bbg": (
        "BBG 基带守护",
        {
            "true": "启用 Baseband Guard，默认阻止不受信任进程写入受保护分区。",
            "false": "未启用 BBG。",
        },
    ),
}


def read_info(root: Path) -> dict[str, str]:
    info_file = root / "jiaxi-build-info"
    info: dict[str, str] = {}
    if not info_file.is_file():
        return info
    for line in info_file.read_text(encoding="utf-8", errors="replace").splitlines():
        if not line or line.lstrip().startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        info[key.strip()] = value.strip()
    return info


def parse_features(raw: str) -> list[tuple[str, str, str, str]]:
    rows: list[tuple[str, str, str, str]] = []
    for item in raw.split(";"):
        if "=" not in item:
            continue
        key, value = item.split("=", 1)
        key = key.strip()
        value = value.strip()
        title, values = FEATURES.get(key, (key, {}))
        explanation = values.get(value, "该参数当前值没有内置解释，请结合构建参数理解。")
        rows.append((key, title, value, explanation))
    return rows


def archive_hash(root: Path) -> str:
    candidates = sorted(root.glob("*.7z"))
    if not candidates:
        return "未找到内层 7z 文件"
    digest = hashlib.sha256(candidates[0].read_bytes()).hexdigest().upper()
    return f"{candidates[0].name}: {digest}"


def build_document(root: Path) -> Path:
    info = read_info(root)
    def get(key: str, fallback: str = "未提供") -> str:
        return info.get(key) or fallback

    feature_rows = parse_features(get("features", ""))
    generated = datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M:%S UTC")
    lines = [
        "# Re-Jiaxi 内核包说明与更新日志",
        "",
        "> 本文件是面向使用者的说明文档。它不是安装脚本的一部分，AnyKernel3 "
        "刷入时只读取安装脚本和构建元数据，不会执行本文件中的内容。",
        "",
        "## 一、这个包是什么",
        "",
        f"- 目标设备：**{get('target_label')}**",
        f"- 设备标识：`{get('target_device')}`",
        f"- 源码分支：`{get('source_branch')}`",
        f"- 风驰补丁：`{get('scheduler_patch')}`",
        f"- 内核版本：`{get('kernel_version')}`",
        f"- 内核完整版本串：`{get('kernel_release')}`",
        f"- 内核后缀：`{get('kernel_suffix')}`",
        f"- KernelSU：`{get('ksu_type')}` / `{get('ksu_version')}`",
        f"- 构建 ID：`{get('build_id')}`",
        f"- 构建提交：`{get('build_commit')}`",
        f"- 构建时间：`{get('kernel_build_time')}`",
        f"- 文档生成时间：`{generated}`",
        "",
        "## 二、本包参数解释",
        "",
        "| 参数 | 当前值 | 含义 |",
        "| --- | --- | --- |",
    ]
    for key, title, value, explanation in feature_rows:
        lines.append(f"| `{key}` | `{value}` | {title}：{explanation} |")
    if not feature_rows:
        lines.append("| 未提供 | 未提供 | 构建元数据中没有功能参数记录。 |")

    lines += [
        "",
        "## 三、BBG 与电池模块",
        "",
        "本包启用的 Baseband Guard 对受保护分区的写入进行限制。为兼容 opbatt "
        "电池工具包的覆盖安装，构建时加入了窄范围例外：",
        "",
        "```text",
        "进程名：lpadd_auto",
        "可执行路径：/dev/tmp/opbatt/lpadd_auto",
        "```",
        "",
        "这不是全局放行 `super`，也不会放行所有 root/Magisk 进程。只有进程名和 "
        "可执行文件路径同时匹配时，安装器才会被放行。若模块作者更改安装器名称或路径，"
        "需要同步修改 BBG 策略。",
        "",
        "## 四、刷入前信息核对与强制确认",
        "",
        "AnyKernel3 刷入阶段会显示目标设备和当前设备信息，包括 `ro.product.device`、"
        "型号、系统版本、当前内核、源码分支、内核版本、KSU 版本、构建 ID 和功能状态。",
        "",
        "```text",
        "1. 音量上键：明确确认继续刷入",
        "2. 音量下键：退出刷写，不写入任何分区",
        "没有任何按键或无法读取音量键：安装器退出，不自动刷入",
        "```",
        "",
        "这不是硬性设备锁，但必须先明确确认才会执行解包和刷写。安装器使用"
        "`/system/bin/getevent` 监听全部输入设备，不需要传入多个设备参数。看到目标设备"
        "和当前设备不一致时，请按音量下键退出并重新核对。",
        "",
        "## 五、建议刷入流程",
        "",
        "1. 在平板或手机管理器中打开本 AK3 包。",
        "2. 先核对刷入界面的目标设备和当前设备。",
        "3. 确认源码分支、内核版本和功能参数与预期一致。",
        "4. 需要继续时按音量上键；需要退出时按音量下键，退出不会写入任何分区。",
        "5. 刷入完成后重启设备。",
        "6. 需要时执行本文件末尾的验证命令。",
        "",
        "刷入前请备份原始 `boot` / `init_boot`，并确认 Fastboot 可用。不要跨内核小版本"
        "直接刷入，例如不要拿 6.6.118 包去替代当前 6.6.57 系统。",
        "",
        "## 六、更新日志",
        "",
        f"- {generated}：生成本说明与更新日志文档。",
        "- 包内包含 Re-Jiaxi 刷入前信息核对和强制确认菜单：目标设备、当前设备、构建信息和音量键选择。",
        "- 包内包含完整功能参数说明、BBG 电池模块白名单说明和刷入核对步骤。",
    ]
    if feature_rows:
        lines.append("- 本包功能：" + "、".join(f"`{key}={value}`" for key, _, value, _ in feature_rows) + "。")
    lines += [
        "",
        "## 七、校验信息",
        "",
        f"- 内层压缩包：`{archive_hash(root)}`",
        "- 外层 AK3 包的 SHA-256 请查看构建产物清单、归档目录或发布页面；外层哈希不能"
        "写进包内自身，否则会造成循环校验。",
        "",
        "## 八、刷入后验证",
        "",
        "```sh",
        "su -c 'uname -r'",
        "su -c 'sysctl -n net.ipv4.tcp_congestion_control'",
        "su -c 'sysctl -n net.ipv4.tcp_available_congestion_control'",
        "su -c 'dmesg | grep -i baseband_guard'",
        "```",
        "",
        "## 九、已知限制",
        "",
        "- 本文档是静态说明，不会修改任何分区。",
        "- 不同管理器对音量键输入的暴露方式不同；未收到明确按键或 getevent 返回错误时会退出安装，不会自动继续。",
        "- opbatt 例外只针对固定进程名和固定可执行路径，不保证未来版本继续匹配。",
        "- 本包尚未在目标设备真机上完成所有功能组合的回归测试。",
        "",
    ]
    output = root / DOC_NAME
    output.write_text("\n".join(lines), encoding="utf-8")
    return output


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("root", type=Path)
    args = parser.parse_args()
    root = args.root.resolve()
    if not root.is_dir():
        raise SystemExit(f"not a directory: {root}")
    output = build_document(root)
    print(f"package documentation written: {output}")


if __name__ == "__main__":
    main()