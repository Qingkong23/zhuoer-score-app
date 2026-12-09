# 成绩系统 iOS App 工程 — 打包说明

这是**原生版**（v2.0，2026-12-10）：SwiftUI 原生交互，不再是网页壳、没有 WKWebView。数据连线上 https://chengji.zhuoerx.cn 的 `/api/` 接口，与网页版同一个服务器、同一个数据库。网页版保留不动，老师书签不变。Excel 导入导出、整班网格录入、家长分享仍走网页。

- App 名字「成绩系统」，图标卓尔初阳 logo，Bundle ID `cn.zhuoerx.chengji`（与旧壳版相同，覆盖安装）
- 版本 2.0，最低 iOS 16.0（用了 NavigationStack 等原生导航）
- 登录用网页版同一账号；副管理员只读；学生账号不能在 App 登录
- 接口地址在 `ZhuoerScoreApp/ContentView.swift` 的 `API.base`，代码里只有域名、没有任何密钥

## 打包（GitHub 云构建）

仓库 `Qingkong23/zhuoer-score-app`（公开），工程在 `ZhuoerScoreApp/`，workflow `.github/workflows/build-ios.yml`（macos-15-intel）。注意仓库里还有晨晨的 `ChenchenStudyApp/`，不要动。

本地一键脚本：`~/workspace/goals/student-score-tracking/hidden_files/native-app/build_score_ios.py`——单 commit 提交工程 + workflow，触发构建，下载未签名 IPA 到 `~/workspace/goals/student-score-tracking/files/成绩系统-v2.0-unsigned.ipa`。

也可以手动：仓库 Actions 页选 “Build iOS IPA (unsigned)” → Run workflow → Artifacts 下载。

## 签名安装

拿到未签名 IPA 后用自签方式（SideStore / LiveContainer 等）签名，覆盖安装旧版即可，数据在服务器上、不在手机里。
