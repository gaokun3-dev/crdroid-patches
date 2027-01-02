# gaokun3的crDroid补丁队列

华为MateBook E Go（Snapdragon 8cx Gen 3 / SC8280XP，代号gaokun3）的crDroid 17（Android 17）补丁队列与源码树准备脚本，在crDroid源码树中位于`vendor/gaokun3-patches`。设备树之外的AOSP与crDroid项目的改动以补丁形式存放在本仓库，每次`repo sync`之后由准备脚本按编号打在各项目的清单版本上。

## 相关仓库

| 仓库 | 内容 |
| --- | --- |
| [gaokun-android](https://github.com/gaokun3-dev/gaokun-android) | local manifest（按提交钉住本仓库及下列各仓库）、内核准备脚本、安装器、发布脚本与文档 |
| [android_device_huawei_gaokun3](https://github.com/gaokun3-dev/android_device_huawei_gaokun3) | 设备树，位于`device/huawei/gaokun3` |
| [android_vendor_huawei_gaokun3](https://github.com/gaokun3-dev/android_vendor_huawei_gaokun3) | 专有二进制文件，位于`vendor/huawei/gaokun3` |
| [gk3boot](https://github.com/gaokun3-dev/gk3boot) | 统一启动入口，位于`bootable/gk3boot` |
| [libcamera](https://github.com/gaokun3-dev/libcamera)、[mesa](https://github.com/gaokun3-dev/mesa) | 相机HAL使用的libcamera与构建`vulkan.freedreno`的Mesa，分别位于`external/libcamera`与`external/mesa3d` |
| [linux-patches](https://github.com/gaokun3-dev/linux-patches) | 内核补丁队列与配置脚本 |

其他仓库的文档与注释中，`crdroid-patches:patches/<目录>/<编号>`指本仓库中的补丁。

## 准备源码树

构建步骤见gaokun-android的[`docs/BUILDING.zh-CN.md`](https://github.com/gaokun3-dev/gaokun-android/blob/dev/docs/BUILDING.zh-CN.md)。本仓库由local manifest同步至源码树，每次`repo sync`之后在源码树根目录运行：

```sh
bash vendor/gaokun3-patches/scripts/prepare-tree.sh . --manifest <gaokun-android>/manifests/local_manifest_gaokun3.xml
```

须运行源码树中的这份脚本，而不是另行克隆的副本：打入的补丁与下载所依据的钉住版本都取自它所在的提交。`--manifest`可以省略；给出时先核对源码树中的local manifest与该文件相同，以免更新gaokun-android后忘记复制，按旧的钉住版本准备源码树。脚本依次完成以下步骤，任何一步失败即停止：

1. 核对本仓库、设备树、vendor仓库、gk3boot、libcamera与Mesa在local manifest钉住的提交上，且没有改动。
2. 检查不由脚本获取的构建输入：内核（设备树的`prebuilt-boot/`，须恰好有一个DTB、开启指纹驱动，并带扬声器与有线耳机拉取模式所需的linux-patches:`patches/audio/0015`–`0018`；2–3ms块另需`0019`，无独立镜像字符串未在此核验）与开发构建所需的`adb_keys`。
3. 检查设备树中的XML均可解析。
4. 下载并校验不纳入版本控制的构建输入：统一启动入口（[`fetch-gk3boot.py`](scripts/fetch-gk3boot.py)，按设备树中的`prebuilt-gk3boot/gk3boot.lock`）、预装中文输入法fcitx5-android（[`fetch-fcitx5.py`](scripts/fetch-fcitx5.py)）、预装互传应用CatShare（[`fetch-catshare.py`](scripts/fetch-catshare.py)，设备树带有`prebuilt-apps/catshare/`时）与降噪服务所需的高通QNN运行库和CDSP外壳（[`fetch-denoise-blobs.py`](scripts/fetch-denoise-blobs.py)）。
5. 由[`crdroid-tree-fixes.py`](scripts/crdroid-tree-fixes.py)应用`patches/`下的补丁。项目已是“清单版本＋全部补丁”时不做改动；否则先恢复至清单版本，再按编号重新应用补丁，**这些项目中的本地改动与未跟踪文件会被清除，HEAD回到清单版本，本地提交不再参与构建**。`repo sync`因本地改动无法检出某个项目时，运行一次准备脚本即可将其恢复至清单版本。

运行期间不要同时构建。

编写或修改补丁时，本仓库在源码树中的副本有改动或不在钉住的提交上，准备脚本的第1步会停止。此时在副本中改动补丁后直接运行`python3 vendor/gaokun3-patches/scripts/crdroid-tree-fixes.py .`：它只应用补丁，不核对钉住的版本。

## 目录结构

| 路径 | 内容 |
|---|---|
| `patches/<目录>/` | 每个目录对应源码树中的一个项目，目录与项目路径的对应关系在[`scripts/crdroid-tree-fixes.py`](scripts/crdroid-tree-fixes.py)的`PROJECTS`中 |
| [`scripts/prepare-tree.sh`](scripts/prepare-tree.sh) | 准备源码树（见上节） |
| [`scripts/crdroid-tree-fixes.py`](scripts/crdroid-tree-fixes.py) | 将`patches/`下的补丁打在各项目的清单版本上 |
| `scripts/fetch-*.py` | 下载并校验不纳入版本控制的构建输入，`--check`只核对现有文件 |
| [`scripts/extract-kconfig.py`](scripts/extract-kconfig.py) | 从内核镜像中取出编译时的`.config`（第2步检查指纹驱动时使用） |

## 补丁

| 目录 | 源码树中的项目 | 内容 |
|---|---|---|
| [`hardware-interfaces/`](patches/hardware-interfaces/) | AOSP `hardware/interfaces` | Audio AIDL primary HAL外设连接、麦克风地址、数据驱动采集、ALSA硬件定拍播放、低延迟块与period数、播放/采集厂商钩子、APEX命名空间、蓝牙HFP输出流、播放中切换输出设备、断开设备期间跳过的帧计入播放位置、外接设备按连接类型与jack状态选择ALSA设备（DisplayPort音频）、按PCM单独设定播放period数、低延迟输出按整块设置period并在起播前预填环形缓冲（2–3ms块需`linux-patches:patches/audio/0019`）、播放钩子延迟上报；Wi-Fi HAL由SoC序列号派生稳定的出厂MAC地址 |
| [`drm-hwcomposer/`](patches/drm-hwcomposer/) | AOSP `external/drm_hwcomposer` | 10-bit客户端目标帧缓冲、内置屏sRGB/Display P3切换、压暗图层走GPU、内置屏HDR10/HLG声明、多余光标平面的警告每条管线只打印一次、为没有EDID的连接器（内置屏DSI）生成识别数据以接入多台外接显示器、内置屏的首次模式设置推迟到第一帧（属性`vendor.hwc.drm.defer_first_modeset`，默认关闭）、旋转图层只设置一个旋转位，没有平面能旋转时只将旋转图层交给GPU合成 |
| [`v4l2-codec2/`](patches/v4l2-codec2/) | AOSP `external/v4l2_codec2` | 压缩输入队列设置最小分辨率、驱动推迟CAPTURE格式时不建立初始输出队列、设备节点扫描到`/dev/video63`、默认档次表加入10位档次、HEVC CSD合并入首帧、字节缓冲模式使用dmabuf ID、HDR静态元数据传递、编码器输入块CPU读用途、HEVC编码组件、单平面编码输入的缓冲长度、解码输入缓冲区按码流分配（需`linux-patches:patches/iris/0016`）、编码转换帧按驱动格式中的高分配、编码器宏块码率控制与GOP长度分开设置（需`linux-patches:patches/iris/0018`）、解码器丢弃重新分配前的复用帧、尺寸变化时上报画面尺寸、10位档次声明P010输出、编码器丢帧时完成对应的工作项、编码器release()时释放实例计数、轮询线程不再在POLLERR与POLLPRI上空转、解码器出错后停止轮询、VP9默认解码级别补上5.1与5.2、编码器HEVC Main 10与10位码流的色彩参数和HDR10元数据 |
| [`tinyalsa/`](patches/tinyalsa/) | AOSP `external/tinyalsa_new` | `sw_params`从refined `hw_params`推导；输出请求满缓冲预填时将`start_threshold`同步缩放至refined `buffer_size` |
| [`frameworks-base/`](patches/frameworks-base/) | AOSP/crDroid `frameworks/base` | 开机20分钟后不再压缩全部系统进程、选定的应用在GL_VERSION中读到高通驱动版本（Parts的GPU驱动兼容设置）、启动最近任务的过渡带屏幕旋转时交给默认动画、侧边指纹提示支持左边缘的传感器、按应用开启的平行视界（兼容变更与窗口管理扩展库的规则转换，Parts的平行视界设置）、拖动分隔条时显示两侧页面的截图、自然方向为横屏的屏幕仍响应横屏请求、读取LineageSettings失败时system_server不再崩溃、应用进程重新读取`os.version`、为前台游戏保持GAME电源模式并申请Wi-Fi低延迟锁、内屏的触屏优先与桌面优先只按用户的选择切换（Parts的桌面模式开关）、为选定的应用按竖屏自然方向上报运动传感器坐标、允许`ro.usb.userspace.aoa.enabled`直接启用用户态AOA（`aoad`） |
| [`system-core/`](patches/system-core/) | crDroid `system/core`（healthd、init） | 锁屏充电信息在没有`battery`电源节点时改用已识别的电池节点、init不再覆盖验证启动状态与构建属性（`SPOOF_SAFETYNET`）、不设置`ro.kernel.version` |
| [`hexagonrpc/`](patches/hexagonrpc/) | linux-msm `external/hexagonrpc`（由本地清单引入） | 路径各段去掉尾随的CR（传感器DSP固件在Windows上编译） |
| [`vendor-gapps/`](patches/vendor-gapps/) | MindTheGapps `vendor/gapps`（可选，未同步时跳过） | 去掉Google开机向导，以及与crDroid模块名、安装路径冲突的`libjni_latinimegoogle`、`google.xml`与`gms_fsverity_cert.der`，为跨设备通行密钥配置Google Play服务的`RemoteService` |
| [`build-make/`](patches/build-make/) | crDroid `build/make` | 构建指纹的变体段为`user`，与`ro.build.type`一致 |
| [`frameworks-av/`](patches/frameworks-av/) | crDroid `frameworks/av`（Codec2） | 没有ION时，由gralloc分配的线性块照常映射 |
| [`packages-modules-intentresolver/`](patches/packages-modules-intentresolver/) | crDroid `packages/modules/IntentResolver` | 分享界面支持默认固定的应用（由RRO配置，用户取消固定后不再恢复） |
| [`packages-modules-wifi/`](patches/packages-modules-wifi/) | crDroid `packages/modules/Wifi` | 软件PNO只由overlay开启、新网络默认使用按网络固定的随机MAC地址 |
| [`frameworks-opt-net-wifi/`](patches/frameworks-opt-net-wifi/) | crDroid `frameworks/opt/net/wifi`（WifiTrackerLib） | 没有保存配置的网络默认显示按网络固定的随机MAC地址 |
| [`minigbm/`](patches/minigbm/) | AOSP `external/minigbm` | 所有平台的P010缓冲区均可用于显示 |
| [`webrtc/`](patches/webrtc/) | AOSP `external/webrtc` | 允许设备树使用`webrtc_audio_processing`（通话回声消除） |
| [`packages-apps-lmofreeform/`](patches/packages-apps-lmofreeform/) | crDroid `packages/apps/LMOFreeform`（小窗，编入`services.jar`） | 新开小窗按屏幕形状而非旋转角决定横竖、调整大小后浮窗视图与小窗虚拟显示的尺寸保持一致、拖动缩放时横向窗口不再变为方形、小窗按应用要求的横竖方向确定形状 |
| [`angle/`](patches/angle/) | AOSP `external/angle`（GLES驱动） | 导入RGB565外部缓冲区时不改用BGR565（上游回移；此前在Turnip上，经EGLImage导入的RGB565 AHardwareBuffer红蓝互换） |
| [`system-netd/`](patches/system-netd/) | LineageOS `system/netd` | 将可绕过VPN与按UID本地路由排除规则置于按UID隐式物理网络规则之前，并按网络ID与子优先级限定本地路由规则，修复开启可绕过VPN时直连TCP/UDP流量绕过隧道的问题 |
| [`system-usb/`](patches/system-usb/) | LineageOS `system/usb` | 主机打开AOA接口并清除端点停滞状态时，`aoad`重新提交被取消的读请求，对单个短包的写入最多重试一次 |
| [`packages-modules-bluetooth/`](patches/packages-modules-bluetooth/) | crDroid `packages/modules/Bluetooth` | 仅在启用A2DP硬件卸载时禁用LHDCv5，非卸载设备继续通过主机软件编码器启用LHDCv5 |
| [`packages-apps-settings/`](patches/packages-apps-settings/) | crDroid `packages/apps/Settings` | 开发者选项的蓝牙A2DP采样率对话框增加176.4/192.0 kHz选项；蓝牙设备详情主页面在缺少“更多设置”入口或子页未显示对应配置文件时保留配置文件开关可见 |

## 编号与格式

1. **目录内局部编号**：每个目录从`0001`起连续编号，文件名为`NNNN-<topic>.patch`。编号即应用顺序，放进目录即生效；补丁之间有上下文依赖时，依赖方编号在后。新项目须新建目录，并在`crdroid-tree-fixes.py`的`PROJECTS`中登记项目路径。
2. **头部**：补丁使用标准英文mbox头部（`From:` / `Subject: [PATCH] ...` / `---`），由`git format-patch -N`生成，不手写diff。说明部分写明现象、原因与改动的理由。
3. **溯源标签**：`---`分隔线之前附带两个Trailer（遵循DEP-3与Yocto/OpenEmbedded规范）：
   - `Origin:`：`local`（本项目编写）、`backport, <commit / MR / URL>`（自上游回移）或`other, <URL>`（移植或参考自第三方）。
   - `Upstream-Status:`：`Backport [<ref>]`（上游已合入或在审，基线升级包含后即可删除）、`Pending`或`Inappropriate [<reason>]`（如`[Android-specific]`、`[device-specific policy]`）。
4. **删除不再需要的补丁**：已被上游包含或被替代的补丁直接删除，Git历史会保留它们。

## 提交改动

请直接向本仓库的`lineage-24.0`分支提交PR；合入后在gaokun-android的`manifests/local_manifest_gaokun3.xml`中更新本仓库的锁定提交。

## 许可

GPL-3.0-or-later（[LICENSE](LICENSE)），与gaokun-android相同。
