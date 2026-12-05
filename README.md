# 土豆 Tudou

一台放在女儿书桌上的 AI 机器人。Espressif ESP32-S3 + 小智（xiaozhi）固件 + DeepSeek。
服务形态可选：**A 零维护**（连 xiaozhi.me）／**B 自建服务端**，见 [PLAN.md](PLAN.md) D2。

- 中文名：**土豆** ｜ 英文名：**Tudou**
- 唤醒词：**「土豆」**（拼音 `tu dou`，ESP32-S3 MultiNet 自定义）+ 按键唤醒兜底；M1 先用预设「你好小智」验证链路，M2 再换
- 外壳：自制 3D 打印（无打印机，外送代打），正面铭牌 `土豆 / Tudou`
- 供电：USB-C 直供 5V，无电池

## 目标

| # | 需求 | 本项目的实现手段 | 状态 |
|---|---|---|---|
| 1 | 外壳自己 3D 打印 | OpenSCAD 参数化建模 → 外送代打（无打印机，见 06-case） | 规范已定，待 M3 |
| 2 | 联网使用 DeepSeek 等模型 | ESP32-S3 Wi-Fi → **A: xiaozhi.me 官方云** / B: 自建服务端 → DeepSeek | 固件已就绪 |
| 3 | 语音识别 + 语音合成 | 设备端 ESP-SR 离线唤醒；云端 ASR + TTS（A 档用官方，B 档可换 DeepSeek 接口） | 固件已就绪 |
| 4 | 直接供电不用电池 | USB-C 5V 常供 + 物理静音开关 | 待启动 |

> 服务形态默认 **A 档（零维护，连 xiaozhi.me）**，半小时可用；自建是可选升级项。理由见 [docs/08-adr-server-or-direct.md](docs/08-adr-server-or-direct.md) 第 9 节。

## 现在在哪一步

见 [PLAN.md](PLAN.md)。当前进度：**M0 阶段（环境与服务端，无需硬件）**

## 目录结构

```
Tudou/
├── README.md              项目总览
├── PLAN.md                主计划：里程碑、验收标准、风险、决策点
├── docs/
│   ├── README.md          文档索引与完成状态
│   ├── 01-bom.md      ✅  物料清单（下单用）
│   ├── 02-wiring.md   ✅  接线表（对着插线用）
│   ├── 03-firmware.md ✅  云端编译、烧录、唤醒词三方案
│   ├── 04-server.md   ⏳  自建服务端部署        → M0 产出
│   ├── 05-persona.md  ⏳  「土豆」人格提示词     → M2 产出
│   ├── 06-case.md     ✅  外壳规范与外送打印（尺寸 ⏳ 待实测）
│   ├── 07-safety.md   ✅  隐私、内容边界、依赖风险
│   └── 08-adr-server-or-direct.md ✅ ADR：为何必须有个服务端
├── firmware/          ✅  sdkconfig.append（全注释，M1 不动配置）+ 说明
├── .github/workflows/build-firmware.yml ✅ 云端编译固件
├── server/                [M0] 服务端配置模板、人格、启动脚本
├── case/                  [M3] OpenSCAD 源码与导出的 STL/3MF
└── scripts/
    └── check-env.ps1 ✅   环境自检（只读）
```

`✅` 现在就能用；`⏳` 要等对应里程碑实测后补全，不提前写猜测内容。

## 关键外部项目

| 项目 | 作用 | 许可证 |
|---|---|---|
| [78/xiaozhi-esp32](https://github.com/78/xiaozhi-esp32) | 设备端固件（v2.5.2，需 ESP-IDF ≥ 6.0.1） | MIT |
| [xinnan-tech/xiaozhi-esp32-server](https://github.com/xinnan-tech/xiaozhi-esp32-server) | 后端服务（Python/Java/Vue） | MIT |
| [xiaozhi.dev](https://xiaozhi.dev/docs/usage/hardware-guide/) | 硬件搭建与接线文档（社区中文站） | — |
