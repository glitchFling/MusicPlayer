import SwiftUI
import UIKit

struct DeckTheme {
    static let syncPreference = "sync_theme_with_artwork"
    static let standard = DeckTheme(accent: .deckBrass, background: .deckCharcoal, surface: .deckGraphite, border: .deckHairline)

    let accent: Color
    let background: Color
    let surface: Color
    let border: Color
    var isArtworkDerived = false

    init(accent: Color, background: Color, surface: Color, border: Color) {
        self.accent = accent
        self.background = background
        self.surface = surface
        self.border = border
    }

    init(artwork: ArtworkAccent.RGB) {
        func tint(base: Double, strength: Double) -> Color {
            Color(red: base + artwork.red * strength,
                  green: base + artwork.green * strength,
                  blue: base + artwork.blue * strength)
        }

        accent = tint(base: 0.57, strength: 0.38)
        background = tint(base: 0.07, strength: 0.13)
        surface = tint(base: 0.12, strength: 0.19)
        border = tint(base: 0.21, strength: 0.22)
        isArtworkDerived = true
    }
}

private enum DeckThemeKey: EnvironmentKey {
    static let defaultValue = DeckTheme.standard
}

extension EnvironmentValues {
    var deckTheme: DeckTheme {
        get { self[DeckThemeKey.self] }
        set { self[DeckThemeKey.self] = newValue }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    let onComplete: (() -> Void)?

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        controller.completionWithItemsHandler = { _, _, _, _ in
            DispatchQueue.main.async { onComplete?() }
        }
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct DeckIconButtonStyle: ButtonStyle {
    @Environment(\.deckTheme) private var theme
    var accent = false
    var accentColor: Color? = nil

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 18, weight: .semibold))
            .foregroundColor(accent ? .deckCharcoal : .deckBone)
            .frame(width: 52, height: 52)
            .background(accent ? (accentColor ?? theme.accent) : theme.surface)
            .clipShape(Circle())
            .overlay(Circle().stroke(theme.border, lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
    }
}

struct DeckPanel<Content: View>: View {
    @Environment(\.deckTheme) private var theme
    let content: Content

    init(@ViewBuilder content: () -> Content) { self.content = content() }

    var body: some View {
        content
            .padding(16)
            .background(theme.surface.opacity(0.92))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(theme.border, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .shadow(color: .black.opacity(0.25), radius: 16, y: 8)
    }
}


extension Color {
    static let deckCharcoal = Color(red: 0.106, green: 0.098, blue: 0.090)
    static let deckGraphite = Color(red: 0.180, green: 0.169, blue: 0.145)
    static let deckBone = Color(red: 0.929, green: 0.902, blue: 0.839)
    static let deckBrass = Color(red: 0.776, green: 0.545, blue: 0.235)
    static let deckEmber = Color(red: 0.651, green: 0.239, blue: 0.200)
    static let deckHairline = Color(red: 0.290, green: 0.267, blue: 0.235)
}

enum ArtworkAccent {
    static let fallback = Color.deckBrass

    typealias RGB = (red: Double, green: Double, blue: Double)

    static func colors(for url: URL) -> (accent: RGB, average: RGB)? {
        guard let image = UIImage(contentsOfFile: url.path), let cgImage = image.cgImage else { return nil }
        let size = 48
        var pixels = [UInt8](repeating: 0, count: size * size * 4)
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let bitmapInfo = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
        let rendered = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress,
                width: size,
                height: size,
                bitsPerComponent: 8,
                bytesPerRow: size * 4,
                space: colorSpace,
                bitmapInfo: bitmapInfo
            ) else { return false }
            context.interpolationQuality = .high
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: size, height: size))
            return true
        }
        guard rendered else { return nil }

        var candidates: [(score: Double, red: Double, green: Double, blue: Double)] = []
        var totalRed = 0.0
        var totalGreen = 0.0
        var totalBlue = 0.0
        var totalAlpha = 0.0
        for index in stride(from: 0, to: pixels.count, by: 4) {
            let alpha = Double(pixels[index + 3])
            guard alpha > 0 else { continue }
            totalRed += Double(pixels[index])
            totalGreen += Double(pixels[index + 1])
            totalBlue += Double(pixels[index + 2])
            totalAlpha += alpha
            let red = Double(pixels[index]) / alpha
            let green = Double(pixels[index + 1]) / alpha
            let blue = Double(pixels[index + 2]) / alpha
            let maximum = max(red, green, blue)
            let minimum = min(red, green, blue)
            let saturation = maximum == 0 ? 0 : (maximum - minimum) / maximum
            let luminance = 0.2126 * red + 0.7152 * green + 0.0722 * blue
            guard saturation >= 0.18, luminance >= 0.12, luminance <= 0.78 else { continue }
            let score = saturation * 0.7 + (1 - abs(luminance - 0.42)) * 0.3
            candidates.append((score, red, green, blue))
        }
        guard totalAlpha > 0 else { return nil }
        let average = (totalRed / totalAlpha, totalGreen / totalAlpha, totalBlue / totalAlpha)
        guard !candidates.isEmpty else { return (average, average) }
        candidates.sort { $0.score > $1.score }
        let sample = candidates.prefix(max(1, candidates.count / 12))
        let count = Double(sample.count)
        let red = sample.reduce(0) { $0 + $1.red } / count
        let green = sample.reduce(0) { $0 + $1.green } / count
        let blue = sample.reduce(0) { $0 + $1.blue } / count
        return ((red, green, blue), average)
    }
}

