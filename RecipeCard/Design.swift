import SwiftUI
import UIKit

enum RecipeTheme: String, CaseIterable, Identifiable {
    case original, herb, ocean
    var id: Self { self }

    var tint: Color {
        switch self {
        case .original: Paper.brand
        case .herb: Color(red: 0.20, green: 0.37, blue: 0.27)
        case .ocean: Color(red: 0.15, green: 0.34, blue: 0.48)
        }
    }

    var background: Color {
        switch self {
        case .original: Paper.base
        case .herb: Color(red: 0.94, green: 0.96, blue: 0.92)
        case .ocean: Color(red: 0.93, green: 0.95, blue: 0.97)
        }
    }

    var wash: Color {
        self == .original ? Paper.wash : tint.opacity(0.10)
    }
}

private struct RecipeThemeKey: EnvironmentKey {
    static let defaultValue = RecipeTheme.original
}

extension EnvironmentValues {
    var recipeTheme: RecipeTheme {
        get { self[RecipeThemeKey.self] }
        set { self[RecipeThemeKey.self] = newValue }
    }
}

enum Paper {
    static let base = Color(red: 248.0 / 255, green: 245.0 / 255, blue: 239.0 / 255)
    static let sheet = Color(uiColor: RecipeCardArt.paper)
    static let ink = Color(uiColor: RecipeCardArt.ink)
    static let muted = Color(red: 98.0 / 255, green: 90.0 / 255, blue: 83.0 / 255)
    static let brand = Color(uiColor: RecipeCardArt.brand)
    static let line = Color(uiColor: RecipeCardArt.line)
    static let wash = Color(red: 248.0 / 255, green: 234.0 / 255, blue: 228.0 / 255)

    static func title(_ text: String) -> some View {
        Text(text).font(.largeTitle.weight(.heavy)).tracking(-0.8)
            .foregroundStyle(ink).accessibilityAddTraits(.isHeader)
    }
}

struct PaperCard: ViewModifier {
    var radius: CGFloat = 15
    var fill = Paper.sheet
    var border = Paper.line

    func body(content: Content) -> some View {
        content.background(fill, in: RoundedRectangle(cornerRadius: radius))
            .overlay {
                RoundedRectangle(cornerRadius: radius).strokeBorder(border, lineWidth: 1).allowsHitTesting(false)
            }
    }
}

struct PaperButton: ButtonStyle {
    @Environment(\.recipeTheme) private var theme
    var primary = true
    var tall = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.bold))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 11)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: tall ? 53 : 46)
            .foregroundStyle(primary ? .white : Paper.ink)
            .modifier(PaperCard(radius: 14, fill: primary ? theme.tint : Paper.sheet,
                                border: primary ? .clear : Paper.line))
            .opacity(configuration.isPressed ? 0.78 : 1)
            .contentShape(Rectangle())
    }
}

struct IconButton: View {
    let key: String
    let symbol: String
    let id: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.title3.weight(.semibold))
                .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(L.t(key))
        .accessibilityIdentifier(id)
    }
}

struct SectionLabel: View {
    var key: String
    var body: some View {
        Text(L.t(key)).font(.subheadline.weight(.heavy)).accessibilityAddTraits(.isHeader)
    }
}

struct PaperScreen<Content: View>: View {
    @Environment(\.recipeTheme) private var theme
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }

    var body: some View {
        content.frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(theme.background.ignoresSafeArea())
            .foregroundStyle(Paper.ink)
            .tint(theme.tint)
    }
}

struct FeatureIcon: View {
    let symbol: String
    let color: Color

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: 40, height: 40)
            .background(color.opacity(0.13), in: RoundedRectangle(cornerRadius: 12))
            .accessibilityHidden(true)
    }
}

struct PremiumHero: View {
    let title: String
    let subtitle: String
    var compact = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let vertical = typeSize.isAccessibilitySize
        let layout = vertical ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 12))
        layout {
            VStack(alignment: .leading, spacing: 7) {
                Text(title).font(compact ? .title3.bold() : .title2.bold())
                    .accessibilityAddTraits(.isHeader)
                Text(subtitle).font(.subheadline)
                    .foregroundStyle(Paper.ink.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(.white.opacity(0.55))
                    .frame(width: compact ? 42 : 55, height: compact ? 52 : 68)
                    .rotationEffect(.degrees(-13))
                Image(systemName: "fork.knife")
                    .font(.system(size: compact ? 19 : 28, weight: .semibold))
                    .foregroundStyle(Paper.brand)
                    .rotationEffect(.degrees(-13))
                Image(systemName: "sparkles")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color(red: 0.48, green: 0.31, blue: 0.10))
                    .offset(x: compact ? 21 : 28, y: compact ? -19 : -27)
            }
            .frame(width: compact ? 61 : 82, height: compact ? 62 : 90)
            .accessibilityHidden(true)
        }
        .padding(compact ? 15 : 20)
        .background(
            LinearGradient(colors: [Paper.brand.opacity(0.26), Paper.wash, Paper.sheet],
                           startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 20)
        )
        .shadow(color: Paper.ink.opacity(0.07), radius: 12, x: 0, y: 4)
    }
}

struct NoteBanner: View {
    let text: String
    let id: String
    var actionKey: String? = nil
    var action: (() -> Void)? = nil
    let dismiss: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                Text(text).font(.footnote.weight(.medium))
                    .padding(.top, 9)
                if let action, let actionKey {
                    Button(L.t(actionKey), action: action)
                        .font(.subheadline.weight(.bold)).padding(.vertical, 7)
                        .accessibilityIdentifier(id + "-action")
                }
            }
            Spacer(minLength: 0)
            IconButton(key: "common.dismiss", symbol: "xmark", id: id + "-dismiss", action: dismiss)
                .foregroundStyle(Paper.muted)
        }
        .padding(.leading, 12)
        .modifier(PaperCard(radius: 10, fill: Paper.wash))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(id)
    }
}

struct RecipePhotoView: View {
    let store: RecipeStore
    let path: String?
    let accessibilityID: String
    var pending: Data? = nil
    @State private var image: UIImage?

    private struct Input: Equatable {
        let path: String?
        let pending: Data?
    }

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable().scaledToFit().frame(maxHeight: 260).frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .accessibilityLabel(L.t("photo.label"))
                    .accessibilityIdentifier(accessibilityID)
            }
        }
        .task(id: Input(path: path, pending: pending)) {
            image = nil
            let data: Data?
            if let pending { data = pending } else { data = try? await store.photoData(path) }
            let loaded = await Task.detached { data.flatMap { UIImage(data: $0)?.preparingForDisplay() } }.value
            if !Task.isCancelled { image = loaded }
        }
    }
}
