# 中工课表 · ZUTClass

专为**中原工学院（Zhongyuan University of Technology）**同学打造的开源、无广告 Flutter 校园生活与课程表 Android 应用（支持 Android 7.0+ 与 5 款桌面小组件）。

## 核心功能

- **今日页 & 实时倒计时**：上下课分钟级倒计时与进度条、今日课程时间轴、明日预告、龙湖/中原校区实时天气穿衣/带伞建议（Open-Meteo）、可拖拽调整首页模块顺序、互动「龙湖小橘猫」彩蛋。
- **周课表 & 中工教务一键导入**：
  - 内置官方教务登录页（直连 `https://jw.zut.edu.cn/jwapp/sys/wdkb/*default/index.do`），在页面完成统一身份认证 `authserver.zut.edu.cn` 登录后一键解析金智 Ehall 课表。
  - 同时支持 WakeUp CSV / 金智 JSON 粘贴导入、手动增删改课、单节标记停课，以及导出 RFC 5545 标准 `.ics` 学期日历。
- **龙湖 / 中原官方作息 & 2026–2027 官方校历**：
  - 依据教务处官方作息表（`jwc.zut.edu.cn/fwxx/zxsjb.htm`）内置龙湖校区与中原校区双作息，支持航空港/自定义节次微调。
  - 依据官方校历（`jwc.zut.edu.cn/fwxx/xl.htm`）内置 2026–2027 学年秋/春两学期 19 教学周、寒暑假、法定节假日及校运动会倒计时。
- **宿舍电量监控**：剩余电量看板、7 天 / 30 天耗电折线走势图、日均耗电与预计可用天数推算、低电量预警、支持手动记账/充值标记以及易校园/完美校园接口同步配置。
- **空闲教室 & 校园导览**：一键直达中工教务官方空闲教室（`jw.zut.edu.cn/jwapp/sys/kxjas`）、龙湖/中原离线示意地图建筑检索、跨校区班车及地铁城郊线通勤指南。
- **学习待办 & 好友共同空课**：作业/考试倒计时管理；生成支持隐藏课程名/教室的 `ZUT1:` 分享口令，全程离线比对多人共同空课大节。
- **个性化 & 5 款安卓桌面小组件**：7 套明暗主题（中工红韵、龙湖翠绿、奶油橘猫、晴空蓝、樱花校园、香芋紫、极简黑白）、自定义课表壁纸与透明度，以及「今日课表 4×2」「下节课倒计时 2×2」「宿舍电量 2×2」「课表电量二合一 4×2」「龙湖小橘猫 2×2」五款原生桌面小组件。

## 如何零环境自动打包 APK（最推荐）

你无需在本地安装 Android Studio 或 Flutter SDK：

1. 在 GitHub 新建一个仓库（公开或私有均可），将本项目代码推送到 `main` 分支：
   ```bash
   git init
   git add .
   git commit -m "init: 中工课表 ZUTClass v1.0.0"
   git branch -M main
   git remote add origin https://github.com/<你的用户名>/zutclass.git
   git push -u origin main
   ```
2. 打开仓库的 **Actions** 页面，等待 `Build Android APK` 自动运行完成（约 3~5 分钟）。
3. 在仓库右侧 **Releases → latest** 或该次 Action 的 **Artifacts** 中直接下载 `zutclass.apk`，传到安卓手机即可安装使用！

## 本地开发与构建

如本机已安装 Flutter（3.50+）与 Android SDK（JDK 17）：

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

## 开源许可

本项目基于 [MIT License](LICENSE) 开源。
