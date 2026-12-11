# Quick_Translate API 接入说明

本文件由 Factory 根据固定需求与公共 API 文档匹配生成。接口原文位于 `API文档/`，版本指纹与映射保存在 `API文档/快照清单.json`。这是开发和验收依据，不能自行修改以掩盖未接入项。

## 指定方案优先与依赖授权

- 已有适用接入文档时先按指定方案实现；只有没有匹配方案时，才判断系统或本地能力能否完整满足需求。不能用通用本地替代或移除规则绕过本节。
- 原文明示的 SDK、Pod/SPM 包、模型文件和下载源均已获授权，不是未经指定的新供应商；端侧方案即使没有业务 HTTP 接口也属于有效匹配。
- 没有依赖管理配置时补齐配置，实际执行安装/解析和构建并保存证据，不以“尚无 Pods/SPM”“可能下载失败”或复杂度跳过。临时网络、下载超时或限流按恢复处理；移除前须有实际尝试、脱敏错误和必要条件无法满足的核查依据，不能凭推测删除。
- 不擅自更换引擎或提高功能最低系统版本、缩小范围；按文档支持语言等边界适配，不因与参考应用语言全集不一一对应而放弃整项能力。
- 匹配 `翻译/谷歌离线翻译.md` 时按 Google ML Kit 文档配置依赖并实现语言包下载三态、删除、下载后断网翻译、重试和错误处理；遵守手动源语言和支持语言集合，不擅自换成仅 iOS 18+ 的系统 Translation 方案。
- 验证报告分开列出依赖安装/解析、构建及功能验证结果，不能相互代替。

## 项目地址及公共参数

- 自有后端地址来源：`项目信息.json` 的 `app.ip`，本次固定值："47.236.167.211"。
- 按各接口原文确定 HTTP(S)、端口与路径，不统一假定 HTTPS，不机械拼接或重复端口，不照搬文档示例 IP。
- 服务端配置接口下发的第三方地址、Key 和模型 ID 按原文动态获取，不能一律替换为 app.ip，也不能硬编码文档示例凭据。
- Bundle ID、版本等读取本项目实际工程配置；设备标识、时间戳、签名、解密、上传及 SSE 按各接口契约实现，不臆造统一参数或密钥。

## 功能与接口映射

- 需求：§5 文本翻译：主链路、自动检测、语言对、模型选择、长文分片与引擎调度
  - 接口原文：[翻译/AI多模型文本翻译.md](API文档/%E7%BF%BB%E8%AF%91/AI%E5%A4%9A%E6%A8%A1%E5%9E%8B%E6%96%87%E6%9C%AC%E7%BF%BB%E8%AF%91.md)
  - 匹配依据及依赖：文档给出 POST `${API接口域名}:8089/ai/trans`，Query 传 guid/ts/bid/version/from/to/word/locale/systemVer/device_lang/lang/sign/model，body 为原文 UTF-8；from 支持 auto，model 可选 gpt4omini/gpt4o/gpt4/deepseek1/doubao，响应读取 code 与 data.result，可覆盖 §5.1–5.3、§5.9 的文本翻译与模型选择。公共依赖：CryptoKit MD5、URLSession 或项目现有网络层、项目自有 host 与文档固定签名密钥；签名按 guid+ts+URL 编码后的 to+换行替换后的 word+固定密钥拼接，再取 32 位小写 MD5。长文 ≥1501 字符分片、单任务串行、15 类错误、Google/Microsoft 双后端及两套语言码表不在该文档内，需客户端适配层补齐。
