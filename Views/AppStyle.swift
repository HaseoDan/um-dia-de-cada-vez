import SwiftUI

enum AppStyle {
    static let rose = Color(red: 0.851, green: 0.604, blue: 0.686) // #D99AAF
    static let cream = Color(red: 0.969, green: 0.937, blue: 0.875) // #F7EFDF
    static let ink = Color(red: 0.278, green: 0.216, blue: 0.216)
    static let mutedInk = Color(red: 0.459, green: 0.376, blue: 0.376)

    static let pagePadding: CGFloat = 22
    static let cardRadius: CGFloat = 24
}

struct SoftCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.92), in: RoundedRectangle(cornerRadius: AppStyle.cardRadius))
    }
}

extension View {
    func appPageBackground() -> some View {
        background(AppStyle.cream.ignoresSafeArea())
    }
}
