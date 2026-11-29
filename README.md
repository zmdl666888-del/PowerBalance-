# PowerBalance｜极致省电模块
# PowerBalance | Smart Battery & Power Management
原 PowerKing 模块更名。Bug 反馈：zmdl666888@gmail.com。
开发者：亦风信子QwQ

## 安装与使用
1. 已 Root、Android 10+。先备份数据，避免和其他后台管理模块同时启用。
2. 在 KernelSU / KernelSU Next / APatch / Magisk 管理器中本地安装 ZIP，重启。Magisk 需要支持 KSU WebUI 接口的额外 WebUI 宿主才能显示页面；模块脚本本身不依赖页面。
3. 进入 WebUI，选择模式和后台管理名单。默认名单为空，不擅自限制应用；轻度模式仅监测。极致模式也不会自动开启软冻结，需要手动启用和选应用。
4. 关闭总开关可恢复模块施加的待机桶限制；务必检查恢复记录为 0，再禁用、更新或卸载。不要直接删除目录。

## 实现说明
- 轻度：仅观察；均衡：15 分钟后 frequent；强力：10 分钟后 rare；极致：5 分钟后 rare，另可手动启用 restricted 软冻结。可单独自定义延迟；手动开启软冻结时可用于任何模式。四档不修改 CPU/GPU、FPS、刷新率、温控、游戏画质或系统电源模式。
- 只处理主用户、已明确选择的第三方桌面应用，且仅在明确检测到休眠、未充电、无唤醒锁、无该 UID 运行进程、非共享 UID 时；厂商输出不兼容则跳过。游戏/白名单优先。游戏名单为手动维护，亮屏统一保护，不依赖前台游戏识别。
- 软冻结不是 SIGSTOP、pm disable、force-stop 或真实进程冻结；仅限制后台任务和网络机会，可能延迟消息。避免选择重要消息、闹钟、导航、健康、支付类应用。
- 亮屏恢复依赖轮询（存在恢复记录时约 8 秒，系统挂起或命令延迟时可能更长）；总开关关闭后不再新增优化，服务在当前轮询周期结束后退出。待机桶是系统持久状态，若异常断电、管理器直接禁用或其他模块干预，可能需手动恢复。正常启动尝试恢复上次记录。
- 电源状态采样是只读信息，不是完整 Wakelock 归因。电池显示系统服务及内核 power_supply 提供的数据；新增电流绝对值、电池侧功率估算、健康状态、循环次数、容量和 OPLUS 扩展指标。未知项显示未知。UI 退出后不再定时读取；外观保存在 WebUI localStorage，运行配置保存在 /data/adb/powerbalance。配置导入为逐项写入，失败时可能部分生效且模块保持关闭。无网络请求。
- 液态玻璃采用实时背景模糊、半透明表面、边缘高光、可选 SVG 位移折射及速度相关滑块形变。底栏支持拖动和点击，页面过渡含短暂动态模糊；均可关闭，尊重系统减少动画设置。不支持折射的 WebView 保留磨砂，不支持背景模糊时回退为实色。不是原生 KSU 渲染器。名称、图标依赖宿主 API，失败时显示包名/字符图标。部分宿主可能不支持文件导出/导入。

## 紧急恢复
如果模块仍安装，在 root 终端执行：
```
su -c 'sh /data/adb/modules/powerbalance/scripts/control.sh stop'
```
如模块已移除，将 ZIP 内 emergency-restore.sh 解压到本地，再用 root shell 执行：
```
su -c 'sh /sdcard/Download/emergency-restore.sh'
```
脚本只读取 /data/adb/powerbalance/journal 中的记录并尝试恢复，不重置全部应用。恢复失败时保留记录，等待系统完全启动后重试。原记录缺失无法自动推断。不要手动清空 journal。

## 验证与限制
Beta：仅进行本地语法、模拟命令、压缩包检查，未在真实 Android/Root 管理器刷入。实际省电和性能影响尚未测量，不能保证绝对无损；不兼容机型可能只有只读监测。请使用备用机测试并对照平均 FPS、1% low、帧时间、待机耗电和通知延迟。

