# 本地秒级 UI 预览脚本（手机竖屏窗口大小 430x932，改代码后在终端按 r 即可 1 秒热重载）
$env:PUB_HOSTED_URL = "https://pub.flutter-io.cn"
$env:FLUTTER_STORAGE_BASE_URL = "https://storage.flutter-io.cn"
$env:PATH = "D:\flutter\bin;$env:PATH"

Set-Location $PSScriptRoot
flutter run -d chrome --web-browser-flag="--window-size=430,932"
