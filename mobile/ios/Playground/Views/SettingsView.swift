import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: ProjectStore
    @Environment(\.dismiss) private var dismiss
    @State private var confirmOlderGames = false

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(version) (\(build))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Show games for older players", isOn: Binding(
                        get: { store.showOlderGames },
                        set: { on in
                            if on { confirmOlderGames = true } else { store.showOlderGames = false }
                        }))
                } footer: {
                    Text("Some games have themes meant for players older than \(ProjectStore.appAgeRating). They stay hidden unless this is on.")
                }

                Section("About") {
                    LabeledContent("Version", value: appVersion)
                    LabeledContent("Games and tools", value: "\(store.visibleProjects.count)")
                    if !store.catalogueDate.isEmpty {
                        LabeledContent("List updated", value: store.catalogueDate)
                    }
                    Link("Privacy policy", destination: ProjectStore.privacyURL)
                    Link("Source code on GitHub", destination: ProjectStore.sourceURL)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .confirmationDialog("Show games for older players?", isPresented: $confirmOlderGames, titleVisibility: .visible) {
                Button("Show them") { store.showOlderGames = true }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("These games may include gambling or mature themes.")
            }
        }
    }
}