参考：KernelSU 模块与 WebUI 文档 https://kernelsu.org/zh_CN/guide/module-webui.html ；Android App Standby Buckets https://developer.android.com/topic/performance/appstandby ；Magisk 指南 https://github.com/topjohnwu/Magisk/blob/master/docs/guides.md 。

## Beta.2 WebUI 改动
- 独立常驻导航 DOM，状态轮询不再重建底栏；快速切换以最后一次选中为准，保存各页滚动位置。
- 新增玻璃折射和页面动态模糊开关；旧的外观配置保留，旧模糊值可在设置中调整（建议 8–12px）。
- 原版省电脚本和恢复脚本未改动，版本号与安装提示更新。开发者头像保留。
- 参考设计：KernelSU FloatingBottomBar.kt（https://github.com/tiann/KernelSU/blob/main/manager/app/src/main/java/me/weishu/kernelsu/ui/component/FloatingBottomBar.kt）及 LSPosed Material 导航布局（https://github.com/LSPosed/LSPosed/blob/master/app/src/main/res/layout/activity_main.xml）。Web 实现独立编写，未直接复制 Kotlin/Java 源代码。
- Beta.2 通过 JS/Shell 语法、CSS 顶层解析、模拟 DOM 导航状态、ZIP 完整性检查；当前环境浏览器策略阻止实际渲染，玻璃效果及安卓 WebView 兼容性尚未实测。

## 2.3.0 更新
- 参考用户提供的主题设置截图，采用蓝色胶囊开关、分组圆角卡片、独立的顶底栏模糊/悬浮/液态玻璃按钮设置；保留独立底栏、动态模糊、拖动吸附。参考 AndroidLiquidGlass 的 LiquidButton、LiquidToggle、LiquidBottomTabs；原生 Compose 不能直接运行在 WebView，本项目独立使用 CSS、SVG、JS 近似实现。不同 WebView 的折射支持有差异。
- 功能页电池监测：读取 dumpsys battery 及固定 sysfs 节点，显示电量、状态、温度、健康、当前电流绝对值、电压、瞬时电池侧功率、循环次数、剩余容量、满充/设计容量、OPLUS FCC/SOH/RM/Qmax/欠压阈值；不读取电池序列号。标准 Linux 节点按 uA/uV/uAh 转换，OPLUS FCC/RM 按 mAh、SOH 按百分比显示；厂商接口可能存在差异。功率为电池侧电压与电流绝对值乘积，不是整机输入功率。Qmax/欠压阈值以驱动原始值呈现。
- 最近 60 次有效功率采样；循环数按本地日期保存最近 366 天（仅打开监测页时更新，不补录缺失日期），支持 CSV 导出及清除。没有新增常驻电池服务、悬浮窗、通知栏监控、任意 Root 文件读取、未补偿健康反推或满充容量自动估算；这些未移植。
- 设置新增更名说明、开发者信息、反馈邮箱及可编辑反馈模板。邮件需要用户主动打开并发送；宿主不支持 mailto 或剪贴板时可手动复制。未自动上传日志。
- 保持 powerbalance 模块 ID，保留既有配置；不自动迁移其他 ID 的历史 PowerKing 安装，避免同时启用两个省电模块。
- 开源参考与鸣谢：Kyant0 / AndroidLiquidGlass（Apache-2.0），https://github.com/Kyant0/AndroidLiquidGlass ；dijia1124 / PlusPlusBattery（MIT），https://github.com/dijia1124/PlusPlusBattery ；感谢 shminer 的电池算法研究。本版本独立实现 WebUI 与只读电池脚本，未复制原生应用源码。
- 验证：本地语法、模拟电池输出及 ZIP 检查；真实 Android 刷入、WebView 渲染、传感器单位与续航效果仍待真机验证。当前浏览器禁止本地页面导航，未完成浏览器交互测试。
