import SwiftUI

/// The native launcher: search, sections, tag filters, favourites and recently played. This is
/// the part that makes the app more than a website in a frame (App Review rule 4.2).
struct CatalogView: View {
    @EnvironmentObject private var store: ProjectStore

    enum Section: String, CaseIterable, Identifiable {
        case all = "All", games = "Games", tools = "Tools", favourites = "Favourites"
        var id: String { rawValue }
    }

    @State private var search = ""
    @State private var section: Section = .all
    @State private var selectedTags: Set<String> = []
    @State private var path: [Project] = []
    @State private var safariURL: IdentifiableURL?
    @State private var showSettings = false

    private var filtered: [Project] {
        store.visibleProjects.filter { project in
            switch section {
            case .all: break
            case .games: guard project.isGame else { return false }
            case .tools: guard project.isTool else { return false }
            case .favourites: guard store.isFavourite(project) else { return false }
            }
            return selectedTags.isSubset(of: Set(project.tags)) && project.matches(search)
        }
    }

    private var showRecents: Bool {
        section == .all && search.isEmpty && selectedTags.isEmpty && !store.recentProjects.isEmpty
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Picker("Section", selection: $section) {
                        ForEach(Section.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    tagBar

                    if showRecents { recentsRow }

                    if filtered.isEmpty {
                        emptyState.padding(.top, 40)
                    } else {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 12)], spacing: 12) {
                            ForEach(filtered) { project in
                                Button { open(project) } label: {
                                    ProjectCard(project: project, isFavourite: store.isFavourite(project))
                                }
                                .buttonStyle(.plain)
                                .contextMenu { contextMenu(for: project) }
                            }
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Playground")
            .searchable(text: $search, prompt: "Search games and tools")
            .refreshable { await store.refresh() }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel("Settings")
                }
            }
            .navigationDestination(for: Project.self) { GameView(project: $0) }
            .sheet(item: $safariURL) { SafariView(url: $0.url).ignoresSafeArea() }
            .sheet(isPresented: $showSettings) { SettingsView() }
        }
        .task { await store.refresh() }
        .onOpenURL(perform: openLink)
    }

    // MARK: Pieces

    @ViewBuilder private var tagBar: some View {
        let tags = store.allTags
        if !tags.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(tags, id: \.self) { tag in
                        let on = selectedTags.contains(tag)
                        Button {
                            if on { selectedTags.remove(tag) } else { selectedTags.insert(tag) }
                        } label: {
                            Text(tag)
                                .font(.subheadline.weight(on ? .semibold : .regular))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .foregroundStyle(on ? Color.white : Color.primary)
                                .background(on ? Color.accentColor : Color(uiColor: .secondarySystemBackground), in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
            }
        }
    }

    private var recentsRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Recently played").font(.headline)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(store.recentProjects) { project in
                        Button { open(project) } label: {
                            HStack(spacing: 8) {
                                ProjectBadge(project: project, size: 28)
                                Text(project.name).font(.subheadline.weight(.medium)).lineLimit(1)
                            }
                            .padding(.vertical, 6)
                            .padding(.horizontal, 10)
                            .background(Color(uiColor: .secondarySystemBackground), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    @ViewBuilder private var emptyState: some View {
        if section == .favourites && store.favourites.isEmpty {
            ContentUnavailableView(
                "No favourites yet",
                systemImage: "star",
                description: Text("Press and hold a game, or tap the star inside it, to keep it here."))
        } else if !search.isEmpty {
            ContentUnavailableView.search(text: search)
        } else {
            ContentUnavailableView(
                "Nothing matches",
                systemImage: "line.3.horizontal.decrease.circle",
                description: Text("Try clearing the tag filters."))
        }
    }

    @ViewBuilder private func contextMenu(for project: Project) -> some View {
        Button {
            store.toggleFavourite(project)
        } label: {
            store.isFavourite(project)
                ? Label("Remove from favourites", systemImage: "star.slash")
                : Label("Add to favourites", systemImage: "star")
        }
        if let live = project.live {
            ShareLink(item: live) { Label("Share link", systemImage: "square.and.arrow.up") }
        }
    }

    // MARK: Actions

    private func open(_ project: Project) {
        guard let live = project.live else { return }
        store.markPlayed(project)
        if project.opensInSafari {
            safariURL = IdentifiableURL(url: live)
        } else {
            path.append(project)
        }
    }

    /// Universal links (https://iamyvj.github.io/{repo}/...) open that project directly.
    private func openLink(_ url: URL) {
        if let project = store.project(for: url) {
            path.removeAll()
            open(project)
        }
    }
}

struct IdentifiableURL: Identifiable {
    let url: URL
    var id: String { url.absoluteString }
}
