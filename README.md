# 便捷翻译（Quick Translate）

一款原生 iOS 多模态翻译应用，支持文本、拍照、语音与对话翻译，并提供 AI 语境解析、AI 对话与写作辅助。工程按固定 Plan L（事件驱动与可重建状态）组织。

## 环境

- Xcode 16.0+（当前验证使用 Xcode 27.1）
- iOS 16.0+，Swift 6.0
- XcodeGen 2.46+
- CocoaPods 1.17+
- Google ML Kit Translate 8.0.0（CocoaPods）
- sherpa-onnx 1.13.7（随仓库 `Vendor/` 提供 iOS 静态 xcframework 与 onnxruntime）

> ML Kit 8.0.0 的 arm64 模拟器切片来自设备平台；Apple Silicon 上模拟器验证请使用 x86_64 模拟器构建。
> 真机构建使用 arm64，不受此限制。

## 生成与依赖

```bash
./Scripts/regenerate.sh
```

脚本依次执行 XcodeGen、`pod install`，并给 App target 补上 CocoaPods 聚合 target 依赖。

## 构建

模拟器（Apple Silicon，x86_64）：

```bash
xcodebuild -workspace Quick_Translate.xcworkspace -scheme Quick_Translate \
  -configuration Debug -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  ARCHS=x86_64 ONLY_ACTIVE_ARCH=NO VALID_ARCHS=x86_64 \
  -derivedDataPath ./DerivedData build
```

真机（无签名校验编译）：

```bash
xcodebuild -workspace Quick_Translate.xcworkspace -scheme Quick_Translate \
  -configuration Debug -sdk iphoneos -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO -derivedDataPath ./DerivedData build
```

## 测试

```bash
xcodebuild test -workspace Quick_Translate.xcworkspace -scheme Quick_Translate \
  -configuration Debug -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  ARCHS=x86_64 ONLY_ACTIVE_ARCH=NO VALID_ARCHS=x86_64 \
  -derivedDataPath ./DerivedData
```

离线语音模型约 700MB，App 首次启动且联网时自动下载到 Application Support，断点续传、SHA-256 校验后流式解压；不提供删除入口。

## 结构

```text
Sources/
├── ApplicationRoot/   # App 入口、Assembly、AppContext、错误文案
├── BusinessModels/    # 记录、快照、校验规则、语言与配置
├── Commands/          # 领域事件
├── DomainEvents/      # 事件投影
├── Projections/       # QTFeature 业务入口
├── Persistence/       # 带版本的原子文件存储
├── Networking/        # 翻译、AI、图片翻译、加密与 SSE
├── Services/          # 设置、订阅、语音、TTS、离线、PDF、Intents
├── DesignSystem/      # 语义色主题与通用组件
├── Presentation/      # 页面与导航
└── Resources/         # Info.plist、Assets、19 套备选图标
Vendor/                # sherpa-onnx 与 onnxruntime xcframework
Scripts/               # XcodeGen/CocoaPods 集成脚本
Tests/                 # 单元测试与 UI 测试
```

## 说明

- 历史与收藏共用同一张本地记录表，`isFavorite` 为收藏标记；事件日志在加载时会重建并校验记录。
- 应用不包含账号登录；会员购买走 StoreKit。
- 第三方接口、签名、解密与错误处理按 `API文档/` 原文实现；移除项与协议冲突见 `功能调整清单.md`。
- 构建产物放入 `DerivedData/`、`build/`，均已被 Git 忽略；提交的证据位于 `Verification/`。
