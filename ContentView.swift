//
//  ContentView.swift
//  HLS_Player
//

import SwiftUI
import AVKit
import AVFAudio

func setupAudioSession() {
    do {
        try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback, options: [])
        try AVAudioSession.sharedInstance().setActive(true)
    } catch {
        print("Audio session error:", error)
    }
}

struct PlayerViewController: UIViewControllerRepresentable {
    let player: AVPlayer
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, AVPlayerViewControllerDelegate {
        var parent: PlayerViewController

        init(_ parent: PlayerViewController) {
            self.parent = parent
        }

        func playerViewController(
            _ playerViewController: AVPlayerViewController,
            restoreUserInterfaceForPictureInPictureStopWithCompletionHandler completionHandler: @escaping (Bool) -> Void
        ) {
            completionHandler(true)
        }
    }

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = player
        controller.showsPlaybackControls = true

        controller.allowsPictureInPicturePlayback = true
        controller.canStartPictureInPictureAutomaticallyFromInline = true

        controller.delegate = context.coordinator
        
        return controller
    }

    func updateUIViewController(_ controller: AVPlayerViewController, context: Context) {
        controller.player = player
    }
}

class PlayerWrapper: Identifiable {
    let id = UUID()
    let player: AVPlayer

    init(player: AVPlayer) {
        self.player = player
    }
}

struct ContentView: View {
    @State private var player: AVPlayer?
    @State private var playerWrapper: PlayerWrapper?

    var body: some View {
        ZStack {
            Color.black
                .ignoresSafeArea()
            Button(action: {
                playFromClipboard()
            }) {
                Image(systemName: "film")
                    .font(.system(size: 48, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 90, height: 90)
                    .background(Circle().fill(Color.white.opacity(0.08)))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)

        .fullScreenCover(item: $playerWrapper, onDismiss: {
            cleanupPlayer()
        }) { wrapper in
            PlayerViewController(player: wrapper.player)
                .ignoresSafeArea()
        }
    }
    
    func cleanupPlayer() {
        player?.pause()
        player?.replaceCurrentItem(with: nil)
        player = nil
        playerWrapper = nil
    }

    func playFromClipboard() {
        cleanupPlayer()
        
        guard let clipboardString = UIPasteboard.general.string,
              let url = URL(string: clipboardString) else {
            print("Invalid URL in clipboard")
            return
        }
        setupAudioSession()

        // Attempt to override headers
        let headers = [
            "Referer": "https://www.patreon.com/",
            "Origin": "https://www.patreon.com/"
        ]

        let asset = AVURLAsset(
            url: url,
            options: [
                "AVURLAssetHTTPHeaderFieldsKey": headers
            ]
        )

        let item = AVPlayerItem(asset: asset)
        let player = AVPlayer(playerItem: item)

        self.player = player
        self.playerWrapper = PlayerWrapper(player: player)

        player.play()
    }
}

#Preview {
    ContentView()
}

// In Xcode:
// Target → Signing & Capabilities → + Capability → Background Modes
// Audio, AirPlay, and Picture in Picture
