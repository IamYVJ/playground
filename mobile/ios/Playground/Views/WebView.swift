import SwiftUI
import WebKit

/// A WKWebView limited to the app-bound domain (Info.plist WKAppBoundDomains), which is what
/// lets the games' own service workers register, so games opened once keep working offline.
struct WebView: UIViewRepresentable {
    static let appHost = ProjectStore.siteHost

    let url: URL
    let reloadToken: Int
    @Binding var isLoading: Bool
    @Binding var loadFailed: Bool
    let openExternally: (URL) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.limitsNavigationsToAppBoundDomains = true
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.websiteDataStore = .default()

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        #if DEBUG
        webView.isInspectable = true
        #endif

        context.coordinator.lastReloadToken = reloadToken
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.parent = self
        guard context.coordinator.lastReloadToken != reloadToken else { return }
        context.coordinator.lastReloadToken = reloadToken
        if webView.url == nil {
            webView.load(URLRequest(url: url))
        } else {
            webView.reload()
        }
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        var parent: WebView
        var lastReloadToken = 0

        init(parent: WebView) { self.parent = parent }

        private func isAppPage(_ url: URL) -> Bool {
            url.scheme?.lowercased() == "https" && url.host?.lowercased() == WebView.appHost
        }

        /// Snapwall needs Google sign-in, which Google doesn't allow in an embedded web view.
        private func needsSafari(_ url: URL) -> Bool {
            url.pathComponents.dropFirst().first?.lowercased() == "snapwall"
        }

        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
            guard let target = navigationAction.request.url else { return .cancel }
            switch target.scheme?.lowercased() {
            case "about", "blob", "data": return .allow
            default: break
            }
            let isMainFrame = navigationAction.targetFrame?.isMainFrame ?? true
            if isAppPage(target) {
                if isMainFrame && needsSafari(target) {
                    parent.openExternally(target)
                    return .cancel
                }
                return .allow
            }
            // Frames from other sites are left to WebKit (app-bound limits still apply); a page
            // that navigates away from the playground goes to Safari or the matching app.
            guard isMainFrame else { return .allow }
            parent.openExternally(target)
            return .cancel
        }

        // target="_blank" links and window.open().
        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = navigationAction.request.url {
                if isAppPage(url) && !needsSafari(url) {
                    webView.load(navigationAction.request)
                } else {
                    parent.openExternally(url)
                }
            }
            return nil
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            parent.isLoading = true
            parent.loadFailed = false
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            parent.isLoading = false
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            handle(error)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!,
                     withError error: Error) {
            handle(error)
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            webView.reload()
        }

        private func handle(_ error: Error) {
            parent.isLoading = false
            let nsError = error as NSError
            // Our own cancels (links sent to Safari) are not failures.
            if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled { return }
            if nsError.domain == WKErrorDomain && nsError.code == 102 { return } // frame load interrupted by policy
            parent.loadFailed = true
        }
    }
}
