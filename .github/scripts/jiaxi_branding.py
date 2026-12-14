#!/usr/bin/env python3
"""Remove QDY branding from the generated Image and AnyKernel3 tree.

The image replacements are deliberately length-preserving: the original
firmware contains C strings in read-only data, so replacing a string with a
shorter one plus NUL padding keeps all addresses and sizes unchanged.
"""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

QDY = "秋刀鱼".encode("utf-8")
IMAGE_REPLACEMENTS = (
    (b"TG@qdykernel", b"TG@Jiaxi"),
    (b"https://t.me/qdykernel", b"Jiaxi"),
    (b"qdykernel", b"Jiaxi"),
    (QDY, b"Jiaxi"),
)
TEXT_REPLACEMENTS = (
    (b"TG@qdykernel", b"TG@Jiaxi"),
    (b"https://t.me/qdykernel", b"Jiaxi"),
    (b"qdykernel", b"Jiaxi"),
    (b"QDY", b"JIAXI"),
    (b"qdy", b"Jiaxi"),
    (QDY, b"Jiaxi"),
    (b"Q1udaoyu", b"Jiaxi"),
    (b"Re-TG@Jiaxi", b"Re-Jiaxi"),
)


def safe_print(message: str) -> None:
    print(message.encode("utf-8", "backslashreplace").decode("ascii", "backslashreplace"))


def fixed_replace(data: bytearray, old: bytes, new: bytes) -> int:
    if len(new) > len(old):
        raise ValueError(f"replacement too long: {old!r} -> {new!r}")
    padded = new + b"\0" * (len(old) - len(new))
    count = 0
    pos = 0
    while True:
        i = data.find(old, pos)
        if i < 0:
            return count
        data[i : i + len(old)] = padded
        count += 1
        pos = i + len(old)


def verify_no_qdy_blob(data: bytes, label: str) -> None:
    leaked = []
    for token in (b"qdy", b"QDY", b"qdykernel", QDY):
        if token in data:
            leaked.append(token.decode("utf-8", "replace"))
    if leaked:
        raise RuntimeError(f"{label}: QDY branding remains: {leaked}")


def clean_image(path: Path) -> None:
    if not path.is_file():
        raise FileNotFoundError(path)
    data = bytearray(path.read_bytes())
    total = 0
    for old, new in IMAGE_REPLACEMENTS:
        total += fixed_replace(data, old, new)
    verify_no_qdy_blob(bytes(data), str(path))
    path.write_bytes(data)
    safe_print(f"Image branding cleaned: {path} replacements={total}")


def text_cleanup(path: Path) -> None:
    try:
        data = path.read_bytes()
        data.decode("utf-8")
    except UnicodeDecodeError:
        return
    original = data
    for old, new in TEXT_REPLACEMENTS:
        data = data.replace(old, new)
    if path.name == "anykernel.sh":
        text = data.decode("utf-8")
        text = re.sub(r"(?m)^kernel\.string=.*$", "kernel.string=KernelSU by Jiaxi", text)
        data = text.encode("utf-8")
    if path.name == "update-binary":
        data = data.replace(b"AnyKernel3 by osm0sis @ xda-developers", b"AnyKernel3 by Jiaxi")
        data = data.replace(b"AnyKernel3 by osm0sis", b"AnyKernel3 by Jiaxi")
    if data != original:
        path.write_bytes(data)
        safe_print(f"Text branding cleaned: {path}")


def install_standard_anykernel(root: Path) -> None:
    template = Path(__file__).with_name("anykernel_jiaxi.sh")
    if not template.is_file():
        raise FileNotFoundError(template)
    (root / "anykernel.sh").write_bytes(template.read_bytes())
    for relative in ("Jiaxi.txt", "tools/ak3-loader", "tools/patch_android"):
        path = root / relative
        if path.is_file():
            path.unlink()
            safe_print(f"Removed legacy loader payload: {relative}")
    for path in root.glob("*.txt"):
        path.unlink()
        safe_print(f"Removed legacy text payload: {path.name}")


