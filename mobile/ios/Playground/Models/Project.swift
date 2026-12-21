import Foundation

/// The file at https://iamyvj.github.io/playground/projects.json, written by the playground
/// repo's scripts/refresh-dates.mjs from the PROJECTS table in its index.html.
struct ProjectsFile: Codable {
    let version: Int
    let updated: String
    let count: Int
    let projects: [Project]
}

struct Project: Codable, Identifiable, Hashable {
    enum Bucket: String, Codable {
        case tools, games, both

        // A bucket this build doesn't know yet decodes as a tool instead of failing the file.
        init(from decoder: Decoder) throws {
            let raw = try decoder.singleValueContainer().decode(String.self)
            self = Bucket(rawValue: raw) ?? .tools
        }
    }

    let name: String
    let repo: String
    let bucket: Bucket
    let description: String
    let tags: [String]
    let status: String?
    /// Last-pushed date, YYYY-MM-DD, so plain string order is date order.
    let date: String
    let live: URL?
    let code: URL
    let noLive: Bool
    let pendingLive: Bool
    let minAge: Int?

    var id: String { repo.lowercased() }

    var isGame: Bool { bucket == .games || bucket == .both }
    var isTool: Bool { bucket == .tools || bucket == .both }

    /// Google doesn't allow its sign-in inside an embedded web view, so Snapwall opens in a
    /// Safari sheet instead of the game screen.
    var opensInSafari: Bool { id == "snapwall" }

    /// "Word Hunt" -> "WH", "SecureKit" -> "SE".
    var initials: String {
        let words = name.split(whereSeparator: { $0 == " " || $0 == "-" })
        let letters = words.count > 1 ? words.prefix(2).compactMap(\.first) : Array(name.prefix(2))
        return String(letters).uppercased()
    }

    func matches(_ query: String) -> Bool {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return true }
        return name.localizedCaseInsensitiveContains(q)
            || description.localizedCaseInsensitiveContains(q)
            || tags.contains { $0.localizedCaseInsensitiveContains(q) }
    }
}
