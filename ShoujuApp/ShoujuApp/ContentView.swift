
import SwiftUI
import WebKit
import UIKit

// 卓尔收据 App：临时开票/改错用，与网页版 https://shouju.zhuoerx.cn 共用服务器数据。
// 登录状态保存在 WKWebView 持久化 Cookie 中，与网页版同一账号。

struct ContentView: View {
    @State private var tab = 0
    var body: some View {
        TabView(selection: $tab) {
            WebPage(url: URL(string: "https://shouju.zhuoerx.cn/fudao")!)
                .tabItem { Label("辅导班", systemImage: "book.closed") }.tag(0)
            WebPage(url: URL(string: "https://shouju.zhuoerx.cn/wutuo")!)
                .tabItem { Label("午托", systemImage: "sun.max") }.tag(1)
        }
    }
}

struct WebPage: UIViewRepresentable {
    let url: URL
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default() // 持久化登录 Cookie
        config.allowsInlineMediaPlayback = true
        let web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = context.coordinator
        web.uiDelegate = context.coordinator
        web.allowsBackForwardNavigationGestures = true
        let refresh = UIRefreshControl()
        refresh.addTarget(context.coordinator, action: #selector(Coordinator.reload(_:)), for: .valueChanged)
        web.scrollView.refreshControl = refresh
        context.coordinator.webView = web
        web.load(URLRequest(url: url))
        return web
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKDownloadDelegate {
        weak var webView: WKWebView?
        var downloadDestination: URL?
        @objc func reload(_ sender: UIRefreshControl) { webView?.reload(); sender.endRefreshing() }

        // ZIP/PDF 等下载：转系统下载并弹出分享保存
        func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse,
                     decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
            if navigationResponse.canShowMIMEType { decisionHandler(.allow) }
            else { decisionHandler(.download) }
        }
        func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse,
                     didBecome download: WKDownload) { download.delegate = self }
        func webView(_ webView: WKWebView, navigationAction: WKNavigationAction,
                     didBecome download: WKDownload) { download.delegate = self }
        func download(_ download: WKDownload, decideDestinationUsing response: URLResponse,
                      suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
            let dest = FileManager.default.temporaryDirectory.appendingPathComponent(suggestedFilename)
            try? FileManager.default.removeItem(at: dest)
            downloadDestination = dest
            completionHandler(dest)
        }
        func downloadDidFinish(_ download: WKDownload) {
            guard let dest = downloadDestination,
                  let root = UIApplication.shared.connectedScenes
                    .compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first?.rootViewController else { return }
            var top = root
            while let presented = top.presentedViewController { top = presented }
            top.present(UIActivityViewController(activityItems: [dest], applicationActivities: nil),
                        animated: true)
        }
        // window.open 在当前页打开
        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = navigationAction.request.url { webView.load(URLRequest(url: url)) }
            return nil
        }
    }
}
