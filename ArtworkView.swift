import ImageIO
import SwiftUI
import UIKit

struct ArtworkView: View {
    @Environment(\.deckTheme) private var theme
    @Environment(\.displayScale) private var displayScale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var loadedArtwork: (request: ThumbnailRequest, image: UIImage)?

    let url: URL?
    let size: CGFloat
    var glow: ArtworkGlowStyle = .idleThumbnail
    var tint: Color? = nil
    var topCropWidth: CGFloat? = nil

    private struct ThumbnailRequest: Equatable, Sendable {
        let url: URL
        let pixelSize: Int

        var cacheKey: NSString { "\(pixelSize):\(url.absoluteString)" as NSString }
    }

    @MainActor
    private static let thumbnails: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.totalCostLimit = 16 * 1024 * 1024
        return cache
    }()

    private var request: ThumbnailRequest? {
        guard let url else { return nil }
        let longestSide = max(size, topCropWidth ?? size)
        return ThumbnailRequest(url: url, pixelSize: max(1, Int((longestSide * displayScale).rounded(.up))))
    }

    var body: some View {
        let hasArtwork = loadedArtwork?.request == request && loadedArtwork != nil
        Group {
            if let loadedArtwork, loadedArtwork.request == request {
                Image(uiImage: loadedArtwork.image).resizable().scaledToFill()
                    .transition(.opacity)
            } else {
                Image(systemName: "music.note").font(.system(size: size * 0.32)).foregroundColor(theme.accent)
                    .frame(maxWidth: .infinity, maxHeight: .infinity).background(theme.surface)
            }
        }
        .frame(width: topCropWidth ?? size, height: size, alignment: topCropWidth == nil ? .center : .top)
        .animation(topCropWidth != nil && !reduceMotion ? .easeInOut(duration: 0.35) : nil, value: hasArtwork)
        .modifier(ArtworkGlow(tint: tint ?? theme.accent, style: glow))
        .accessibilityHidden(true)
        .task(id: request) { await loadThumbnail() }
    }

    @MainActor
    private func loadThumbnail() async {
        guard let request else {
            loadedArtwork = nil
            return
        }
        if let cached = Self.thumbnails.object(forKey: request.cacheKey) {
            loadedArtwork = (request, cached)
            return
        }
        let decoded = await Task.detached(priority: .utility) {
            guard let source = CGImageSourceCreateWithURL(request.url as CFURL, nil) else { return nil as CGImage? }
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceShouldCacheImmediately: true,
                kCGImageSourceThumbnailMaxPixelSize: request.pixelSize
            ]
            return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        }.value
        guard !Task.isCancelled, let decoded else { return }
        let image = UIImage(cgImage: decoded)
        Self.thumbnails.setObject(image, forKey: request.cacheKey, cost: decoded.bytesPerRow * decoded.height)
        loadedArtwork = (request, image)
    }
}

struct NowPlayingAtmosphere: View {
    @Environment(\.deckTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let primary: Color
    let secondary: Color

    var body: some View {
        let colors = WallpaperColors(
            primary: primary,
            secondary: secondary,
            background: theme.background,
            isArtworkDerived: theme.isArtworkDerived
        )

        ZStack {
            wallpaper(colors)
                .id(colors)
                .transition(.opacity)
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.5), value: colors)
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private struct WallpaperColors: Hashable {
        let primary: Color
        let secondary: Color
        let background: Color
        let isArtworkDerived: Bool
    }

    private func wallpaper(_ colors: WallpaperColors) -> some View {
        let primary = colors.primary
        let secondary = colors.secondary
        let background = colors.background
        let isArtworkDerived = colors.isArtworkDerived

        return GeometryReader { proxy in
            let width = proxy.size.width

            ZStack {
                background

                LinearGradient(
                    stops: [
                        .init(color: primary.opacity(isArtworkDerived ? 0.32 : 0.17), location: 0),
                        .init(color: primary.opacity(isArtworkDerived ? 0.20 : 0.08), location: 0.36),
                        .init(color: .clear, location: isArtworkDerived ? 0.90 : 0.78)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                RadialGradient(
                    colors: [primary.opacity(isArtworkDerived ? 0.58 : 0.44), .clear],
                    center: UnitPoint(x: 0.05, y: 0.06),
                    startRadius: 0,
                    endRadius: width * (isArtworkDerived ? 1.05 : 0.80)
                )

                RadialGradient(
                    colors: [secondary.opacity(0.38), .clear],
                    center: UnitPoint(x: 0.95, y: 0.17),
                    startRadius: 0,
                    endRadius: width * 0.70
                )

                RadialGradient(
                    colors: [primary.opacity(0.22), .clear],
                    center: UnitPoint(x: 0.51, y: 0.43),
                    startRadius: 0,
                    endRadius: width * 0.60
                )

                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0.54),
                        .init(color: background.opacity(0.76), location: 0.83),
                        .init(color: background, location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
    }
}

enum ArtworkGlowStyle {
    case cover
    case playingThumbnail
    case pausedThumbnail
    case idleThumbnail

    var isCover: Bool { self == .cover }

    var haloPadding: CGFloat {
        switch self {
        case .cover, .playingThumbnail: -4
        case .pausedThumbnail, .idleThumbnail: 1
        }
    }

    var haloRadius: CGFloat {
        switch self {
        case .cover: 22
        case .playingThumbnail: 7
        case .pausedThumbnail, .idleThumbnail: 5
        }
    }

    var haloOpacity: Double {
        switch self {
        case .cover: 0.48
        case .playingThumbnail: 0.50
        case .pausedThumbnail: 0.21
        case .idleThumbnail: 0
        }
    }

    var edgeOpacity: Double {
        switch self {
        case .cover: 0.70
        case .playingThumbnail: 0.90
        case .pausedThumbnail: 0.42
        case .idleThumbnail: 0.13
        }
    }
}

private struct ArtworkGlow: ViewModifier {
    @Environment(\.deckTheme) private var theme
    let tint: Color
    let style: ArtworkGlowStyle

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: style.isCover ? 18 : 7, style: .continuous)
    }

    func body(content: Content) -> some View {
        content
            .clipShape(shape)
            .background {
                if style != .idleThumbnail {
                    shape
                        .fill(tint.opacity(style.haloOpacity))
                        .padding(style.haloPadding)
                        .blur(radius: style.haloRadius)
                        .offset(y: style.isCover ? 8 : 1)
                        .allowsHitTesting(false)
                }
            }
            .overlay {
                if style == .idleThumbnail {
                    shape.strokeBorder(theme.border, lineWidth: 1)
                } else {
                    shape.strokeBorder(
                        LinearGradient(
                            colors: [
                                .white.opacity(style.edgeOpacity * 0.45),
                                tint.opacity(style.edgeOpacity),
                                .white.opacity(style.edgeOpacity * 0.12)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: style == .playingThumbnail ? 2.5 : 1
                    )
                }
            }
    }
}
