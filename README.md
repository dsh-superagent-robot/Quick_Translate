# 便捷翻译（Quick Translate）

一款原生 iOS 多模态翻译应用，支持文本、拍照、语音与对话翻译，并提供 AI 语境解析、AI 对话与写作辅助。工程按固定 Plan L（事件驱动与可重建状态）组织。

## 环境

- Xcode 16.0+ / iOS 16.6+
- Swift 6.0
- XcodeGen（`project.yml` 为工程配置源）

## 构建

```bash
xcodegen generate
xcodebuild -project Quick_Translate.xcodeproj -scheme Quick_Translate \
  -configuration Debug -sdk iphonesimulator \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro,OS=18.2' \
  -derivedDataPath ./DerivedData build
```

## 测试

```bash
xcodebuild test -project Quick_Translate.xcodeproj -scheme Quick_Translate \
  -configuration Debug -sdk iphonesimulator \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro,OS=18.2' \
  -derivedDataPath ./DerivedData
```

## 结构

```text
Sources/
├── ApplicationRoot/   # App 入口、Assembly、AppContext
├── BusinessModels/    # 记录、快照、校验规则、语言与配置
├── Commands/          # 领域事件
├── DomainEvents/      # 事件投影
├── Projections/       # QTFeature 业务入口
├── Persistence/       # 带版本的原子文件存储
├── Networking/        # 翻译、AI、图片翻译、加密与 SSE
├── Services/          # 设置、订阅、语音、TTS、离线、PDF、Intents
├── DesignSystem/      # 语义色主题与通用组件
├── Presentation/      # 页面与导航
└── Resources/         # Info.plist、Assets
```

## 说明

- 历史与收藏共用同一张本地记录表，`isFavorite` 为收藏标记；事件日志在加载时会重建并校验记录。
- 应用不包含账号登录；会员购买走 StoreKit。
- 第三方接口、签名、解密与错误处理按 `API文档/` 原文实现；移除项与协议冲突见 `功能调整清单.md`。
- 构建产物放入 `DerivedData/`、`build/`，均已被 Git 忽略；提交的证据位于 `Verification/`。
