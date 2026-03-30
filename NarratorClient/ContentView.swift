import SwiftUI

struct ContentView: View {
    @State private var isAuthenticated = AuthService.isAuthenticated
    @State private var serverURLString = SettingsStore.shared.serverURL?.absoluteString
        ?? ServerConfig.defaultURL.absoluteString
    @State private var email = ""
    @State private var password = ""
    @State private var isSigningIn = false
    @State private var signInError: String?

    @State private var bookmarks: [Bookmark] = []
    @State private var isLoadingBookmarks = false
    @State private var bookmarkError: String?

    var body: some View {
        if isAuthenticated {
            bookmarkListView
        } else {
            signInView
        }
    }

    // MARK: - Sign In

    private var signInView: some View {
        NavigationStack {
            Form {
                Section("Server") {
                    TextField("Server URL", text: $serverURLString)
                    #if os(iOS) || os(visionOS)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                    #endif
                        .autocorrectionDisabled()
                }

                Section("Credentials") {
                    TextField("Email", text: $email)
                    #if os(iOS) || os(visionOS)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                    #endif
                        .autocorrectionDisabled()

                    SecureField("Password", text: $password)
                }

                Section {
                    Button {
                        performSignIn()
                    } label: {
                        if isSigningIn {
                            HStack {
                                Spacer()
                                ProgressView()
                                Spacer()
                            }
                        } else {
                            HStack {
                                Spacer()
                                Text("Sign In")
                                Spacer()
                            }
                        }
                    }
                    .disabled(isSigningIn || email.isEmpty || password.isEmpty)
                }

                if let signInError {
                    Section {
                        Label(signInError, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Narrator")
        }
    }

    private func performSignIn() {
        guard let serverURL = URL(string: serverURLString) else {
            signInError = "Invalid server URL"
            return
        }

        isSigningIn = true
        signInError = nil

        Task {
            do {
                _ = try await AuthService.signIn(
                    serverURL: serverURL, email: email, password: password)
                isAuthenticated = true
                password = ""
                await loadBookmarks()
            } catch {
                signInError = error.localizedDescription
                isSigningIn = false
            }
        }
    }

    // MARK: - Bookmark List

    private var bookmarkListView: some View {
        NavigationStack {
            Group {
                if isLoadingBookmarks && bookmarks.isEmpty {
                    ProgressView("Loading bookmarks...")
                } else if bookmarks.isEmpty {
                    ContentUnavailableView(
                        "No Bookmarks",
                        systemImage: "bookmark",
                        description: Text("Use the Share Sheet in any app to share URLs with Narrator.")
                    )
                } else {
                    List(bookmarks) { bookmark in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(bookmark.title ?? bookmark.url)
                                .font(.headline)
                                .lineLimit(2)

                            if bookmark.title != nil {
                                Text(bookmark.url)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }

                            if let description = bookmark.description, !description.isEmpty {
                                Text(description)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(3)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    .refreshable {
                        await loadBookmarks()
                    }
                }
            }
            .navigationTitle("Narrator")
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Menu {
                        if let name = SettingsStore.shared.userDisplayName {
                            Text("Signed in as \(name)")
                        }
                        Button("Sign Out", role: .destructive) {
                            performSignOut()
                        }
                    } label: {
                        Image(systemName: "person.circle")
                    }
                }
            }
            .task {
                if bookmarks.isEmpty {
                    await loadBookmarks()
                }
            }

            if let bookmarkError {
                Section {
                    Label(bookmarkError, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.red)
                }
            }
        }
    }

    private func loadBookmarks() async {
        isLoadingBookmarks = true
        bookmarkError = nil

        do {
            bookmarks = try await BookmarkService.fetchBookmarks()
        } catch let error as BookmarkServiceError where error == .unauthorized {
            isAuthenticated = false
            signInError = "Session expired. Please sign in again."
        } catch {
            bookmarkError = error.localizedDescription
        }

        isLoadingBookmarks = false
    }

    private func performSignOut() {
        AuthService.signOut()
        isAuthenticated = false
        bookmarks = []
    }
}

#Preview {
    ContentView()
}
