import AVFoundation
import SwiftUI
import UIKit

/// 在调用方指定的区域内静音循环播放本地视频，等比铺满并裁剪。
public struct LoopingVideoPlayer: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let url: URL
    @State private var isVisible = false

    public init(url: URL) {
        self.url = url
    }

    public var body: some View {
        LoopingVideoSurface(
            url: url,
            shouldPlay: isVisible && scenePhase == .active && !reduceMotion,
            showsFirstFrame: reduceMotion
        )
        .id(url)
        .onAppear { isVisible = true }
        .onDisappear { isVisible = false }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct LoopingVideoSurface: UIViewRepresentable {
    let url: URL
    let shouldPlay: Bool
    let showsFirstFrame: Bool

    func makeUIView(context: Context) -> LoopingVideoView {
        LoopingVideoView(url: url)
    }

    func updateUIView(_ view: LoopingVideoView, context: Context) {
        view.setPlayback(shouldPlay: shouldPlay, showsFirstFrame: showsFirstFrame)
    }

    static func dismantleUIView(_ view: LoopingVideoView, coordinator: ()) {
        view.setPlayback(shouldPlay: false, showsFirstFrame: false)
    }
}

private final class LoopingVideoView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }

    private let player: AVQueuePlayer
    // 队列和循环器随承载视图保留，Header 重绘时复用。
    private let looper: AVPlayerLooper
    private var shouldPlay = false
    private var showsFirstFrame = false

    init(url: URL) {
        let player = AVQueuePlayer()
        player.isMuted = true
        player.preventsDisplaySleepDuringVideoPlayback = false
        self.player = player
        self.looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))

        super.init(frame: .zero)
        clipsToBounds = true

        let playerLayer = layer as! AVPlayerLayer
        playerLayer.player = player
        playerLayer.videoGravity = .resizeAspectFill
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        updatePlayback()
    }

    func setPlayback(shouldPlay: Bool, showsFirstFrame: Bool) {
        guard self.shouldPlay != shouldPlay || self.showsFirstFrame != showsFirstFrame else { return }
        let shouldSeekToStart = showsFirstFrame && !self.showsFirstFrame
        self.shouldPlay = shouldPlay
        self.showsFirstFrame = showsFirstFrame
        updatePlayback()

        if shouldSeekToStart {
            player.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero)
        }
    }

    private func updatePlayback() {
        if shouldPlay && window != nil {
            player.play()
        } else {
            player.pause()
        }
    }
}
