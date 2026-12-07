import StoreKit
import SwiftUI

extension PremiumFeature {
    var titleKey: String { "premium." + rawValue }
}

struct PaywallView: View {
    @Bindable var model: AppModel
    @Environment(\.dynamicTypeSize) private var typeSize

    private let herb = Color(red: 0.20, green: 0.39, blue: 0.28)
    private let ocean = Color(red: 0.15, green: 0.34, blue: 0.49)
    private let honey = Color(red: 0.52, green: 0.33, blue: 0.10)

    var body: some View {
        PaperScreen {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    PremiumHero(title: L.t("paywall.title"), subtitle: L.t("paywall.intro"))
                    if let days = model.legacyDays {
                        Text(L.f("paywall.remaining", days)).font(.subheadline.bold())
                            .foregroundStyle(Paper.brand).accessibilityIdentifier("premium-remaining")
                    }
                    if let reason = model.paywallReason {
                        Label(L.t(reason), systemImage: "lock.fill")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(Paper.brand)
                    }
                    benefits
                    comparison
                }
                .padding(.horizontal, 20).padding(.bottom, 15)
                .frame(maxWidth: 620).frame(maxWidth: .infinity)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) { checkout }
        }
        .environment(\.recipeTheme, .original)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: model.showingFirstLaunchPaywall ? .topBarTrailing : .cancellationAction) {
                Button(model.showingFirstLaunchPaywall ? L.t("paywall.continueFree") : L.t("common.close")) {
                    model.closePaywall()
                }
                .disabled(model.busy).accessibilityIdentifier("paywall-close")
            }
        }
        .task { await model.loadProducts() }
    }

    private var benefits: some View {
        VStack(alignment: .leading, spacing: 14) {
            benefit("paywall.collection", "paywall.collectionBenefit", "books.vertical.fill", Paper.brand)
            benefit("premium.scale", "paywall.scaleBenefit", "scalemass.fill", honey)
            benefit("paywall.insights", "paywall.insightsBenefit", "chart.bar.xaxis", ocean)
            benefit("paywall.files", "paywall.filesBenefit", "square.and.arrow.up.fill", herb)
            benefit("premium.reminders", "paywall.remindersBenefit", "bell.badge.fill", honey)
            benefit("premium.theme", "paywall.themeBenefit", "paintpalette.fill", ocean)
        }
        .padding(15).modifier(PaperCard(radius: 18))
        .shadow(color: Paper.ink.opacity(0.06), radius: 12, x: 0, y: 4)
    }

    private func benefit(_ title: String, _ subtitle: String, _ symbol: String, _ color: Color) -> some View {
        HStack(alignment: .top, spacing: 11) {
            FeatureIcon(symbol: symbol, color: color)
            VStack(alignment: .leading, spacing: 4) {
                Text(L.t(title)).font(.subheadline.bold())
                Text(L.t(subtitle)).font(.footnote).foregroundStyle(Paper.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private var comparison: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !typeSize.isAccessibilitySize {
                HStack(alignment: .top, spacing: 8) {
                    Color.clear.frame(height: 1).frame(maxWidth: .infinity).accessibilityHidden(true)
                    cell(L.t("plan.free"))
                    cell(L.t("plan.premium"), highlight: true)
                }
                Divider()
            }
            comparisonRow("home.recipes", L.f("plan.upTo", FreePlan.recipeLimit), L.t("plan.unlimited"))
            comparisonRow("book.title", L.f("plan.upTo", 1), L.t("plan.unlimited"))
            comparisonRow("pin.pinned", L.f("plan.upTo", FreePlan.pinnedLimit), L.t("plan.unlimited"))
            comparisonRow("history.title", L.t("plan.recent"), L.t("premium.history"))
            comparisonRow("reminder.title", L.t("plan.basic"), L.t("premium.reminders"))
        }
        .padding(14).modifier(PaperCard(radius: 18))
    }

    private func comparisonRow(_ key: String, _ free: String, _ premium: String) -> some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 5))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 8))
        return layout {
            cell(L.t(key))
            cell(typeSize.isAccessibilitySize ? L.f("plan.value", L.t("plan.free") as NSString, free as NSString) : free)
            cell(typeSize.isAccessibilitySize ? L.f("plan.value", L.t("plan.premium") as NSString, premium as NSString) : premium,
                 highlight: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(L.t(key) + ". " + L.f("plan.value", L.t("plan.free") as NSString, free as NSString)
                                  + ". " + L.f("plan.value", L.t("plan.premium") as NSString, premium as NSString)))
    }

    private func cell(_ title: String, highlight: Bool = false) -> some View {
        Text(title).font(.footnote.weight(highlight ? .bold : .semibold))
            .foregroundStyle(highlight ? Paper.brand : Paper.ink)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var checkout: some View {
        VStack(spacing: 4) {
            if model.entitlement?.purchasedPro == true {
                Label(L.t("paywall.purchased"), systemImage: "checkmark.seal.fill")
                    .font(.headline).foregroundStyle(Paper.brand)
            } else {
                Button { model.purchase() } label: {
                    VStack(spacing: 4) {
                        Label(buyText, systemImage: "lock.open.fill")
                        Text(L.t("paywall.lifetime")).font(.caption.weight(.semibold))
                    }
                }
                .buttonStyle(PaperButton(tall: true)).accessibilityIdentifier("paywall-buy")
            }
            ViewThatFits {
                HStack(spacing: 16) { footer; restoreButton }
                VStack(spacing: 0) { footer; restoreButton }
            }
        }
        .disabled(model.busy)
        .padding(.horizontal, 20).padding(.top, 10)
        .frame(maxWidth: 620).frame(maxWidth: .infinity)
        .background {
            Paper.sheet.shadow(color: Paper.ink.opacity(0.10), radius: 12, y: -3)
        }
    }

    private var footer: some View {
        Text(L.t("paywall.footer")).font(.footnote).foregroundStyle(Paper.muted)
    }

    private var restoreButton: some View {
        Button(L.t("paywall.restore")) { model.restorePurchases() }
            .font(.subheadline.bold()).frame(minHeight: 44)
            .accessibilityIdentifier("paywall-restore")
    }

    private var buyText: String {
        if let price = model.product?.displayPrice ?? (model.testing ? "US$2.99" : nil) {
            return L.f("paywall.buyPrice", price as NSString)
        }
        return L.t("paywall.buy")
    }
}
