import Foundation
import FoundationUtils
import PlatformServices; import Colors
import TelegramCore
import TelegramMediaImages
import TelegramMediaResources
import TelegramTheme
import XCTest
@testable import PreviewSenderUI

final class PreviewSenderBehaviorTests: XCTestCase {
    private func makeImage(path: String? = nil) -> TelegramMediaImage {
        TelegramMediaImage(
            imageId: EngineMedia.Id(namespace: Namespaces.Media.LocalImage, id: 1),
            representations: path.map { [TelegramMediaImageRepresentation(dimensions: PixelDimensions(width: 1, height: 1), resource: LocalFileReferenceMediaResource(localFilePath: $0, randomId: 1), progressiveSizes: [], immediateThumbnailData: nil)] } ?? [],
            immediateThumbnailData: nil, reference: nil, partialReference: nil, flags: [])
    }

    private func makeFile(_ resource: TelegramMediaResource, video flags: TelegramMediaVideoFlags? = nil) -> TelegramMediaFile {
        TelegramMediaFile(
            fileId: EngineMedia.Id(namespace: Namespaces.Media.LocalFile, id: 1), partialReference: nil, resource: resource,
            previewRepresentations: [], videoThumbnails: [], immediateThumbnailData: nil,
            mimeType: flags == nil ? "application/octet-stream" : "video/mp4", size: nil,
            attributes: flags.map { [.Video(duration: 5, size: PixelDimensions(width: 640, height: 480), flags: $0, preloadSize: nil, coverTime: nil, videoCodec: nil)] } ?? [],
            alternativeRepresentations: [])
    }

    func testCanCollagesFromUrlCoversEmptyWebpMusicVoiceGifAndPhotos() {
        setMimeTypesFileURL(URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("../../../../Resources/data/mime-types.txt").standardizedFileURL)
        defer { setMimeTypesFileURL(nil) }
        let attrs: (String, String, Bool, Bool) -> [TelegramMediaFileAttribute] = { mime, path, _, _ in
            if path.hasSuffix("voice.ogg") {
                return [.Audio(isVoice: true, duration: 3, title: nil, performer: nil, waveform: nil)]
            }
            if mime.hasPrefix("audio/") {
                return [.Audio(isVoice: false, duration: 120, title: "Song", performer: "Artist", waveform: nil)]
            }
            if path.hasSuffix("anim.mp4") {
                return [.Animated]
            }
            return []
        }
        let cases: [([String], Bool)] = [
            ([], false), (["a.jpg"], true), (["a.jpg", "b.png"], true), (["a.jpg", "c.webp"], true), (["a.mp3", "b.mp3"], true),
            (["a.mp3", "a.jpg"], false), (["a.jpg", "voice.ogg"], false), (["a.jpg", "anim.mp4"], false),
        ]
        for (names, expected) in cases {
            XCTAssertEqual(canCollagesFromUrl(names.map { URL(fileURLWithPath: "/tmp/" + $0) }, fileAttributes: attrs), expected, "\(names)")
        }
    }

    func testAPictureOnAShareIsReadFromThatShare() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString), share = "//localhost/" + file.path.replacingOccurrences(of: ":", with: "$")
        try Data("picture".utf8).write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        try XCTSkipUnless(FileManager.default.fileExists(atPath: share), "this computer has no administrative share")
        let shown = originalPicture(URL(fileURLWithPath: share), size: CGSize(width: 640, height: 480))
        let resource = try XCTUnwrap(shown.representations.first?.resource as? LocalFileReferenceMediaResource)
        XCTAssertEqual(FileManager.default.contents(atPath: resource.localFilePath), Data("picture".utf8), resource.localFilePath)
    }

    func testOnlyLocalNonRoundVideosOfferEditing() {
        let photo = makeImage()
        let localVideo = makeFile(LocalFileVideoMediaResource(randomId: 7, path: "/tmp/v.mp4"), video: [])
        let instantVideo = makeFile(LocalFileVideoMediaResource(randomId: 8, path: "/tmp/round.mp4"), video: [.instantRoundVideo])
        let remoteVideo = makeFile(LocalFileMediaResource(fileId: 1), video: [])
        XCTAssertTrue(EngineMedia.image(photo).previewImage === photo)
        XCTAssertTrue(EngineMedia.file(localVideo).previewFile === localVideo)
        XCTAssertFalse(canEditPreviewVideo(.image(photo)))
        XCTAssertTrue(canEditPreviewVideo(.file(localVideo)))
        XCTAssertFalse(canEditPreviewVideo(.file(instantVideo)))
        XCTAssertFalse(canEditPreviewVideo(.file(remoteVideo)))
    }

    func testAClosedWindowLeavesOnlyWhatWasSentAndTheFilesOfThePerson() throws {
        for isSent in [false, true] {
            let folder = "tg_image_\(UInt32.random(in: .min ... .max)).d", names = [UUID(), UUID(), UUID()].map { "tg_image_\($0.uuidString).jpeg" }
            let paths = (["", "/tg_image_4000000001.png", ".png"].map { folder + $0 } + ["tg_temp_archive_4000000001_1", "tg_image_4000000001.png", "tg_preview_1_4000000001.mp4"] + names).map { NSTemporaryDirectory() + $0 }
            let folders = [paths[0], paths[3]], archives = folders.map { EngineMedia.file(makeFile(LocalFileArchiveMediaResource(randomId: 1, path: $0))) }
            for path in folders { try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: true) }
            PendingVideoRenders.shared.add(path: paths[7], info: PendingVideoRenderInfo(duration: 1, dimensions: .zero, hasAudio: false, source: paths[5], frame: { nil }), rendering: .never())
            defer { for path in paths { try? FileManager.default.removeItem(atPath: path) } }
            let photos = paths[6...].map { EngineMedia.image(makeImage(path: $0)) }, copies = TemporaryCopies()
            for path in paths[1...2] + paths[4...] + [paths[3] + "/photo.png"] { try Data([1]).write(to: URL(fileURLWithPath: path)) }
            try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: paths[3])
            copies.add(Set(paths[...2] + paths[4...5]))
            for media in archives + photos[...1] { copies.add(media) }
            copies.close(keeping: isSent ? [photos[1]] : [])
            for photo in photos[1...] { copies.add(photo) }
            prepareQueue.sync {}
            TemporaryCopies.queue.sync {}
            XCTAssertEqual(paths.map(FileManager.default.fileExists), [true, true, true, false, false, isSent, false, isSent, false])
        }
    }
}
