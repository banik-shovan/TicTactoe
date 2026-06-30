import SwiftUI
import WebKit

struct WebView: UIViewRepresentable {
    let url: String
    
    func makeUIView(context: Context) -> WKWebView {
        // Initialize the WKWebView
        return WKWebView()
    }
    
    func updateUIView(_ webView: WKWebView, context: Context) {
        // Load the URL when the view updates
        if let weburl = URL(string: url) {
            let request = URLRequest(url: weburl)
            webView.load(request)
        }
    }
}
