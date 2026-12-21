import SwiftUI
import UIKit

/// One project, full screen in a WKWebView. Links that leave iamyvj.github.io open in a Safari
/// sheet (or the right app for mailto: and tel:). There is no JavaScript bridge to native
/// features, per App Review rule 4.7.2.
struct GameView: View {
    let project: Project
    @EnvironmentObject private var store: ProjectStore

    @State private var reloadToken = 0
    @State private var isLoading = true
    @State private var loadFailed = false
    @State private var safariURL: IdentifiableURL?

    private var startURL: URL { project.live ?? project.code }

    /// Rule 4.7 asks for a way to report a mini game. Each project's GitHub issues page is it.
    private var reportURL: URL {
        URL(string: "https://github.com/IamYVJ/\(project.repo)/issues/new") ?? project.code
    }

    var body: some View {
        ZStack {
            WebView(url: startURL, reloadToken: reloadToken, isLoading: $isLoading,
                    loadFailed: $loadFailed, openExternally: openExternally)
                .ignoresSafeArea(edges: .bottom)

            if loadFailed {
                ContentUnavailableView {
                    Label("Couldn't open \(project.name)", systemImage: "wifi.exclamationmark")
                } description: {
                    Text("Check your connection. Games you've opened before may still work offline.")
                } actions: {
                    Button("Try again") {
                        loadFailed = false
                        reloadToken += 1
                    }
                    .buttonStyle(.borderedProminent)
                }
                .background(Color(uiColor: .systemBackground))
            } else if isLoading {
                ProgressView().controlSize(.large)
            }
        }
        .navigationTitle(project.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { store.toggleFavourite(project) } label: {
                    Image(systemName: store.isFavourite(project) ? "star.fill" : "star")
                }
                .accessibilityLabel(store.isFavourite(project) ? "Remove from favourites" : "Add to favourites")

                Menu {
                    Button { reloadToken += 1 } label: { Label("Reload", systemImage: "arrow.clockwise") }
                    ShareLink(item: startURL) { Label("Share link", systemImage: "square.and.arrow.up") }
                    Button { safariURL = IdentifiableURL(url: project.code) } label: {
                        Label("View source code", systemImage: "chevron.left.forwardslash.chevron.right")
                    }
                    Button { safariURL = IdentifiableURL(url: reportURL) } label: {
                        Label("Report a problem", systemImage: "exclamationmark.bubble")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("More")
            }
        }
        .sheet(item: $safariURL) { SafariView(url: $0.url).ignoresSafeArea() }
    }

    private func openExternally(_ url: URL) {
        switch url.scheme?.lowercased() {
        case "http", "https": safariURL = IdentifiableURL(url: url)
        default: UIApplication.shared.open(url)
        }
    }
}