- 需求：§6.1–6.5、§6.8 AI 能力族：共享流式契约、音译、语境信息、译文变体/重新生成、建议词
  - 接口原文：[其他/AI问答.md](API文档/%E5%85%B6%E4%BB%96/AI%E9%97%AE%E7%AD%94.md)、[翻译/AI多模型文本翻译.md](API文档/%E7%BF%BB%E8%AF%91/AI%E5%A4%9A%E6%A8%A1%E5%9E%8B%E6%96%87%E6%9C%AC%E7%BF%BB%E8%AF%91.md)
  - 匹配依据及依赖：AI问答文档提供第三方服务配置解密、guid/ts/sign、Chat Completions SSE 与消息组装，可作为 §6.1/§6.2 的流式传输与配置参考；但文档明确 UI 不提供模型选择、不传联网参数，且没有 `/v1/language/*`、`prompt/instruction/input` 字段、音译/五类语境信息/变体/建议词专用接口。音译、语境信息、变体/重译、建议词按需求提示词分别发请求，客户端解析 choices/delta/content 并按 §6.4.2 的 CSV、固定 5 行、逗号无空格等硬约束校验；建议词第二步翻译复用 §5 的文本翻译文档。公共依赖：AES-256-CBC 配置解密、Bearer Token、SSE 解析、项目自有第三方 Base URL/Token/模型、提示词与配置层。
- 需求：§6.6 写作工具：语法纠错、润色/重写、语气/长度、写回与撤销重做
  - 接口原文：[翻译/AI语法纠错.md](API文档/%E7%BF%BB%E8%AF%91/AI%E8%AF%AD%E6%B3%95%E7%BA%A0%E9%94%99.md)、[其他/AI问答.md](API文档/%E5%85%B6%E4%BB%96/AI%E9%97%AE%E7%AD%94.md)
  - 匹配依据及依赖：AI语法纠错文档给出 `/ai/question` 与 `/ai/answer` 的 form-data/raw JSON 调用、AES-CBC 响应解密、轮询状态、模型清单，以及语法纠错、AI 润色、多场景润色三套提示词模板，可覆盖 proofread/rewrite 的文本处理核心；AI问答文档提供共享 AI 契约所需的 Chat Completions SSE 传输与配置解密。公共依赖：CryptoSwift AES-CBC、multipart、轮询定时器、项目自有 host 与模型；撤销/重做、tone/length 枚举到提示词的映射、写回输入框为客户端实现。
- 需求：§7 AI 对话（Air AI）：流式问答、消息动作、失败重试、额度入口
  - 接口原文：[其他/AI问答.md](API文档/%E5%85%B6%E4%BB%96/AI%E9%97%AE%E7%AD%94.md)
  - 匹配依据及依赖：文档提供第三方服务配置解密、guid/ts/sign、Chat Completions SSE 流式问答、纯文字/图文消息、复制/重试/朗读/分享等聊天动作，可覆盖 §7.1–7.3、§7.6 的对话主链路。公共依赖：配置接口解密、SSE `choices/delta/role/content` 解析、项目自有第三方 Base URL/Token/模型。需求 §7 无图片输入，故不引入 OSS/图文问答；追问、每日额度、5 种气泡、点赞点踩不进入上下文需另行实现。
- 需求：§8 相机拍照翻译：图片校验、OCR/翻译、语言门禁、纯文本结果页
  - 接口原文：[翻译/百度图片翻译.md](API文档/%E7%BF%BB%E8%AF%91/%E7%99%BE%E5%BA%A6%E5%9B%BE%E7%89%87%E7%BF%BB%E8%AF%91.md)
  - 匹配依据及依赖：文档提供图片格式/大小/尺寸/比例校验、`/baidu/security/token` 动态取 APPID/密钥（AES-256-CBC 解密）、`md5(appid+imageMD5+salt+cuid+mac+secretKey)` 签名、multipart 上传 `image`、`from=auto`/`to` 语言码、同步返回 `sumSrc`/`sumDst`，可作为相机图片翻译的云端参考链路；其汇总原文/译文可作为 §8.8 不叠加 OCR 框的纯文本结果来源，音译需另行生成。公共依赖：CommonCrypto MD5/AES、multipart、项目自有 Key 服务 host 与凭据、独立语言码 Mapper。文档是百度供应商，未覆盖需求指定的本地 MLKit OCR、Google base64 JSON（60 秒、JPEG 0.2）与 Microsoft raw JPEG（10 秒、JPEG 0.7、`Ocp-Apim-Subscription-Key`）双云端路径、10 类 OCRError 与音译，需在适配层补齐或记录冲突。
