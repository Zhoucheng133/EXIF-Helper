# EXIF Helper

[English](documents/en.md) · [MIT 许可证](LICENSE) · [核心库](https://github.com/Zhoucheng133/EXIF-Helper-Core)

<img src="assets/icon.png" width="84" alt="EXIF Helper 图标">

在 Android、iOS、Windows 和 macOS 上编辑照片的 EXIF、移除拍摄信息，或把拍摄参数做成水印。照片在本机处理，导出时保留原图。

<a href="https://apps.apple.com/us/app/exif-helper/id6817382650"><img src="demo/appstore.svg" height="46" alt="在 App Store 下载"></a>

<p>
  <img src="demo/studio.png" width="73%" alt="桌面端水印预览和字段选择">
  <img src="demo/phone.png" width="23%" alt="手机端照片编辑界面">
</p>

## 使用方法

桌面端可以将照片拖入窗口，也可以点「打开照片」。移动端可从文件或相册选取。首次打开时可以用[示例照片](documents/sample.md)试用各项功能。

| 工具 | 操作与导出结果 |
| --- | --- |
| 编辑 EXIF | 补充或修改设备、镜头、拍摄参数、时间、经纬度和海拔。留空可删除对应字段，经纬度需同时填写或清空。导出时只更新修改过的标签，保留原有压缩图像数据。 |
| 移除 EXIF | 清除 EXIF 和常见的 XMP、IPTC、注释等信息。遇到依赖 EXIF 方向标签的照片，会先旋转或镜像图像并重新编码，保持显示方向。 |
| 水印 | 任意组合光圈、快门速度、ISO、焦距、设备品牌、设备型号、镜头型号、拍摄时间和 GPS 位置。支持的品牌显示 Logo，其他品牌显示名称。 |

**底部横条**在原图下方增加白色或黑色区域。**照片叠加**保持原图尺寸，通过渐变和文字阴影增强对比度。布局随所选字段调整，长文本会缩小、换行，过长时显示省略号。可以放大预览或按住对比原图。

缺少拍摄信息时，可先在「编辑 EXIF」中补充，再切换到「水印」。水印使用当前编辑值，重新编码图片并将文字和 Logo 画进像素，不复制原 EXIF。要保留可读取的 EXIF，请在「编辑 EXIF」中单独导出。**移除 EXIF 无法擦除已经画在照片上的文字或位置。**

支持 **JPEG 和 PNG**，以原格式另存。桌面端选择保存路径，移动端保存到相册。单边最长 65,535 像素，总像素不超过 1 亿。HEIC、HEIF 或 RAW 请先转换为 JPEG 或 PNG，并在转换时选择保留需要的元数据。HEIC 和 HEIF 可使用 [HEIC Converter](https://github.com/Zhoucheng133/HEIC-Converter)。

## GPS 水印与隐私

在「水印」中勾选「GPS 位置」，然后选择「经纬度」或「地名」。经纬度可以离线显示。只有主动查询地名时，应用才会按照片坐标选择服务，将经纬度四舍五入到小数点后三位后通过 HTTPS 查询。照片、文件名和其他 EXIF 字段不会随请求发送。

### 中国境内使用高德地图

1. 在高德开放平台[创建 Web 服务 API 类型的 Key](https://developer.amap.com/api/webservice/create-project-and-key)。
2. 打开应用内的 **设置 → 高德地图 Web 服务 Key**，粘贴并保存。可在同一位置更换或清除。首次查询高德地名时，尚未配置 Key 的用户也会看到输入提示。
3. 选择「地名」。应用先进行[坐标转换](https://developer.amap.com/api/webservice/guide/api/convert)，再通过[逆地理编码](https://developer.amap.com/api/webservice/guide/api/georegeo)获取城市、区县等信息。

每位用户自行配置 Key。应用通过 `flutter_secure_storage` 在设备上保存，仅在请求高德服务时发送给高德。构建时不再接收高德 Key。未设置 Key、配额不足或查询失败时，仍可选择经纬度。

### 境外使用 Photon

默认使用 [Photon 公共演示服务](https://github.com/komoot/photon#demo-server)，数据来自 [© OpenStreetMap 贡献者](https://www.openstreetmap.org/copyright)，无需高德 Key。公共服务仅适合偶发查询，不保证可用性。频繁查询或面向较多用户发布时，请[自行部署 Photon](https://github.com/komoot/photon#installation)，提供 HTTPS 的 `/reverse` 接口，并在 Flutter 构建时指定主机名。

```sh
flutter build apk --split-per-abi --dart-define=PHOTON_HOST=photon.example.org
```

将示例域名替换为自己的主机名，不含协议和路径。应用在本地根据近似地理边界选择服务，边境、海岸附近可能存在偏差。查询失败后不会自动向另一家服务发送坐标。

## 从源码构建

项目使用 Flutter 3.41.6（Dart 3.10 及以上）和 Go 1.23.4 及以上版本。`core/` 是独立的 Git 子模块。首次检出后，在项目根目录执行以下命令。

```sh
git submodule update --init --recursive
flutter pub get
```

选择目标平台，先编译核心库，再构建 Flutter 应用。根目录的 [build_core.sh](build_core.sh) 会把产物放到现有平台工程的打包路径。

| 平台 | 构建核心库 | 产物 | 构建应用 |
| --- | --- | --- | --- |
| Android | `./build_core.sh android` | `android/app/src/main/jniLibs/<ABI>/image.so` | `flutter build apk --split-per-abi` |
| iOS | `./build_core.sh ios` | `ios/libcore.xcframework` | `flutter build ios --release` |
| Windows | `./build_core.sh windows` | `windows/image.dll` | `flutter build windows` |
| macOS | `./build_core.sh macos` | `macos/image.dylib` | `flutter build macos` |

- 不传参数时构建当前桌面平台。可组合目标，如 `./build_core.sh macos ios android`。配齐工具链后，可在 macOS 上运行 `./build_core.sh all` 构建四个平台的核心库。
- Android 默认使用 API 24，生成 arm64-v8a、armeabi-v7a 和 x86_64 三种库。建议使用 NDK r28 或更新版本，可通过 `NDK_PATH` 指定路径。当前 Android 工程的 Release 配置使用调试签名，正式分发前请配置发布签名。
- Apple 平台需要 Xcode。macOS 动态库包含 arm64 和 x86_64。iOS 的 XCFramework 包含 arm64 真机与模拟器静态库，现有工程的 Debug 配置链接模拟器，Release 和 Profile 链接真机。
- Windows 核心库面向 x64，可在 Git Bash 中使用 MinGW-w64 或 Zig 构建。Windows 应用需在 Windows 上构建。

修改 Go 代码后，请重新运行对应平台的脚本。更多编译器配置和单独构建方式见 [EXIF Helper Core](https://github.com/Zhoucheng133/EXIF-Helper-Core)。

## 赞助

如果 EXIF Helper 对你有帮助，欢迎[请我喝杯咖啡](https://blog.z-server.top/sponsor/)。
