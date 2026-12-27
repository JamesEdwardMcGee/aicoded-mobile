import SwiftUI
import UIKit
import UniformTypeIdentifiers

// Share Sheet extension. Text and links shared from Safari, Notes or any other
// app are written to the app group and handed to the app as aicoded://share.
// The web app then opens a new chat with the shared text in the composer.

@objc(ShareViewController)
final class ShareViewController: UIViewController {
    private var initialText = ""
    private var didEmbed = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        extractSharedContent { [weak self] text, urlString in
            DispatchQueue.main.async {
                guard let self, !self.didEmbed else { return }
                self.initialText = ShareViewController.composePrompt(text: text, url: urlString)
                self.embedView()
            }
        }
        // Show something straight away if an item provider is slow.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self, !self.didEmbed else { return }
            self.embedView()
        }
    }

    private static func composePrompt(text: String, url: String?) -> String {
        let cleanText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanURL = (url ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanText.isEmpty && !cleanURL.isEmpty && !cleanText.contains(cleanURL) {
            return "\(cleanText)\n\n\(cleanURL)"
        }
        if !cleanText.isEmpty { return cleanText }
        if !cleanURL.isEmpty { return "Look at this link: \(cleanURL)" }
        return ""
    }

    private func extractSharedContent(completion: @escaping (String, String?) -> Void) {
        let items = (extensionContext?.inputItems as? [NSExtensionItem]) ?? []
        let providers = items.flatMap { $0.attachments ?? [] }
        guard !providers.isEmpty else {
            completion("", nil)
            return
        }
        let lock = NSLock()
        var text = ""
        var urlString: String?
        var pending = providers.count

        func finishOne() {
            lock.lock()
            pending -= 1
            let done = pending <= 0
            lock.unlock()
            if done { completion(text, urlString) }
        }

        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                provider.loadItem(forTypeIdentifier: UTType.url.identifier, options: nil) { item, _ in
                    var found: String?
                    if let url = item as? URL { found = url.absoluteString }
                    else if let value = item as? String, let url = URL(string: value) { found = url.absoluteString }
                    lock.lock()
                    if let found, urlString == nil { urlString = found }
                    lock.unlock()
                    finishOne()
                }
            } else if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
                provider.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) { item, _ in
                    var found: String?
                    if let value = item as? String { found = value }
                    else if let data = item as? Data { found = String(data: data, encoding: .utf8) }
                    lock.lock()
                    if let found, text.isEmpty { text = found }
                    lock.unlock()
                    finishOne()
                }
            } else {
                finishOne()
            }
        }
    }

    private func embedView() {
        guard !didEmbed else { return }
        didEmbed = true
        let root = ShareView(
            prompt: initialText,
            onAsk: { [weak self] value in self?.submit(value) },
            onCancel: { [weak self] in self?.cancel() }
        )
        let host = UIHostingController(rootView: root)
        addChild(host)
        host.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        host.didMove(toParent: self)
    }

    private func submit(_ raw: String) {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        AiCodedSharedStore.savePendingShare(
            AiCodedPendingShare(text: text, url: nil, createdAt: Date().timeIntervalSince1970 * 1000)
        )
        openContainingApp(URL(string: "aicoded://share")!)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            self?.extensionContext?.completeRequest(returningItems: nil)
        }
    }

    private func cancel() {
        extensionContext?.cancelRequest(withError: NSError(domain: "uk.co.aicoded.share", code: NSUserCancelledError, userInfo: nil))
    }

    /// Share extensions cannot call UIApplication.shared.open directly. Ask the
    /// responder chain's UIApplication, then fall back to the extension context.
    private func openContainingApp(_ url: URL) {
        let selector = NSSelectorFromString("openURL:")
        var responder: UIResponder? = self
        while let current = responder {
            if current.responds(to: selector) {
                _ = current.perform(selector, with: url)
                return
            }
            responder = current.next
        }
        extensionContext?.open(url, completionHandler: { _ in })
    }
}

private struct ShareView: View {
    @State var prompt: String
    let onAsk: (String) -> Void
    let onCancel: () -> Void

    private var canAsk: Bool {
        !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                ZStack {
                    Circle().fill(Color(red: 0.094, green: 0.094, blue: 0.106))
                    HStack(spacing: 4) {
                        Capsule().fill(.white).frame(width: 4, height: 10)
                        Capsule().fill(.white).frame(width: 4, height: 10)
                    }
                }
                .frame(width: 34, height: 34)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Share with AiCoded")
                        .font(.system(size: 17, weight: .semibold))
                    Text("Edit the text, then send it to a new chat.")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                Button("Cancel") { onCancel() }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 4)
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)
            .padding(.bottom, 12)

            TextEditor(text: $prompt)
                .font(.system(size: 15))
                .scrollContentBackground(.hidden)
                .padding(10)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color(.separator).opacity(0.5), lineWidth: 0.5)
                )
                .padding(.horizontal, 18)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            Button {
                onAsk(prompt)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                    Text("Ask AiCoded")
                }
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    canAsk ? Color(red: 0.078, green: 0.388, blue: 1.0) : Color(.systemGray3),
                    in: Capsule()
                )
            }
            .disabled(!canAsk)
            .padding(.horizontal, 18)
            .padding(.top, 12)
            .padding(.bottom, 14)
        }
        .background(Color(.systemBackground))
    }
}
