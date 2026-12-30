import ChatHistoryModel
import ChatModeTypes
import Foundation
import InputTextView
import InputView
import PlatformServices
import PreviewSenderRules
import SwiftSignalKit
import TelegramContext
import TelegramCore
import TelegramEngineBackend
import TelegramMediaImages

struct UnsentAttachments: Codable {
    private struct Copy: Codable { let id: String, size: Int64 }

    static let storing = DispatchQueue(label: "org.telegram.UnsentAttachments")

    private var id = UUID()
    private(set) var attachments: PreviewSenderAttachments
    private let text: Data?
    private var copies: [String: Copy] = [:]

    init(_ attachments: PreviewSenderAttachments, caption: ChatTextInputState?) {
        self.attachments = attachments
        text = caption.flatMap { try? EngineAdaptedPostboxEncoder().encode($0) }
    }

    var caption: Updated_ChatTextInputState? {
        text.flatMap { try? EngineAdaptedPostboxDecoder().decode(ChatTextInputState.self, from: $0) }?.textInputState()
    }

    private static func place(_ chat: ChatLocation) -> EngineMediaResource.Id {
        .init("unsent-attachments_\(chat.peerId.toInt64())_\(chat.threadId ?? 0)")
    }

    private static func all(in chat: ChatLocation, _ resources: TelegramEngine.Resources) -> [Self] {
        resources.completedResourceStoragePath(id: place(chat)).flatMap {
            EngineMediaResource.ResourceData(path: $0, availableSize: 0, isComplete: true).read()
        }.flatMap { try? PropertyListDecoder().decode([Self].self, from: $0) } ?? []
    }

    private static func write(_ all: [Self], in chat: ChatLocation, _ resources: TelegramEngine.Resources) -> Bool {
        guard let data = try? PropertyListEncoder().encode(all) else { return false }
        resources.storeResourceData(id: place(chat), data: data, synchronous: true)
        return Self.all(in: chat, resources).count == all.count
    }

    mutating func store(in chat: ChatLocation, _ resources: TelegramEngine.Resources) {
        let own = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true).path + "/"
        for path in attachments.urls.map(\.path) + attachments.previews.values where path.hasPrefix(own) {
            copies[path] = loomReadStoredFileSize(path).map { Copy(id: "unsent-attachment_\(UUID().uuidString)", size: $0) }
        }
        guard Self.write(Self.all(in: chat, resources) + [self], in: chat, resources) else { return }
        for (path, copy) in copies { _ = resources.copyResourceData(id: .init(copy.id), fromTempPath: path, synchronous: true) }
    }

    static func last(in chat: ChatLocation, _ resources: TelegramEngine.Resources) -> Self? { all(in: chat, resources).last }

    mutating func unpack(_ resources: TelegramEngine.Resources) {
        for url in attachments.urls {
            let cover = attachments.previews[url.path]
            let file = unpacked(url.path, resources).map { URL(fileURLWithPath: $0) } ?? url
            if file != url { _ = attachments.edit(url, into: file, keepsPreview: true) }
            if let cover { _ = attachments.setPreview(unpacked(cover, resources) ?? cover, for: file.path) }
        }
    }

    mutating func remove(_ urls: [URL]) { for url in urls { _ = attachments.remove(url) } }

    func discardUnpacked() {
        TemporaryCopies.queue.async { [attachments] in (attachments.urls.map(\.path) + attachments.previews.values).forEach(PlatformFiles.removeTemporary) }
    }

    private func unpacked(_ path: String, _ resources: TelegramEngine.Resources) -> String? {
        guard let copy = copies[path], let stored = resources.completedResourceStoragePath(id: .init(copy.id)) else { return nil }
        let name = (path as NSString).pathExtension
        let file = NSTemporaryDirectory() + "tg_image_\(UInt64.random(in: 1 ... .max)).\(name.isEmpty ? "file" : name)"
        guard EngineMediaResource.ResourceData(path: stored, availableSize: 0, isComplete: true).export(to: file) else { return nil }
        guard loomReadStoredFileSize(file) == copy.size else {
            try? FileManager.default.removeItem(atPath: file)
            return nil
        }
        return file
    }

    func forget(in chat: ChatLocation, _ resources: TelegramEngine.Resources) {
        let others = Self.all(in: chat, resources).filter { $0.id != id }
        if !others.isEmpty { _ = Self.write(others, in: chat, resources) }
        _ = resources.removeCachedResources(ids: copies.values.map { .init($0.id) } + (others.isEmpty ? [Self.place(chat)] : []), force: true).start()
    }
}
