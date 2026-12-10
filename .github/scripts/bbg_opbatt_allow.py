#!/usr/bin/env python3
"""Allow only the opbatt installer helper to write the dynamic super partition.

The opbatt installer copies its lpadd_auto binary to /dev/tmp/opbatt/lpadd_auto
and uses it to replace vendor_dlkm inside /dev/block/by-name/super. BBG marks
KSU/Magisk SU processes as untrusted, so this narrow executable-path exception
lets the installer finish without opening super to every root process.
"""
from __future__ import annotations

import sys
from pathlib import Path

MARKER = "JIAXI_OPBATT_BBG_ALLOWLIST"
HELPER_ANCHOR = "static void bbg_log_deny_detail"


def fail(message: str) -> None:
    print(f"bbg_opbatt_allow: {message}", file=sys.stderr)
    raise SystemExit(1)


def main() -> None:
    if len(sys.argv) != 2:
        fail("usage: bbg_opbatt_allow.py <Baseband-guard directory>")

    root = Path(sys.argv[1]).resolve()
    source = root / "baseband_guard.c"
    if not source.is_file():
        fail(f"source not found: {source}")

    text = source.read_text(encoding="utf-8")
    if MARKER in text:
        print("bbg_opbatt_allow: already applied")
        return

    include = "#include <linux/sched/mm.h>\n"
    if include not in text:
        anchor = "#include <linux/fs.h>\n"
        if anchor not in text:
            fail("cannot find linux/fs.h include")
        text = text.replace(anchor, anchor + include, 1)

    helper = r'''
/* JIAXI_OPBATT_BBG_ALLOWLIST:
 * Narrow exception for the opbatt installer. Do not widen this to all SU
 * processes: that would defeat BBG's anti-format protection.
 */
static bool bbg_opbatt_installer(void)
{
	struct file *exe;
	char pathbuf[256];
	char *path;
	bool allowed = false;

	if (strcmp(current->comm, "lpadd_auto") != 0)
		return false;

	exe = get_task_exe_file(current);
	if (!exe)
		return false;

	path = d_path(&exe->f_path, pathbuf, sizeof(pathbuf));
	if (!IS_ERR(path) && path &&
	    strcmp(path, "/dev/tmp/opbatt/lpadd_auto") == 0)
		allowed = true;

	fput(exe);
	return allowed;
}

'''
    if HELPER_ANCHOR not in text:
        fail(f"cannot find helper anchor: {HELPER_ANCHOR}")
    text = text.replace(HELPER_ANCHOR, helper + HELPER_ANCHOR, 1)

    old = "if (likely(current_process_trusted()))"
    new = "if (likely(current_process_trusted() || bbg_opbatt_installer()))"
    if text.count(old) != 2:
        fail(f"expected 2 trusted checks, found {text.count(old)}")
    text = text.replace(old, new)

    old = "if (current_process_trusted())"
    new = "if (current_process_trusted() || bbg_opbatt_installer())"
    if text.count(old) != 1:
        fail(f"expected 1 inode trusted check, found {text.count(old)}")
    text = text.replace(old, new)

    source.write_text(text, encoding="utf-8")
    print("bbg_opbatt_allow: patched baseband_guard.c")


if __name__ == "__main__":
    main()
