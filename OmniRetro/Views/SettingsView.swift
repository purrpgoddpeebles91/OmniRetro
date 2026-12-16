//
//  SettingsView.swift
//  OmniRetro
//

import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var username = ""
    @State private var apiKey = ""
    @State private var status: String?

    private var hasSaved: Bool {
        RACredentials.load()?.isValid == true
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if hasSaved {
                        HStack {
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundStyle(.green)
                            Text("Connected as \(RACredentials.load()?.username ?? "")")
                                .font(.system(size: 13))
                        }
                    } else {
                        Text("Enter your RetroAchievements credentials to load achievement progress.")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("RetroAchievements")
                }

                Section {
                    TextField("Username", text: $username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("Web API key", text: $apiKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } footer: {
                    Text("Find your key under Control Panel on retroachievements.org. It is stored in the keychain, not in the app's files.")
                        .font(.system(size: 11))
                }

                Section {
                    Button(hasSaved ? "Update credentials" : "Save credentials") {
                        save()
                    }
                    .disabled(username.isEmpty || apiKey.isEmpty)

                    if hasSaved {
                        Button("Disconnect", role: .destructive) {
                            ApiKeyManager.shared.remove(key: RACredentials.usernameKey)
                            ApiKeyManager.shared.remove(key: RACredentials.apiKeyName)
                            username = ""
                            apiKey = ""
                            status = "Disconnected."
                        }
                    }
                }

                if let status {
                    Section {
                        Text(status).font(.system(size: 12)).foregroundStyle(.secondary)
                    }
                }

                Section {
                    LabeledContent("Systems", value: "\(SystemCatalog.all.count)")
                    LabeledContent("Fantasy consoles", value: "\(FantasyCatalog.all.count)")
                    LabeledContent("Version", value: appVersion)
                } header: {
                    Text("About")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                if let stored = RACredentials.load() {
                    username = stored.username
                }
            }
        }
    }

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    private func save() {
        let trimmedUser = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedUser.isEmpty, !trimmedKey.isEmpty else { return }
        ApiKeyManager.shared.set(key: RACredentials.usernameKey, value: trimmedUser)
        ApiKeyManager.shared.set(key: RACredentials.apiKeyName, value: trimmedKey)
        apiKey = ""
        status = "Saved."
    }
}