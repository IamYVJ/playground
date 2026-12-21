import SwiftUI

struct ProjectCard: View {
    let project: Project
    let isFavourite: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 6) {
                ProjectBadge(project: project, size: 40)
                Spacer(minLength: 0)
                if isFavourite {
                    Image(systemName: "star.fill").foregroundStyle(.yellow).accessibilityLabel("Favourite")
                }
                if let status = project.status { Pill(text: status) }
                if let minAge = project.minAge { Pill(text: "\(minAge)+") }
            }
            Text(project.name)
                .font(.headline)
                .lineLimit(1)
            Text(project.description)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(3, reservesSpace: true)
            Text(project.tags.prefix(3).joined(separator: " · "))
                .font(.caption)
                .foregroundStyle(.tertiary)
                .lineLimit(1)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens \(project.name)")
    }
}

/// The gradient square with the project's initials, in the site's indigo (tools) or pink (games).
struct ProjectBadge: View {
    let project: Project
    let size: CGFloat

    var body: some View {
        let colors: [Color] = project.isGame
            ? [Color(red: 0.859, green: 0.153, blue: 0.467), Color(red: 0.388, green: 0.400, blue: 0.945)]
            : [Color(red: 0.388, green: 0.400, blue: 0.945), Color(red: 0.859, green: 0.153, blue: 0.467)]
        Text(project.initials)
            .font(.system(size: size * 0.36, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(
                LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing),
                in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
            .accessibilityHidden(true)
    }
}

private struct Pill: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(Color.accentColor.opacity(0.15), in: Capsule())
            .foregroundStyle(Color.accentColor)
    }
}
