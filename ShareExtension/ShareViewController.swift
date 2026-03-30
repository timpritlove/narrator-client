import SwiftUI
import UniformTypeIdentifiers

#if canImport(UIKit)
import UIKit

@MainActor
@objc(ShareViewController)
class ShareViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        nonisolated(unsafe) let context = extensionContext
        Task {
            let (urlString, title) = await extractSharedContent()
            let shareView = ShareView(initialURL: urlString ?? "", initialTitle: title ?? "") {
                context?.completeRequest(returningItems: nil)
            }
            let hostingController = UIHostingController(rootView: shareView)
            addChild(hostingController)
            hostingController.view.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(hostingController.view)
            NSLayoutConstraint.activate([
                hostingController.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                hostingController.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
                hostingController.view.topAnchor.constraint(equalTo: view.topAnchor),
                hostingController.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            ])
            hostingController.didMove(toParent: self)
        }
    }

    private func extractSharedContent() async -> (url: String?, title: String?) {
        guard let items = extensionContext?.inputItems as? [NSExtensionItem] else {
            return (nil, nil)
        }

        var extractedURL: String?
        var extractedTitle: String?

        for item in items {
            if extractedTitle == nil, let contentText = item.attributedContentText?.string,
               !contentText.isEmpty
            {
                extractedTitle = contentText
            }

            guard let attachments = item.attachments else { continue }
            for provider in attachments
            where provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                if let url = try? await provider.loadItem(
                    forTypeIdentifier: UTType.url.identifier) as? URL
                {
                    extractedURL = url.absoluteString
                } else if let data = try? await provider.loadItem(
                    forTypeIdentifier: UTType.url.identifier) as? Data,
                    let url = URL(dataRepresentation: data, relativeTo: nil)
                {
                    extractedURL = url.absoluteString
                }
            }
        }

        return (extractedURL, extractedTitle)
    }
}

#else
import AppKit

@MainActor
@objc(ShareViewController)
class ShareViewController: NSViewController {
    override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 400, height: 300))
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        nonisolated(unsafe) let context = extensionContext
        Task {
            let (urlString, title) = await extractSharedContent()
            let shareView = ShareView(initialURL: urlString ?? "", initialTitle: title ?? "") {
                context?.completeRequest(returningItems: nil)
            }
            let hostingView = NSHostingView(rootView: shareView)
            hostingView.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(hostingView)
            NSLayoutConstraint.activate([
                hostingView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                hostingView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
                hostingView.topAnchor.constraint(equalTo: view.topAnchor),
                hostingView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            ])
        }
    }

    private func extractSharedContent() async -> (url: String?, title: String?) {
        guard let items = extensionContext?.inputItems as? [NSExtensionItem] else {
            return (nil, nil)
        }

        var extractedURL: String?
        var extractedTitle: String?

        for item in items {
            if extractedTitle == nil, let contentText = item.attributedContentText?.string,
               !contentText.isEmpty
            {
                extractedTitle = contentText
            }

            guard let attachments = item.attachments else { continue }
            for provider in attachments
            where provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                if let url = try? await provider.loadItem(
                    forTypeIdentifier: UTType.url.identifier) as? URL
                {
                    extractedURL = url.absoluteString
                } else if let data = try? await provider.loadItem(
                    forTypeIdentifier: UTType.url.identifier) as? Data,
                    let url = URL(dataRepresentation: data, relativeTo: nil)
                {
                    extractedURL = url.absoluteString
                }
            }
        }

        return (extractedURL, extractedTitle)
    }
}

#endif