- 需求：§9 AR 实时翻译：稳定帧捕获、文字块四点、空间贴合、重识别
  - 接口原文：[翻译/实时拍照翻译（AR相机翻译）.md](API文档/%E7%BF%BB%E8%AF%91/%E5%AE%9E%E6%97%B6%E6%8B%8D%E7%85%A7%E7%BF%BB%E8%AF%91%EF%BC%88AR%E7%9B%B8%E6%9C%BA%E7%BF%BB%E8%AF%91%EF%BC%89.md)、[翻译/百度图片翻译.md](API文档/%E7%BF%BB%E8%AF%91/%E7%99%BE%E5%BA%A6%E5%9B%BE%E7%89%87%E7%BF%BB%E8%AF%91.md)
  - 匹配依据及依赖：AR 文档给出 ARKit 世界跟踪、连续稳定 0.8 秒冻结同一 ARFrame、捕获时 displayTransform/View-Projection/逆矩阵、服务端四点坐标归一化、射线与平面求交、RealityKit 四边形 Mesh/世界 Anchor、20cm/双击/切换语言重识别与 latest-wins 代次校验，并明确 AR 请求需逐块 `dst+points`（代理 `paste=2`）。百度 V1 文档只作为直连路径的凭证获取、MD5 签名、multipart 上传、语言码映射与图片约束依赖；其响应仅 `sumSrc/sumDst/pasteImg`，不含逐块四点，不能单独支撑 AR。公共依赖：ARKit/RealityKit/CoreImage/simd、相机权限、CommonCrypto、项目自有代理或 Key 服务 host 与凭据。
- 需求：§10.1–10.4 语音翻译与对话翻译（识别侧）
  - 接口原文：[翻译/离线语音识别.md](API文档/%E7%BF%BB%E8%AF%91/%E7%A6%BB%E7%BA%BF%E8%AF%AD%E9%9F%B3%E8%AF%86%E5%88%AB.md)
  - 匹配依据及依赖：文档指定 Apple Speech 优先、sherpa-onnx 1.13.7 离线兜底，含麦克风/语音识别权限、AVAudioEngine 1024 tap、16kHz 单声道 Float32 转换、partial/final 累计字幕、端点分段、SPM 依赖、两个模型归档的下载/断点续传/SHA-256/流式解压，以及对话/面对面模式的统一识别路由，可覆盖 §10.1/§10.2 与 §10.4 的识别侧。公共依赖：SPM `sherpa-onnx` 1.13.7、模型下载源与 SHA-256、AppleArchive/System、麦克风与 Speech 权限。Google/OpenAI 云端识别、315 语言覆盖、低通自动停止参数、`AirSpeechToText` 门面与对话 WebSocket 不在文档内。
- 需求：§12 离线语言包与网络降级：ML Kit 下载/离线翻译/删除/重试
  - 接口原文：[翻译/谷歌离线翻译.md](API文档/%E7%BF%BB%E8%AF%91/%E8%B0%B7%E6%AD%8C%E7%A6%BB%E7%BA%BF%E7%BF%BB%E8%AF%91.md)
  - 匹配依据及依赖：文档指定 `GoogleMLKit/Translate` 8.0.0（CocoaPods）、`TranslateLanguage.allLanguages()`、`Translator(source:target:)`、`downloadModelIfNeeded`、`ModelManager` 下载与 downloaded/downloading/notDownloaded/unsupported 四态，覆盖 §12.1/§12.2/§12.5 的离线语言包下载、状态与删除/重试；符合固定要求优先 Google ML Kit、不换 iOS 18+ 系统 Translation。公共依赖：CocoaPods、ML Kit 模型下载、语言码 Mapper。文档不支持 auto 源语言、语言集合受 allLanguages 限制、英语视为内置，和 §12.3 的端上优先/自动检测存在行为差异。

