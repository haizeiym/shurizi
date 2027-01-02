# 数日子

Flutter 版数日子。可运行于 Android、iOS 与 Web。

```bash
cd flutter
flutter pub get
flutter run -d chrome
```

## 打包与 Google Play 上架

### 1. 测试 APK 打包
```bash
flutter build apk --release
# 分架构减小单包体积：
flutter build apk --release --split-per-abi
```

### 2. Google Play 正式上架（AAB）
1. 生成上传签名密钥（只需执行一次，妥善备份 `.jks`，请勿提交到 Git）：
   ```bash
   keytool -genkey -v -keystore android/app/upload-keystore.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. 复制 `android/key.properties.example` 为 `android/key.properties`，填入密码与别名。
3. 执行 AAB 打包并上传至 Google Play Console：
   ```bash
   flutter build appbundle --release
   ```
   产物路径：`build/app/outputs/bundle/release/app-release.aab`。

### 3. iOS 打包
需先在 macOS 安装完整 Xcode 与 CocoaPods：
```bash
flutter build ios
```
