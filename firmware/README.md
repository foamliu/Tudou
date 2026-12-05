# firmware/

存放**我们自己的**固件配置，不存放上游代码。上游 `78/xiaozhi-esp32` 在云端编译时临时克隆，不入库。

| 文件 | 作用 |
|---|---|
| `sdkconfig.append` | 追加到上游 `sdkconfig.defaults` 的编译选项。默认全注释（M1 不动配置） |
| `README.md` | 本文件 |

## 编译方式

**默认走云端**，本地不需要 ESP-IDF：

GitHub 仓库页 → Actions → `Build Firmware (Tudou)` → Run workflow

| 参数 | 值 |
|---|---|
| board | `bread-compact-wifi` |
| variant | `bread-compact-wifi`（自带 OLED 128×32 配置） |
| xiaozhi_ref | `v2.5.2` |

产物：`merged-binary.bin`，烧到 **0x0**。详细步骤见 `docs/03-firmware.md`。

## 为什么不把上游代码放进来

- 上游 34k star、一周几十次提交，跟着走会被改坏；用固定 ref 更稳。
- 上游要求 ESP-IDF ≥ 6.0.1，本地装那套在 Windows 上要 8–10GB 且驱动问题多。
- 我们真正需要定制的地方只有三处：**板型配置**（sdkconfig）、**唤醒词**（assets.bin）、**人格**（在服务端，不在固件里）。

## 什么时候才需要本地 ESP-IDF

只有"要改 C++ 源码（加新板型、改交互逻辑）"时才值得。改配置和唤醒词都不需要。

## 本地编译（备用）

```powershell
# 安装（只做一次，约 10GB）
git clone -b release/v6.1 --recursive https://github.com/espressif/esp-idf.git C:\esp\esp-idf
cd C:\esp\esp-idf; .\install.ps1 esp32s3; .\export.ps1

# 编译
git clone --depth 1 https://github.com/78/xiaozhi-esp32.git C:\esp\upstream
cd C:\esp\upstream
idf.py set-target esp32s3
python scripts\build.py bread-compact-wifi --name tudou
```

> 路径必须全英文、无空格（`C:\esp\` 这种）。这不是洁癖，是 ESP-IDF 的硬要求。
