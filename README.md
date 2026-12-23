<div align="center">

<img src="web/icons/Icon-192.png" width="108" height="108" alt="中工课表 ZUTClass Icon" />

# 中工课表 · ZUTClass

**专为中原工学院（Zhongyuan University of Technology）打造的液态玻璃风格校园课程表与生活助手**

开源 · 无广告 · 零追踪 · 全程本地优先

<p>
  <a href="https://github.com/51xuan/zutclass/releases/download/latest/zutclass.apk">
    <img src="https://img.shields.io/badge/Android-下载最新_APK_(v3.5.1)-22E57A?style=for-the-badge&logo=android&logoColor=06140E" alt="下载最新 APK" />
  </a>
  <a href="https://github.com/51xuan/zutclass/actions">
    <img src="https://img.shields.io/github/actions/workflow/status/51xuan/zutclass/build-apk.yml?style=for-the-badge&label=Build&color=149E5A" alt="Build Status" />
  </a>
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/License-MIT-1E293B?style=for-the-badge" alt="MIT License" />
  </a>
</p>

<p>
  <a href="#-快速下载与安装">快速安装</a> •
  <a href="#-核心功能一览">核心功能</a> •
  <a href="#-设计语言与交互亮点">液态玻璃设计</a> •
  <a href="#-宿舍电费云端中转与离线识图">电费查询方案</a> •
  <a href="#-本地预览与二次开发">本地开发</a>
</p>

</div>

---

## ✨ 为什么做 ZUTClass？

日常查课表、看空教室、算绩点、查宿舍电费、找取件码，往往要在融合门户、教务系统、易校园（还得看摇一摇开屏广告）和各种快递 App 之间反复横跳。

**中工课表 · ZUTClass** 将中原工学院同学每天最高频的学业与生活场景整合进一款**轻量、零广告、原生级丝滑**的 Flutter 应用中，并深度适配龙湖校区、中原校区与航空港校区的官方作息与校历。

---

## 📲 快速下载与安装

