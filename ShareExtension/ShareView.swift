import SwiftUI

struct ShareView: View {
    @State private var urlString: String
    @State private var title: String
    @State private var description: String = ""
    @State private var isSending = false
    @State private var errorMessage: String?

    private let isAuthenticated: Bool
    let dismiss: @Sendable () -> Void

    init(initialURL: String, initialTitle: String = "", dismiss: @escaping @Sendable () -> Void) {
        _urlString = State(initialValue: initialURL)
        _title = State(initialValue: initialTitle)
        self.isAuthenticated = AuthService.isAuthenticated
        self.dismiss = dismiss
    }

    var body: some View {
        NavigationStack {
            if isAuthenticated {
                shareFormView
            } else {
                notAuthenticatedView
            }
        }
    }

    // MARK: - Not Authenticated

    private var notAuthenticatedView: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.crop.circle.badge.exclamationmark")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)

            Text("Not Signed In")
                .font(.headline)

            Text("Please sign in via the Narrator app to share bookmarks.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
        .navigationTitle("Narrator")
        #if os(iOS) || os(visionOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") {
                    dismiss()
                }
            }
        }
    }

    // MARK: - Share Form

    private var shareFormView: some View {
        Form {
            Section("URL") {
                TextField("URL", text: $urlString)
                #if os(iOS) || os(visionOS)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                #endif
                    .autocorrectionDisabled()
            }

            Section("Title") {
                TextField("Add title...", text: $title)
            }

            Section("Description") {
                TextField("Add description...", text: $description, axis: .vertical)
                    .lineLimit(3...6)
            }

            if let errorMessage {
                Section {
                    Label(errorMessage, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("Narrator")
        #if os(iOS) || os(visionOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") {
                    dismiss()
                }
                .disabled(isSending)
            }
            ToolbarItem(placement: .confirmationAction) {
                if isSending {
                    ProgressView()
                } else {
                    Button("Send") {
                        sendBookmark()
                    }
                    .disabled(urlString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func sendBookmark() {
        isSending = true
        errorMessage = nil
        Task {
            do {
                try await BookmarkService.send(
                    url: urlString,
                    title: title.isEmpty ? nil : title,
                    description: description.isEmpty ? nil : description
                )
                dismiss()
            } catch let error as BookmarkServiceError where error == .unauthorized {
                errorMessage = "Session expired. Please sign in again via the Narrator app."
                isSending = false
            } catch {
                errorMessage = error.localizedDescription
                isSending = false
            }
        }
    }
}
