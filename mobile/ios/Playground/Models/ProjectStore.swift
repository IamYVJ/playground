import Foundation

/// Loads the project list (cached copy, else the copy bundled at build time), refreshes it from
/// the live site, and keeps favourites, recently played and the age setting.
@MainActor
final class ProjectStore: ObservableObject {
    static let feedURL = URL(string: "https://iamyvj.github.io/playground/projects.json")!
    static let siteHost = "iamyvj.github.io"
    static let privacyURL = URL(string: "https://iamyvj.github.io/playground/privacy.html")!
    static let sourceURL = URL(string: "https://github.com/IamYVJ/playground")!

    /// The app's own age rating, on Apple's 4+, 9+, 13+, 16+, 18+ scale. Projects whose
    /// minAge is above it stay hidden unless the person turns on "Show games for older players"
    /// in Settings (App Review rule 4.7.5).
    static let appAgeRating = 13

    @Published private(set) var projects: [Project] = []
    @Published private(set) var catalogueDate = ""
    @Published private(set) var isRefreshing = false
    @Published private(set) var lastRefreshFailed = false

    @Published private(set) var favourites: Set<String> {
        didSet { defaults.set(Array(favourites), forKey: Keys.favourites) }
    }
    @Published private(set) var recents: [String] {
        didSet { defaults.set(recents, forKey: Keys.recents) }
    }
    @Published var showOlderGames: Bool {
        didSet { defaults.set(showOlderGames, forKey: Keys.showOlderGames) }
    }

    private enum Keys {
        static let favourites = "favourites"
        static let recents = "recents"
        static let showOlderGames = "showOlderGames"
    }

    private let defaults = UserDefaults.standard
    private let decoder = JSONDecoder()

    private var cacheURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("projects.json")
    }

    init() {
        favourites = Set(defaults.stringArray(forKey: Keys.favourites) ?? [])
        recents = defaults.stringArray(forKey: Keys.recents) ?? []
        showOlderGames = defaults.bool(forKey: Keys.showOlderGames)
        loadLocal()
    }

    // MARK: Loading

    /// The newer of the cached download and the copy bundled with this build, so an app update
    /// never shows an older list than the one it shipped with.
    private func loadLocal() {
        let cached = (try? Data(contentsOf: cacheURL)).flatMap(decode)
        let bundled = Bundle.main.url(forResource: "projects", withExtension: "json")
            .flatMap { try? Data(contentsOf: $0) }
            .flatMap(decode)
        let best = [cached, bundled].compactMap { $0 }.max { $0.updated < $1.updated }
        if let best { apply(best) }
    }

    func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        var request = URLRequest(url: Self.feedURL)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 15
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200, let file = decode(data) else {
                lastRefreshFailed = true
                return
            }
            apply(file)
            lastRefreshFailed = false
            try? FileManager.default.createDirectory(
                at: cacheURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? data.write(to: cacheURL, options: .atomic)
        } catch {
            // Offline or slow: keep showing the list we already have.
            lastRefreshFailed = true
        }
    }

    private func decode(_ data: Data) -> ProjectsFile? {
        try? decoder.decode(ProjectsFile.self, from: data)
    }

    private func apply(_ file: ProjectsFile) {
        // The app opens live pages only, so projects without one (CLI scripts) are left out.
        projects = file.projects
            .filter { $0.live != nil && !$0.noLive }
            .sorted { $0.date == $1.date ? $0.name < $1.name : $0.date > $1.date }
        catalogueDate = file.updated
    }

    // MARK: What to show

    func isAllowed(_ project: Project) -> Bool {
        guard let minAge = project.minAge, minAge > Self.appAgeRating else { return true }
        return showOlderGames
    }

    var visibleProjects: [Project] { projects.filter(isAllowed) }

    var hiddenCount: Int { projects.count - visibleProjects.count }

    /// Tags across visible projects, most used first.
    var allTags: [String] {
        var counts: [String: Int] = [:]
        for project in visibleProjects { for tag in project.tags { counts[tag, default: 0] += 1 } }
        return counts.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }.map(\.key)
    }

    var recentProjects: [Project] {
        recents.compactMap { id in visibleProjects.first { $0.id == id } }
    }

    /// The project a universal link such as https://iamyvj.github.io/wordhunt/ points to.
    func project(for url: URL) -> Project? {
        guard url.host?.lowercased() == Self.siteHost,
              let first = url.pathComponents.dropFirst().first?.lowercased() else { return nil }
        return visibleProjects.first { $0.id == first }
    }

    // MARK: Favourites and recents

    func isFavourite(_ project: Project) -> Bool { favourites.contains(project.id) }

    func toggleFavourite(_ project: Project) {
        if favourites.contains(project.id) { favourites.remove(project.id) } else { favourites.insert(project.id) }
    }

    func markPlayed(_ project: Project) {
        recents.removeAll { $0 == project.id }
        recents.insert(project.id, at: 0)
        if recents.count > 12 { recents.removeLast(recents.count - 12) }
    }
}