def clean_ak3(root: Path) -> None:
    if not root.is_dir():
        raise FileNotFoundError(root)
    for path in sorted(root.rglob("*")):
        if not path.is_file():
            continue
        if path.name == "Image":
            clean_image(path)
            continue
        text_cleanup(path)
    install_standard_anykernel(root)
    for path in sorted(root.rglob("*"), reverse=True):
        if not path.is_file():
            continue
        if "qdy" in path.name.lower() or "秋刀鱼" in path.name:
            target = path.with_name("Jiaxi" + path.suffix)
            path.rename(target)
            safe_print(f"Renamed: {path.name} -> {target.name}")


def verify_ak3(root: Path) -> None:
    if not root.is_dir():
        raise FileNotFoundError(root)
    for relative in ("tools/ak3-loader", "tools/patch_android", "Jiaxi.txt"):
        if (root / relative).exists():
            raise RuntimeError(f"legacy loader payload remains: {relative}")
    anykernel = root / "anykernel.sh"
    if not anykernel.is_file() or b"kernel.string=KernelSU by Jiaxi" not in anykernel.read_bytes():
        raise RuntimeError("Jiaxi anykernel.sh was not installed")
    anykernel_text = anykernel.read_text(encoding="utf-8", errors="replace")
    if "/system/bin/getevent" not in anykernel_text:
        raise RuntimeError("AnyKernel3 volume-key reader must use the absolute getevent path")
    if 'getevent -qlc 1 $_soft_events' in anykernel_text:
        raise RuntimeError("AnyKernel3 passes multiple devices to getevent; this fails immediately")
    if '"$_soft_getevent" -qlc 1 >' not in anykernel_text:
        raise RuntimeError("AnyKernel3 all-device getevent confirmation check is missing")
    for path in sorted(root.rglob("*")):
        if not path.is_file() or path.name == "kernel.7z":
            continue
        data = path.read_bytes()
        try:
            data.decode("utf-8")
        except UnicodeDecodeError:
            continue
        verify_no_qdy_blob(data, str(path))
    for path in root.rglob("*"):
        if "qdy" in path.name.lower() or "秋刀鱼" in path.name:
            raise RuntimeError(f"QDY-named file remains: {path}")
    soft_info = root / "jiaxi-build-info"
    if not soft_info.is_file():
        raise RuntimeError("soft device check metadata is missing")
    soft_text = soft_info.read_text(encoding="utf-8", errors="replace")
    present = {
        line.split("=", 1)[0]
        for line in soft_text.splitlines()
        if "=" in line and not line.lstrip().startswith("#")
    }
    required = {
        "target_device",
        "target_label",
        "source_branch",
        "kernel_version",
        "kernel_release",
        "ksu_type",
        "ksu_version",
        "build_id",
        "soft_check_version",
    }
    missing = sorted(required - present)
    if missing:
        raise RuntimeError(f"soft device check metadata missing keys: {missing}")
    if "soft_check_version=1" not in soft_text:
        raise RuntimeError("unsupported soft device check metadata version")
    package_doc = root / "Re-Jiaxi-说明与更新日志.md"
    if not package_doc.is_file():
        raise RuntimeError("package documentation is missing")
    package_doc_text = package_doc.read_text(encoding="utf-8", errors="replace")
    for marker in (
        "# Re-Jiaxi 内核包说明与更新日志",
        "## 二、本包参数解释",
        "## 三、BBG 与电池模块",
        "## 四、刷入前信息核对与强制确认",
    ):
        if marker not in package_doc_text:
            raise RuntimeError(f"package documentation missing marker: {marker}")
    safe_print(f"AK3 branding verification passed: {root}")


def main() -> None:
    try:
        sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    except Exception:
        pass
    parser = argparse.ArgumentParser()
    parser.add_argument("mode", choices=("image", "ak3", "verify"))
    parser.add_argument("path")
    args = parser.parse_args()
    path = Path(args.path).resolve()
    if args.mode == "image":
        clean_image(path)
    elif args.mode == "ak3":
        clean_ak3(path)
    else:
        verify_ak3(path)


if __name__ == "__main__":
    main()