## 未匹配项

- 可系统/本地完整实现：§3 启动链、侧边栏+内容区、首页入口、场景/状态共享；§4 主题引擎、37 语义色、8 套兜底色板、字号/圆角/间距/玻璃拟态/Lottie/SF Symbols；§5.6–5.8、§5.10 结果菜单/展开页/粘贴/PDF；§8.2–8.6、§8.9 相机采集、裁剪、权限与前后台遮罩；§11 历史/收藏/阅读模式/搜索/多选/侧滑/长按；§15 设置主页与子页、图标切换、评分、分享；§18 深链与 4 个 App Intent。目录无对应接口文档，均为本地/系统能力；远程主题色、PowerSync 与远程配置需自建配置源。
- 可系统/本地完整实现，但 AI TTS 缺少接入信息：§5.4/§10.3 译文朗读。Apple `AVSpeechSynthesizer` 可本地实现；AI TTS 需 OpenAI `/v3/proxy/open-ai/v1/audio/speech` 的 model/voice/responseFormat/speed/input 与凭据，目录无 TTS 接口文档。`翻译/离线语音识别.md` 只做识别，不能替代合成。
- 必须依赖服务且缺少接入信息：§8.7 端上 MLKit OCR 与 Google/Microsoft 云端 OCR 的原文。`翻译/百度图片翻译.md` 只覆盖百度图片翻译，`翻译/谷歌离线翻译.md` 只覆盖 MLKit Translate 文本翻译；均不能替代 MLKit Text Recognition 或 Google base64 JSON/Microsoft raw JPEG 的请求、密钥、超时、JPEG 质量与 10 类 OCRError。端上 OCR 可按需求指定 SDK 补齐，云端需自备凭据。
- 必须依赖服务且缺少接入信息：§9.3/§9.6 物体模式与物体点选翻译。`翻译/实时拍照翻译（AR相机翻译）.md` 只覆盖文本图像翻译与平面贴图，目录无物体检测/分类模型或接口；需自备视觉模型/服务，不能用文本 AR 冒充物体模式。
- 必须依赖服务且缺少接入信息：§10.4 双向对话的 WebSocket 实时链路（端点、协议、snake_case 消息、音频帧/事件、超时与重连）、handsfree 配额、反馈计数和 `ConversationManager` 契约；目录无对应实时对话接口。`翻译/会议同传.md` 是会议同传，`翻译/屏幕音频同声传译.md` 是系统音频+PiP+录屏扩展，`录音/会议录制.md`/`录音/实时字幕功能接入文档.md` 是录音/字幕，均不是双向对话协议；不能替代或扩大范围。
- 必须依赖服务且缺少接入信息：§7.5 追问（FollowUp）与 §7.7 每日聊天额度。`其他/AI问答.md` 未定义追问服务/本地随机池、`RandomizedQuestionsUsed`、额度耗尽与 `Sign me up` 门槛；追问池可本地实现，额度需自有服务或配置，不能编造阈值。
- 必须依赖服务且缺少接入信息：§6.4/§6.5/§6.8 的远程配置取值（`contextual_info_categories`、免费/付费模型、11 个 maxwords、`ai_suggestions_*`、`ai_*_reasoning_effort`/top_p/temperature）与 §5.14/§10.3.3/§14.4 的配置键下发。目录无配置平台接口；需自建配置源，键名可沿用，取值不得照搬原应用，缺失时按 §19 建议默认值。
- 必须依赖服务且缺少接入信息：§13 新闻 `top-headlines` 网关、apiKey、`sources`/`country`/`query`/`pageSize`/`page` 与 20 条分页；目录无新闻接口文档。原网关、示例 apiKey 和频道数据是原应用身份/内容，需自备或确认沿用；列表/频道/搜索/文章详情可本地实现，但不能编造服务。
- 可系统/本地完整实现：§14 订阅、欢迎/功能/额度/侧边栏/Winback 付费墙、16 个 SKU、试用、恢复购买、兑换码。目录无订阅接口文档；`其他/挽留体系.md` 未取得可核实的 Winback 接口原文，不据文件名认定，未选。StoreKit 2 + 自有付费墙可本地实现；商品 ID、价格、试用长度、免费额度需项目方决定，不得复用原品牌 SKU；按固定规则不实现账号登录，订阅页全屏且可关闭。
- 必须依赖服务且缺少接入信息：§16 Apple Watch 翻译的语音识别与翻译服务、Complication、App Group/订阅边界。目录无 Watch 专用接口或 Complication 文档；WatchKit/SwiftUI 界面与 Complication 可本地实现，翻译/识别复用 §5/§10 服务，但不能据 iPhone 文档假定 Watch 离线、跨端同步或订阅校验可用。
- 必须依赖服务且缺少接入信息：§17 FaceTime/SharePlay 会话建立、`conversationID`/`conversationGroupID`、音频传输与清理。系统 GroupSession/SharePlay 框架部分可本地接入，但实时音频复用 §10.4.7 WebSocket，目录无该协议原文；群组会话权限、App Group、断网降级和 4 类消息需按系统与自有服务补齐。
- 按白名单排除的 App Extension：§20.1 桌面小组件、第三方键盘、分享扩展、iMessage 贴纸、锁屏小组件跳转、Siri 扩展侧；需求不需要且无对应主 App 接入文档，不创建空壳 target。`翻译/键盘翻译-自翻自插.md` 覆盖键盘扩展/Rime，`翻译/屏幕音频同声传译.md`/`录音/会议录制.md` 覆盖 ReplayKit 录屏扩展，`翻译/iOS默认翻译应用.md` 覆盖 iOS 18.4+ ExtensionKit 默认翻译扩展，均不按白名单启用；若未来启用，键盘固定后缀 `.translateKeyboard`、录屏固定后缀 `.ScreenTranslationBroadcast`，由主 Bundle ID 派生，当前不抬高主 App 版本。
- 可系统/本地完整实现：§15.18 键盘设置引导 4 步、§15.19 键盘付费墙入口、§18.1 `keyboard/settings/fullaccess` 与 `keyboardPayWall` 深链。主 App 内引导页、视频/图片资源、跳系统设置与付费墙入口可本地实现；键盘扩展本身按 §20 排除，不在本次范围。
- 范围控制：`翻译/网页翻译功能.md`、`翻译/文档翻译.md`、`翻译/会议同传.md`、`翻译/屏幕音频同声传译.md`、`录音/会议录制.md`、`录音/录音实时转文字.md`、`录音/实时字幕功能接入文档.md`、`媒体/阿里OSS-CocoaPods接入指南.md` 等对应网页/文档/会议/录音/字幕/图片上传等额外能力，不是本需求已列功能；本需求 AI 对话不要求图片输入，故不引入 OSS。`其他/AI问答非SSE版.md` 是非流式版本，不满足 §6.1/§7.2.3 的 SSE 要求，未选。定位、汇率、健康、壁纸、铃声、视频生成/修复、图像拼图、客服、AI 积分、天气、iPhoneDuo 适配等文档与翻译需求无对应功能，不映射。
- 设备家族冲突（非接口缺失）：需求 §1.3/§3.3/§15.2 声明 iPad 与 `UIDeviceFamily=[1,2]`，固定产品要求所有 iOS 构建 `TARGETED_DEVICE_FAMILY=1`、仅 iPhone；按固定规则不实现 iPad 分栏/多设备声明，构建产物 `UIDeviceFamily` 必须为 `[1]`。
- 需自建配置与服务：§7.7 每日免费聊天次数、§14.9 各功能免费额度/评分频率、§19 全部 unknown 决策值；目录无对应接口，按 §19 建议默认值或项目方决定，不能用原应用值冒充。

