import SwiftUI

extension Color {
    static let kxcBackground = Color(red: 0.955, green: 0.972, blue: 0.961)
    static let kxcCard = Color.white
    static let kxcInk = Color(red: 0.055, green: 0.105, blue: 0.088)
    static let kxcSecondary = Color(red: 0.38, green: 0.45, blue: 0.41)
    static let kxcGreen = Color(red: 0.09, green: 0.48, blue: 0.32)
    static let kxcMint = Color(red: 0.84, green: 0.95, blue: 0.89)
    static let kxcTeal = Color(red: 0.025, green: 0.15, blue: 0.16)
}

extension ShapeStyle where Self == Color {
    static var kxcBackground: Color { .kxcBackground }
    static var kxcCard: Color { .kxcCard }
    static var kxcInk: Color { .kxcInk }
    static var kxcSecondary: Color { .kxcSecondary }
    static var kxcGreen: Color { .kxcGreen }
    static var kxcMint: Color { .kxcMint }
    static var kxcTeal: Color { .kxcTeal }
}

struct BrandMark: View {
    var size: CGFloat = 52

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.03, green: 0.20, blue: 0.19), .kxcTeal], startPoint: .topTrailing, endPoint: .bottomLeading))
            Circle()
                .stroke(Color(red: 0.32, green: 0.91, blue: 0.67), lineWidth: size * 0.045)
                .frame(width: size * 0.55, height: size * 0.55)
            VStack(spacing: size * 0.105) {
                Capsule().fill(Color.mint.opacity(0.8)).frame(height: size * 0.055)
                Capsule().fill(Color(red: 0.86, green: 1, blue: 0.94)).frame(height: size * 0.055)
                Capsule().fill(Color.mint.opacity(0.65)).frame(height: size * 0.055)
            }
            .frame(width: size * 0.72)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct PageTitle: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(.kxcInk)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.kxcSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.top, 12)
    }
}

struct SectionCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14, content: { content })
            .padding(17)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.kxcCard, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.black.opacity(0.045)))
    }
}

extension View {
    @ViewBuilder
    func kxcNavigationBarHidden() -> some View {
        #if os(iOS)
        self.toolbar(.hidden, for: .navigationBar)
        #else
        self
        #endif
    }

    @ViewBuilder
    func kxcInlineNavigationTitle() -> some View {
        #if os(iOS)
        self.navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }

    @ViewBuilder
    func kxcNeverCapitalization() -> some View {
        #if os(iOS)
        self.textInputAutocapitalization(.never)
        #else
        self
        #endif
    }

    @ViewBuilder
    func kxcURLKeyboard() -> some View {
        #if os(iOS)
        self.keyboardType(.URL)
        #else
        self
        #endif
    }
}

struct EmptyStateView: View {
    let systemImage: String
    let title: String
    let detail: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 34, weight: .medium))
                .foregroundStyle(.kxcGreen)
            Text(title).font(.headline).foregroundStyle(.kxcInk)
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(.kxcSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
        .padding(.horizontal, 28)
    }
}