struct ArtworkPalette {
    let accent: Color
    let average: Color
    let theme: DeckTheme
}

extension ArtworkPalette {
    static let fallback = ArtworkPalette(accent: .deckBrass, average: .deckBrass, theme: .standard)
}

func artworkPalette(from colors: (accent: ArtworkAccent.RGB, average: ArtworkAccent.RGB)?) -> ArtworkPalette {
    guard let colors else { return .fallback }
    let base = Color(red: colors.accent.red, green: colors.accent.green, blue: colors.accent.blue)
    let average = Color(red: colors.average.red, green: colors.average.green, blue: colors.average.blue)
    return ArtworkPalette(accent: base, average: average, theme: DeckTheme(artwork: colors.accent))
}

@MainActor
final class ArtworkAccentStore: ObservableObject {
    @Published private(set) var palette = ArtworkPalette.fallback
    var color: Color { palette.accent }
    private var cache: [URL: ArtworkPalette] = [:]
    private var generation = 0

    func update(for song: Song?) {
        generation += 1
        guard let artworkURL = song?.artworkURL else {
            palette = .fallback
            return
        }
        if let cached = cache[artworkURL] {
            palette = cached
            return
        }
        let currentGeneration = generation
        palette = .fallback
        Task.detached(priority: .utility) {
            let colors = ArtworkAccent.colors(for: artworkURL)
            await MainActor.run {
                let resolved = artworkPalette(from: colors)
                if colors != nil {
                    self.cache[artworkURL] = resolved
                }
                guard self.generation == currentGeneration else { return }
                self.palette = resolved
            }
        }
    }
}


struct GradientButtonStyle: ButtonStyle {
    let gradient: LinearGradient
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.body, design: .monospaced).weight(.semibold))
            .foregroundColor(.white)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .background(gradient)
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color.white.opacity(0.2), lineWidth: 1))
            .cornerRadius(7)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}

struct DeckButtonStyle: ButtonStyle {
    @Environment(\.deckTheme) private var theme
    var accent = false
    var accentColor: Color? = nil

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.body, design: .monospaced).weight(.semibold))
            .foregroundColor(accent ? .deckCharcoal : .deckBone)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .background(accent ? (accentColor ?? theme.accent) : theme.surface)
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(theme.border, lineWidth: 1))
            .cornerRadius(7)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}


struct ReelView: View {
    @Environment(\.deckTheme) private var theme
    var isSpinning: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var rotation = 0.0

    var body: some View {
        ZStack {
            Circle().stroke(theme.border, lineWidth: 12)
            Circle().stroke(theme.accent.opacity(0.8), lineWidth: 2)
            ForEach(0..<6, id: \.self) { index in
                Capsule().fill(Color.deckBone.opacity(0.75)).frame(width: 3, height: 22)
                    .offset(y: -28).rotationEffect(.degrees(Double(index) * 60))
            }
            Circle().fill(theme.accent).frame(width: 13, height: 13)
        }
        .rotationEffect(.degrees(rotation))
        .onChange(of: isSpinning) { spinning in
            guard spinning, !reduceMotion else { return }
            withAnimation(.linear(duration: 4).repeatForever(autoreverses: false)) { rotation += 360 }
        }
        .accessibilityHidden(true)
    }
}