未匹配文档不直接等于删除功能。仅在没有匹配接入方案时，系统能力或本地实现能够完整满足需求的直接完成，不要求使用者选择方案，也不自行引入新外部供应商。已有指定方案先按上节实际接入。只有核查后确实缺少必要外部条件、无法从现有配置或指定配置接口获取，也无法按授权规则完整实现时，才按 AGENTS.md 的条件移除并记录；文档已授权的依赖不能仅因尚未安装而算作缺失。

将需求章节、缺失条件、文档/配置核查和本地实现可行性证据、清理位置、关联影响及验证结果记录到根目录 `功能调整清单.md`，并在最终报告单列移除项；不修改原始需求或本快照。不得将尚未测试、实现困难或临时超时/限流/断网、开发模型 API 故障作为删除依据。配置接口动态下发凭据的功能必须先按原文核查，不能仅因项目文件中没有 Key 就删除。

## 冲突与待确认项

- §5.11 文本翻译引擎调度与错误分类 ↔ [翻译/AI多模型文本翻译.md](API文档/%E7%BF%BB%E8%AF%91/AI%E5%A4%9A%E6%A8%A1%E5%9E%8B%E6%96%87%E6%9C%AC%E7%BF%BB%E8%AF%91.md)：需求按请求类型 0/1 分派 Google/Microsoft，分别维护语言码表，映射失败抛 `langNotAvailable`，另有 15 类错误与 ≥1501 字符分片；文档是单一 `/ai/trans` AI 多模型端点，使用 guid/bid/version/sign 与 model，未定义 Google/Microsoft 双路由、两套码表、15 类错误和 1501 字符分片。直接接入会改变引擎选择、语言码与错误分支；需在适配层保留原调度或由产品确认改用单一 AI 引擎，不能静默替换。
- §5.2/§5.11 文本翻译请求协议、认证与签名 ↔ [翻译/AI多模型文本翻译.md](API文档/%E7%BF%BB%E8%AF%91/AI%E5%A4%9A%E6%A8%A1%E5%9E%8B%E6%96%87%E6%9C%AC%E7%BF%BB%E8%AF%91.md)：需求按原应用网关与接口原文处理协议、认证和签名；文档使用 `${API接口域名}:8089/ai/trans` 及固定拼接密钥的 32 位小写 MD5 签名，Query 参数与 body 形态也不同于 Google/Microsoft。接入会新增文档专属签名密钥与参数，不能把文档示例 host 或密钥当作原应用网关，也不能照搬示例凭据。
- §6.1–6.5、§6.8 AI 能力族 ↔ [其他/AI问答.md](API文档/%E5%85%B6%E4%BB%96/AI%E9%97%AE%E7%AD%94.md)：需求走 Air 网关 `/v1/language/*`，使用 `Air-Cloud-User-Id`/`Air-Request-Timestamp`，请求体含 model/messages/top_p/prompt/max_tokens/instruction/input，并按能力使用 `contextual_info_*`/`ai_*` 配置；文档是第三方 Chat Completions SSE，需先解密服务配置再用第三方 Base URL/Token/模型，明确不提供模型选择，字段与鉴权不同。语境信息的五类严格输出、免费/付费模型与 maxwords、建议词条数与 `|` 分隔校验均不在文档内，只能由提示词和自有配置层实现；直接接入会改变端点、认证和模型来源。
- §6.6 写作工具（语法纠错/润色/重写） ↔ [翻译/AI语法纠错.md](API文档/%E7%BF%BB%E8%AF%91/AI%E8%AF%AD%E6%B3%95%E7%BA%A0%E9%94%99.md)：需求要求 `/v1/language/proofread|tone|length` 的 SSE AI 调用，支持 9 个选项、4 个能力、3 个工具动作和 4 个请求工具，输入少于 2 词拒绝，结果写回输入框并可撤销/重做/重试；文档是 `/ai/question` + `/ai/answer` 的同步轮询问答，`is_stream` 固定为 0，只有语法纠错/润色/多场景润色的提示词模板，没有 tone/length 选项、SSE、写回与撤销/重做契约。接入会改变交互与流式体验，并需自行补齐选项到提示词的映射；文档的响应 AES-CBC 解密与 multipart 认证也需另接。
- §7 AI 对话（Air AI） ↔ [其他/AI问答.md](API文档/%E5%85%B6%E4%BB%96/AI%E9%97%AE%E7%AD%94.md)：需求走 Air 网关 `/v1/ai/chat/group`，使用 `Air-AI-Chat-Id`、`Air-Cloud-User-Id`、`Air-Request-Timestamp`，按 choices/delta/role/content 解析 SSE，并有追问、每日额度、5 种气泡、6 个消息动作、点赞点踩不进入上下文；文档先解密第三方服务配置，按 deepseek/doubao 类型取第三方 Base URL/Token/模型，SSE 为 Chat Completions，含图片问答/OSS、深度思考开关和复制/重试/朗读/分享，未定义追问、额度、气泡形态与点赞点踩上下文规则。直接接入会改变认证、端点、模型来源和功能边界；图片问答/深度思考属额外范围，不能据此扩大产品。
- §8 相机拍照翻译与 OCR ↔ [翻译/百度图片翻译.md](API文档/%E7%BF%BB%E8%AF%91/%E7%99%BE%E5%BA%A6%E5%9B%BE%E7%89%87%E7%BF%BB%E8%AF%91.md)：需求云端 OCR 分 Google（base64 JSON、60 秒、JPEG 0.2）与 Microsoft（原始 JPEG、10 秒、JPEG 0.7、`Ocp-Apim-Subscription-Key`），并有本地 MLKit 分支、自动语言门禁和 10 类 OCRError；文档是百度图片翻译 V1.0，动态取 APPID/密钥、MD5 签名、multipart 上传、图片 ≤4MB/≤4096px/比例 ≤3:1、`paste` 固定 1 并返回整图贴合图，同步返回。供应商、凭据、签名、请求体、超时、图片约束和结果语义均不同；百度汇总译文不含音译，贴合图也不是需求的结果页纯文本，且不能替代 Google/Microsoft OCR 的语言码表与错误分类。按文档接入会改变 OCR 供应商与产品行为，需明确授权，不能静默覆盖。
- §9 AR 实时翻译 ↔ [翻译/实时拍照翻译（AR相机翻译）.md](API文档/%E7%BF%BB%E8%AF%91/%E5%AE%9E%E6%97%B6%E6%8B%8D%E7%85%A7%E7%BF%BB%E8%AF%91%EF%BC%88AR%E7%9B%B8%E6%9C%BA%E7%BF%BB%E8%AF%91%EF%BC%89.md)：需求有物体/文本两个分段，ARSCNView 检测框、3D 卡片、点按文本/物体触发翻译、`numOfFramesToAnalyse` 帧节流和 5 类失败提示；文档只做图像文字翻译，要求连续稳定 0.8 秒自动冻结同一 ARFrame、平面检测、把译文纹理贴到世界平面，平移约 20cm/双击/切换语言后重识别，未覆盖物体模式、检测框/卡片、点按触发和 5 类提示。接入会改变 AR 交互与渲染形态；物体模式需另备视觉模型/服务，不能以文本 AR 冒充。文档的 AR 逐块协议依赖业务代理 `paste=2` 的 `dst+points`，而百度 V1 文档 `paste=1` 仅返回 `sumSrc/sumDst/pasteImg`，无逐块四点，不能把 V1 直接当 AR 几何数据源；同时与需求 Google/Microsoft OCR 不一致。
- §10.1–10.4 语音识别与对话翻译 ↔ [翻译/离线语音识别.md](API文档/%E7%BF%BB%E8%AF%91/%E7%A6%BB%E7%BA%BF%E8%AF%AD%E9%9F%B3%E8%AF%86%E5%88%AB.md)：需求指定 Apple 端上、Google 云端、OpenAI 云端三条识别通路，`AirSpeechToText` 门面、315 语言、低通滤波自动停止与 4 类错误，对话翻译另有 WebSocket 实时链路；文档以 Apple Speech 为主，Apple 不可用时切 sherpa-onnx，启动后下载通用多语言与泰语/印尼语模型，只返回累计字幕，不含 Google/OpenAI 云端接口、315 语言覆盖、自动停止参数和对话 WebSocket 协议。接入会新增 sherpa 引擎与模型下载、缩小语言覆盖，并只能覆盖识别侧；云端识别与双向对话仍需自备，不能把离线识别文档当作完整对话翻译方案。
- §12 离线语言包与网络降级 ↔ [翻译/谷歌离线翻译.md](API文档/%E7%BF%BB%E8%AF%91/%E8%B0%B7%E6%AD%8C%E7%A6%BB%E7%BA%BF%E7%BF%BB%E8%AF%91.md)：需求源语言可为自动检测，端上模型就绪时端上优先，语言集合来自 315 个 AirLanguage/59 个端上语言对，并要求下载/下载中/删除三态；文档明确离线只支持手动源语言、不支持 auto，语言必须属于 `TranslateLanguage.allLanguages()`，英语视为内置已下载，源/目标不能相同。自动检测和集合外语言无法按文档离线翻译，必须改为手动源语言或回落云端，改变了 §12.3 的端上优先与自动检测行为；文档也未覆盖 315 项全集，不能承诺全语言离线。

