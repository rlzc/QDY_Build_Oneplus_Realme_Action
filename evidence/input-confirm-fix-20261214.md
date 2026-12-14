# Pad 2 Pro 内核刷入音量键确认失败修复（2026-12-14）

## 现象

SukiSU Ultra 刷入 v1.9 Pad 2 Pro 包时，设备信息正常显示，但确认菜单出现后立即失败：

```text
无法读取音量键输入。
未获得明确确认，安装已取消。
```

用户没有获得按键时间，也没有执行分区写入。

## 根因

`anykernel_jiaxi.sh` 收集了全部 `/dev/input/event*`，然后执行：

```sh
getevent -qlc 1 $所有event设备
```

Android 的 `getevent` 只接受 **一个可选设备参数**，不接受多个设备。传入多个参数会立即输出 Usage 并返回错误，所以脚本马上进入 abort 分支。

设备实测：

```text
/system/bin/getevent -qlc 1 /dev/input/event0 /dev/input/event1 ... /dev/input/event8
=> Usage: getevent ... [device]
```

另外，SukiSU 的 AK3 执行环境可能没有把 `/system/bin` 留在 `PATH`，因此修复同时改为优先使用绝对路径。

## 修复

- 优先查找 `/system/bin/getevent`、`/system/xbin/getevent`、`/vendor/bin/getevent`。
- 不再拼接多个设备参数。
- 执行 `/system/bin/getevent -qlc 1`，不传设备参数，监听全部输入设备。
- 收到 `KEY_VOLUMEUP` 才继续；收到 `KEY_VOLUMEDOWN` 才退出。
- `getevent` 真正返回错误时才显示路径和返回码，便于后续诊断。

## 设备测试

在 OnePlus Pad 2 Pro（OPD2413 / OP615EL1 / Android 17 / 6.6.118）上做了不写分区的按键测试：

```text
getevent -p：正常列出 9 个输入设备
音量上键注入：getevent rc=0，输出 KEY_VOLUMEUP DOWN
音量下键注入：进入“已选择退出刷写”，abort rc=1
修复后的确认函数：上键返回 RESULT=continue
```

没有执行 boot/init_boot 写入。

## 修复包

- 桌面：`C:\Users\ASUS\Desktop\AK3_35307_oneplus_pad_2_pro_Jiaxi_Full_inputfix.zip`
- 设备：`/sdcard/Download/AK3_35307_oneplus_pad_2_pro_Jiaxi_Full_inputfix.zip`
- 项目输出：`E:\YoChu_Work_Area\output\qdy-jiaxi-pad2pro-inputfix-20261214\AK3_35307_oneplus_pad_2_pro_Jiaxi_Full_InputFix.zip`
- 字节数：`15,227,175`
- SHA-256：`7B49B2508746AD89D1C7A74BB3C279420F61B17A85D1EF8181C523F74DC9D35C`

该包只替换 AnyKernel3 确认脚本和包内说明，未重编内核 Image。

## 旧包

旧 v1.9 包已移到：

```text
E:\YoChu_Work_Area\projects\qdy-jiaxi-bbr-workflow\desktop-package-archive\20261214\AK3_35307_oneplus_pad_2_pro_Jiaxi_Full_v1.9.zip
```