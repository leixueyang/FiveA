# FiveA · 小A标

将状态栏显示的 `5G+` 替换为 `5Gᴀ`。

仅在运营商上报 NR 载波聚合时执行替换。未接入 5G-A 网络时，状态栏保持显示 `5G`。已在 iOS 17.3.1 验证，手机状态栏与 CarPlay 同步生效。

## 显示机制

iOS 状态栏的网络类型标识取自 `SystemStatusUI.framework` 的本地化字符串表。`5G+` 条目原为北美运营商的毫米波网络预留，国内网络不会触发。

需要先在运营商配置文件中将该上报类型映射为 5G+：把 Overlay 中的 `DataIndicatorOverrideForNRMmwave` 设为 `NRPlus`。设置生效后状态栏显示 `5G+`，插件再将其替换为 `5Gᴀ`。

5G-A 的接入能力由网络侧提供。速率上限取决于基站的载波聚合配置和套餐，插件不参与这一层。

## 适用条件

系统需 iOS 16.4 或更高。`5G+` 的相关键值自该版本起才被系统识别，更低版本上状态栏不会出现 `5G+`，插件不会触发。

设备需已越狱，无根与隐根环境均可。

IPCC 需 64.0 以上，实测联通 65.0.3、移动 65.0.4 可用。

机型方面，联通与移动的 IPCC 中 `DataIndicatorOverrideForNRMmwave` 只出现在 D83/D84 与 D93/D94 两组 override 文件里（对应 A17 Pro 及更新芯片的机型），D73/D74 组没有该键。

所在位置需有 5G-A 覆盖。移动 n41 的部署密度高于联通 n78，同一位置可能只有移动显示。

iOS 18.4 起系统原生显示 `5G-A`，无需安装本插件。

## 下载

当前版本：[FiveA_1.1.1.deb](https://github.com/leixueyang/FiveA/releases/latest)

历史版本：[github.com/leixueyang/FiveA/releases](https://github.com/leixueyang/FiveA/releases)

rootless 包，隐根环境需先用 RootHide Patcher 转换。

## 安装

### 1. 刷入 IPCC

电脑安装爱思助手，连接设备后进入工具箱，选择「更新 IPCC 文件」，导入对应运营商的 ipcc 文件并执行更新。

完成后进入「设置 → 通用 → 关于本机」核对运营商版本号是否变化。未变化时重复刷入，该操作不保证一次成功。双卡设备需分别刷入，刷入前建议重启至未越狱状态。

### 2. 修改 Overlay

用 Filza 打开：

```
/var/mobile/Library/Carrier Bundles/Overlay/
```

查找文件名包含运营商代码（联通 `46001`，移动 `46000`）且版本号与本机一致的文件。可能存在多个，需全部修改。

将 `DataIndicatorOverrideForNRMmwave` 的值由 `NRCA` 改为 `NRPlus`。文件中没有该键时手动添加，类型为 String。

如需在设置中显示独立 5G 与 VoNR 开关，同时添加 `Show5GStandaloneSwitch` 与 `ShowVoNRSwitch`，值设为 `true`。

### 3. 锁定权限

在 Filza 中打开 `/var/mobile/Library/Carrier Bundles/`，点击 `Overlay` 文件夹右侧的 ⓘ 图标，进入属性页。

下拉到「权限」一栏，三行按下列方式勾选：

- 所有者：读、执行
- 组：读、执行
- 其他：读、执行

写权限三项全部取消，对应数值为 `0555`。部分 Filza 版本可直接在输入框填写 `0555`。

继续下拉到底部，打开「应用到文件及子文件」，再点「储存设置」。

验证方式是重新进入 `Overlay` 属性页，权限显示 `040555` 即为生效（`04` 是目录类型位，实际权限为 0555）。重启后仍保持该数值，说明锁定成功。

未锁定权限时，重启后 CommCenter 会重写该目录下的 plist，修改失效。下次刷入 IPCC 前，按同样方式改回 `0777`，即三行的读写执行全部勾选。

### 4. 安装插件

隐根环境先安装 RootHide Patcher（源 `https://roothide.github.io/`）。打开后选择 Select .deb file，选中安装包，模式保持默认，点击 Convert .deb。转换完成后选择 Sileo 安装，随后重启用户空间。

## 验证

拨号界面输入 `*3001#12345#*` 进入 Field Test，查看聚合带宽 `aggregated_dl_bw`。超过 100MHz 表示正在进行载波聚合。仅显示图标而带宽未达该值，说明该基站为双载波配置。

移动与广电的显示门槛高于联通：3CC 且总带宽 ≥180MHz 才显示 5GA，电信与联通为 3CC ≥130MHz 或 2CC ≥200MHz。该标准来自终端白皮书。

## CarPlay

1.0.0 在 CarPlay 上不显示。该环境中的字符虽在同一进程内获取，但取自 `CarPlayUI.framework` 自身的 bundle。1.0.0 的本地化 hook 按 bundle 前缀过滤，未处理该请求。

1.1.0 起改为按 key 匹配，查询 `5G+` 即替换。已在车机验证，可正常同步。

日志默认开启，上限 500 条，仅记录与 5G 相关的查询，稳定后可关闭。

## 卸载

在 Sileo 中卸载 FiveA，重启用户空间，状态栏恢复显示 `5G+`。

需要同时还原 IPCC 层时，将 Overlay 权限改回 `0777`，把 `NRPlus` 改回 `NRCA` 或删除该键，随后重启。

## 参考

- https://www.feng.com/post/13950046 （15 系开 5GA 教程，改键与 0555 权限的出处）
- https://www.feng.com/post/13896641 （标题即标注 iOS 16.4 以上的版本要求，另含键名全表与失败救援）
- https://www.feng.com/post/13900165 （挂载改字形的老办法，效果与本插件等价）

## 许可

MIT，完整条款见 [LICENSE](LICENSE)。刷入 IPCC 与修改系统文件均存在风险，系统停止签名的情况下出现问题无法通过重装系统恢复。