接口协议、参数、认证、签名和解密以对应 API 原文为准。原文中的示例页面、入口和默认行为不自动扩大产品范围；实际产品行为冲突须明确提出。功能移除仅按上述授权条件执行，不能因冲突或示例内容任意缩减功能。

## 实施与验证

- 接入示例不能改变设备支持范围：iOS 主应用和 iOS 扩展固定 `TARGETED_DEVICE_FAMILY = "1"`，所有构建配置仅声明 iPhone 家族，实际产物 `UIDeviceFamily` 为 `[1]`，不照搬 iPad 配置；非 iOS target 按其平台处理。

- App Extension 仅在需求需要且本快照明确覆盖对应扩展能力时启用；无对应文档的扩展按白名单排除并记录 `功能调整清单.md`，不创建空壳 target。普通业务接口不自动授权扩展。
- 录屏 Broadcast Upload Extension 的 Bundle ID 固定为主 Bundle ID 加 `.ScreenTranslationBroadcast`；键盘扩展固定为主 Bundle ID 加 `.translateKeyboard`，大小写不可变化。主 ID 取本项目 app.sku 并与主 target 保持一致。同步 project.yml、实际 Info.plist 与宿主扩展引用；共享 App Group 不直接改成扩展 ID。
- 构建后执行 `python3 Verification/verify-app-extensions.py --app "DerivedData/Build/Products/Debug-iphonesimulator/Quick_Translate.app"`（路径以本次真实构建产物为准），提交 `Verification/app-extension-validation.json`。脚本核对选中 API 原文明示的 NSExtensionPointIdentifier 和实际嵌入扩展的标识，不仅检查配置文本；不因白名单中有某类扩展就强制新增。

- 开始开发和恢复时完整阅读本说明、映射中的原文及其公共依赖；子智能体遵循同一约定。
- 适用功能接入指定服务，不擅自换供应商、模拟数据或演示引擎；临时不可用时提供真实失败状态并恢复，必要条件确实缺失时按授权移除并记录。
- 验证请求 URL、参数、签名、响应解析、流式/异步流程及成功、失败、重试行为。单元测试或 mock 不能冒充真实接口联调通过。
- 在 `Verification/acceptance-evidence.json` 和校验报告中记录对应功能、原文路径、实现位置与实际验证结果；不在日志、截图或提交中暴露运行时获取的凭据。
