# 03 · 固件：编译、唤醒词、烧录、配网

> 依据：`78/xiaozhi-esp32` v2.5.2，板型 `bread-compact-wifi`，ESP-IDF `release-v6.1`。
> 引脚定义已与官方 `main/boards/bread-compact-wifi/config.h` 逐条核对。

## 一、三条路径，选一条

| 路径 | 需要什么 | 耗时 | 推荐度 |
|---|---|---|---|
| **A. 云端编译**（本仓库自带 workflow） | 一个 GitHub 账号，什么都不用装 | 首次 15–25 分钟 | ⭐ **推荐** |
| B. 本地 ESP-IDF | 装 8–10GB 工具链，Windows 上还有 Python/驱动坑 | 半天起步 | 只有要频繁改代码时才值得 |
| C. 用小智官方 release 现成固件 | 下载 .bin 直接烧 | 5 分钟 | 只适合"先看看长什么样" |

Windows 上选 A 的理由很实在：官方 README 自己都写"Linux is better than Windows for faster compilation and fewer driver issues"。

## 二、路径 A：云端编译（本项目默认）

工作流文件：`.github/workflows/build-firmware.yml`

**用法**：GitHub 仓库页 → Actions → `Build Firmware (Tudou)` → Run workflow，填三个参数：

| 参数 | 值 | 说明 |
|---|---|---|
| board | `bread-compact-wifi` | 面包板方案 |
| variant | `bread-compact-wifi` | 该变体自带 `CONFIG_OLED_SSD1306_128X32=y`，正好配我们的 128×32 小屏 |
| xiaozhi_ref | `v2.5.2` | 锁定版本，避免上游改坏 |

跑完在 Artifacts 里下载 `tudou-firmware-bread-compact-wifi-<run号>.zip`，里面是：
- `merged-binary.bin` —— **合并好的完整固件，烧到地址 0x0 即可**
- `v2.5.2_bread-compact-wifi.zip` —— 上游脚本产出的发布包

> 为什么用 `merged-binary.bin`：它已经把 bootloader（0x0）、分区表（0x8000）、应用、assets 全部合并，不需要你算偏移量、也不会漏烧分区表。这是新手最容易出错的地方。

## 三、烧录

**方案 1：乐鑫 Flash Download Tool（图形界面，推荐）**
1. 下载并打开 Flash Download Tool，选 `ESP32-S3`、`Develop`、串口（设备管理器里的 COMx）
2. 只加一行：文件 `merged-binary.bin`，地址填 **`0x0`**
3. FLASH 参数：SPI SPEED 80MHz，SPI MODE DIO，Flash Size 16MB
4. 点 START，看到 "FINISH" 即完成

**方案 2：esptool 命令行**
```powershell
pip install esptool
esptool.py --chip esp32s3 -p COM3 -b 460800 write_flash 0x0 merged-binary.bin
```
（COM3 换成你的实际串口；`423,460800` 报错就降到 115200）

**进不去下载模式怎么办**：按住板上的 **BOOT**（GPIO0）不放，点一下 RST，再松开 BOOT。

## 四、唤醒词：三套方案（重点）

### 事实澄清

小智的唤醒词**不是填字符串**，是加载 ESP-SR 的模型。`scripts/build.py` 里对模型名有硬性正则：
```
^wn(?:9[sl]?|10)_[a-z0-9_]+$
```
所以"M土豆土豆"这类任意字符串不能直接作为 WakeNet 唤醒词。

### 三套方案对比

| 方案 | 唤醒词 | 需要做什么 | 识别质量 | 阶段 |
|---|---|---|---|---|
| **① WakeNet 预设**（默认） | "你好小智" | 什么都不用做 | 最好（专门训练的模型） | **M1 先用它** |
| **② MultiNet 自定义** | **"tu dou"（土豆）** | 生成 `assets.bin` + 改 menuconfig + 重编译 | 较好，但比 WakeNet 差，需发音清晰 | **M2 换它** |
| ③ 按键唤醒 | 无（按 BOOT / GPIO0） | 接线即可，GPIO0 接地 | 100%，且不受环境噪音影响 | 随时可用，与①②并存 |

**③ 一定要做**，理由不只是兜底：她房间里不想大声喊唤醒词的时候，按一下就行。而且这从根本上消灭了"家里聊土豆会误触发"的问题——见 `PLAN.md` 风险表。

### 方案②的具体步骤（M2 做）

1. 打开 **xiaozhi-assets-generator**（浏览器本地运行，不联网上传）
2. 「唤醒词」标签页 → 选 **自定义唤醒词（MultiNet）**
   - 模型：`mn7_cn`（中文）
   - 拼音：`tu dou`
   - 阈值：先 30，误触发多就调高，喊不醒就调低
3. 顺带在「字体」「表情」标签页里把字体和 21 种表情配好 → 一起生成 `assets.bin`
4. 编译选项（`menuconfig` → Xiaozhi Assistant → **Wake Word Implementation Type**）：
   - 选 `Multinet model (Custom Wake Word)`
   - 等价 sdkconfig：`CONFIG_USE_CUSTOM_WAKE_WORD=y` + `CONFIG_SR_MN_CN_MULTINET7_QUANT=y`
5. 重新编译固件（本仓库 workflow 支持：把这几行写进 `firmware/sdkconfig.append` 即可）
6. 把 `assets.bin` 烧到 **assets 分区**（偏移看 `partitions/v2/16m.csv`，16MB Flash 的 assets 分区为 8MB）

**两个坑**：
- 只改 menuconfig 不换 assets.bin → 唤醒不了（模型和配置必须成对）
- 板子必须有 assets 分区（分区表 v2）。`bread-compact-wifi` + 16MB Flash 满足，启动日志里不该出现 `No assets partition found`

> **纪律**：M1 阶段**不要碰唤醒词**。先证明"能出声、能对话"，再换名字。否则一次失败你分不清是硬件、固件还是 assets 的问题。

## 五、配网与首次激活

1. 上电，设备进入配网模式（屏幕/日志会提示，通常是开一个热点或用 BluFi 小程序）
2. 手机连上，填家里 Wi-Fi 的 SSID + 密码（**2.4GHz**，ESP32 不支持 5GHz——这是最高频的坑）
3. 首次连接默认走 `xiaozhi.me`，需注册并绑定设备（M1 临时用）
4. **M2 必须改掉**：在设备设置里把 OTA/WebSocket 地址指向自建服务端（见 `docs/04-server.md`）

## 六、验收（M1 通过标准）

- [ ] 上电后串口/屏幕显示已连 Wi-Fi
- [ ] 说"你好小智"，设备亮灯并发出提示音
- [ ] 说一句话，1.5–2 秒内听到语音回答
- [ ] 连续追问 3 轮不断线
- [ ] 按 BOOT 键能打断它说话
- [ ] 断电重上电，自动重连，无需重新配网

## 七、固件相关文件

| 文件 | 作用 |
|---|---|
| `.github/workflows/build-firmware.yml` | 云端编译 |
| `firmware/sdkconfig.append` | 追加到上游 `sdkconfig.defaults` 的编译选项（M2 用） |
| `firmware/README.md` | 固件目录说明 |