- **直接下载正式签名版 APK**：[点击下载 zutclass.apk（latest）](https://github.com/51xuan/zutclass/releases/download/latest/zutclass.apk)
- **查看历史发布与 SHA-256 校验**：[GitHub Releases](https://github.com/51xuan/zutclass/releases/tag/latest)
- **支持系统**：Android 7.0+（已使用固定正式密钥签名，后续版本可直接覆盖升级，课表与个人数据无损保留）。

---

## 🎨 设计语言与交互亮点

- **Dark Luxury Liquid Glass（「玻璃档案」美学）**：深浅双模式独立调色，默认「翡翠黑曜」液态磨砂玻璃质感，搭配微光高光描边与自研 3D 玻璃档案文件夹。
- **可滑动光学放大液态玻璃 Dock**：
  - 支持**点击飞跃**与**手指按住横向拖滑**切换页面；
  - 滑行/拖动时透明液态玻璃水珠会腾空鼓起溢出底栏，对途经图标与文字呈现**凸透镜实时光学放大与高光折射**，到位后通过物理弹簧（`SpringSimulation`）弹性回落；
  - 5 个底栏图标均为**自定义矢量变形动效**：未选中为极简线条，选中后分别变形为贴合该页面的专属实心图标（扇形档案夹、迷你课表矩阵、翻页书本+绩点星、旋转罗盘指针、双向滑动开关）。
- **7 款深浅双适配内置背景 + 自定义壁纸**：内置「翡翠微光 / 极夜星云 / 冰川极光 / 龙湖烟雨 / 落日熔金 / 暖杏手账 / 极简纯境」实时缩略图画廊，并支持导入相册图片作为课表壁纸（独立调节透明度与高斯模糊）。

---

## 🧩 核心功能一览

| 模块 | 主要能力 |
| :--- | :--- |
| **档案（今日页）** | 3D 可拖拽星期玻璃档案卡、上下课分钟级倒计时与游标时间轴、龙湖/中原校区实时天气与穿衣带伞建议（Open-Meteo）、明日课程预告、自定义模块排序与「龙湖小橘猫」互动彩蛋 |
| **课表（周课表）** | 一键内置**融合门户 / WebVPN / 教务大厅**登录提取金智 Ehall 官方课表；支持**课前完全自定义提前分钟数（1~180 分钟）系统通知提醒**（自动避开法定节假日与停课、支持重启后自动恢复）、WakeUp CSV / JSON 导入、调休换课、课表美化参数与 `.ics` 日历导出 |
| **学习（学业与考试）** | **全学期历年成绩自动拉取**（支持合并/覆盖导入、按学期筛选、各学期 GPA 走势图与 GPA 模拟算分器）、官方考试安排与座位号一键导入、作业/考试倒计时、2026–2027 中工官方校历、离线 `ZUT1:` 口令好友共同空课比对 |
| **校园（生活助手）** | **宿舍电费查询与耗电趋势预测**（详见下方）、**官方空闲教室 10 节状态一键抓取与按节筛选**、快递短信一键解析取件码 + 直达菜鸟/拼多多/淘宝/支付宝身份码、龙湖/中原校区建筑检索与地铁城郊线通勤指南 |
| **桌面小组件（5 款）** | **自适应系统深浅色液态玻璃皮肤**（浅色冰玉霜白 / 深色翡翠黑曜）原生 Android AppWidget：**今日课表（4×2）**、**下节课倒计时（2×2）**、**宿舍电量（2×2，低电量红字预警）**、**课表电量二合一（4×2，左右双区独立直达课表/电费）**、**龙湖小橘猫（2×2）** |

---

## ⚡ 宿舍电费：云端中转 + 离线识图双方案

针对易校园 App 开屏广告多、接口需要登录态的问题，ZUTClass 提供三层降级可用的电费方案：

1. **云端中转一键查（推荐，免抓包免广告）**：
   - 仓库内置免费的 [Cloudflare Workers / Python 电费中转服务端](server/zut-electricity-proxy/README.md)，已深度适配中原工学院易校园 **ISIMS 协议**（支持龙湖校区北苑/南苑/中原校区在线选房与照明电/空调电查询）。
   - 部署到个人 Cloudflare Workers 后 7×24 小时云端在线（电脑关机不影响），在 App 内选好寝室即可一键刷新剩余电量并绘制 7 天 / 30 天耗电曲线。
2. **截图分享离线 OCR 识别**：
   - 内置离线中文识别引擎（Google ML Kit Chinese，无需联网与 Google 服务），在易校园截一张电量图 → 系统分享到「中工课表」或在 App 内选图，自动识别度数、房间号与照明/空调表类型。
3. **手动记账兜底**：
   - 随时手动录入电量与充值记录，自动排除充值跳变计算日均耗电与预计可用天数，低于阈值自动预警。

---

## 🛠️ 项目结构

```text
zutclass/
├── lib/
│   ├── app.dart                      # 主壳层、小组件路由与系统分享接收
│   ├── core/                         # 数据模型（课表/成绩/考试/电费/空教室/调休/校历）与状态管理
│   ├── data/                         # 中工融合门户 WebView 提取器、易校园 ISIMS 服务、天气服务
│   ├── theme/                        # 8 套明暗主题色板与课表液态玻璃配色
│   └── ui/                           # 档案/课表/学习/校园/设置页面、液态玻璃 Dock 与 3D 档案组件
├── android/                          # 原生 Kotlin 桥接（桌面小组件、深度链接、离线 OCR、Cookie 管理）
├── server/zut-electricity-proxy/     # 中工易校园电费查询中转服务（Cloudflare Worker & Python）
├── test/                             # 核心解析与电费/绩点/空教室/调休单元测试
└── .github/workflows/build-apk.yml   # GitHub Actions 自动化检测、单测与签名 Release 打包
```

---

## 💻 本地预览与二次开发

### 环境要求
- Flutter `3.50+`（Dart `3.14+`）
- Java 17 + Android SDK（仅本地编译 APK 时需要；也可直接推送 GitHub Actions 自动编译）

### 常用命令

```bash
# 安装依赖
flutter pub get

# 静态检查与单元测试
flutter analyze
flutter test

# 编译 Android 正式包
flutter build apk --release
```

### Windows 快速手机视口热重载预览（无需模拟器）

```powershell
.\preview-chrome.ps1
```

该脚本会在 Chrome 中以 `430×932` 手机比例启动实时预览，修改 UI 后在终端按 `r` 即可秒级热重载。

---

## 🔒 隐私与免责声明

- **本地优先**：你的课表、成绩、待办、取件码、电量记录等全部保存在手机本地，应用不含任何统计埋点或广告 SDK。
- **官方认证**：教务数据提取均在 App 内置 WebView 中由本人通过中原工学院官方统一身份认证登录后执行，应用**不会保存、上传或明文记录你的学号密码**。
- **开源项目**：本项目为中工学生个人兴趣开发的非官方开源工具，与中原工学院官方及易校园无隶属关系，仅供校内学习交流与日常便利使用。

## 📄 开源许可

本项目基于 [MIT License](LICENSE) 开源，欢迎中原工学院校友与同学提交 Issue / PR 一起完善！

<div align="center">
  <sub>博学弘德 · 自强不息 — Made with ❤️ for ZUT</sub>
</div>
