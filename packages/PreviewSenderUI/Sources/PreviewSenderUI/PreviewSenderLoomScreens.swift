import AppAnalytics
import ChatCore
import ChatHistoryModel
import Foundation
import InputDataUI
import InputView
import InputTextView
import PreviewSenderRules
import TelegramMedia
import SwiftSignalKit
import LoomCore; import PlatformServices
import LoomUI
import TelegramContext
import TelegramCore
import TelegramMediaResources
import TelegramTheme
import TelegramUtils

public struct PreviewSenderPaintRequest {
    public let context: any AccountContextProtocol
    public let url: URL
    public let existingData: OpaqueEditedImageData?
    public let image: LoomPixelImage
    public let analyticsContext: AnalyticsContext
    public let onCancelled: () -> Void
    public let beginExport: () -> Bool
    public let setDisposable: (Disposable?) -> Void
    public let startRendering: (@escaping () -> Void) -> Void
    public let updatePreview: (LoomPixelImage?) -> Void
    public let finishRendering: (Bool) -> Void
    public let applyResult: (URL, OpaqueEditedImageData?) -> Bool
    public let retryEditing: () -> Bool
}

public struct PreviewSenderImageEditorHooks {
    public static var shared = Self()
    public var originalUrl: (OpaqueEditedImageData) -> URL? = { _ in nil }
    public var paint: (PreviewSenderPaintRequest) -> LoomScreenModal? = { _ in nil }
    public var editVideo: (any AccountContextProtocol, URL, Any?, AnalyticsContext, @escaping () -> Void, @escaping (URL, Any?) -> Void) -> LoomScreenModal? = { _, _, _, _, _, _ in nil }
}

public struct PreviewSenderEmojies {
    public let controller: LoomScreenHost
    public let update: (EnginePeer.Id, @escaping (String, CGRect?) -> Void, @escaping (StickerPackItem, StarGift.UniqueGift?, StickerPackCollectionInfo?, Int32?, NSRect?) -> Void, ChatInteraction) -> Void

    public init(controller: LoomScreenHost, update: @escaping (EnginePeer.Id, @escaping (String, CGRect?) -> Void, @escaping (StickerPackItem, StarGift.UniqueGift?, StickerPackCollectionInfo?, Int32?, NSRect?) -> Void, ChatInteraction) -> Void) {
        self.controller = controller
        self.update = update
    }
}

public protocol PreviewSenderAgentGlowHost: AnyObject {
    func finish()
}

public protocol PreviewSenderMediaContentViewHost: AnyObject {
    var view: LoomView { get }
    func update(with media: EngineMedia, size: NSSize, parameters: ChatMediaLayoutParameters?)
}

public struct PreviewSenderChatHooks {
    public static var shared = Self()
    public var makeMediaContentView: (EngineMedia, any AccountContextProtocol) -> (any PreviewSenderMediaContentViewHost)? = { _, _ in nil }
    public var mediaContentIdentifier: (EngineMedia) -> String = { _ in "" }
    public var makeMessageEffectsPanel: (any AccountContextProtocol, EnginePeer.Id, [AvailableMessageEffects.MessageEffect], ChatInterfaceMessageEffect?, TelegramPresentationTheme, String, @escaping () -> Void, @escaping (Int64, NSRect?) -> Void) -> PlatformWindow? = { _, _, _, _, _, _, _, _ in nil }
    public var makeAgentGlow: (LoomView, CGRect, CGFloat) -> (any PreviewSenderAgentGlowHost)? = { _, _, _ in nil }
}

public extension AppAction {
    static var previewSenderMakeEmojies: AppAction<TelegramPresentationTheme, PreviewSenderEmojies?> { .init("previewSender.makeEmojies") }
}
