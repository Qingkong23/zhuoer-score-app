# 晨晨学习专用 iOS App 工程

原生 SwiftUI App（非网页壳）：底部标签栏首页 / 错题 / 拍照 / 复习 / 我的，数据连 https://cuoti.zhuoerx.cn，与网页版共用服务器和数据。支持原生登录、错题增删改查、拍照 AI 识别、举一反三、复习打卡、考试模式、复习日程、学科知识角、拍卷子去手写、A4 PDF 分享、Groq API Key 更换。

- App 名称：晨晨学习专用
- Bundle ID：`cn.zhuoerx.cuoti`
- 版本：2.0
- 最低系统：iOS 15
- 构建：GitHub Actions macOS 云端构建未签名 IPA，再用 SideStore/LiveContainer 自签侧载。
