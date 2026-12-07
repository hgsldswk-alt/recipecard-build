import StoreKit
import SwiftUI

struct SettingsView: View {
    @Bindable var model: AppModel
    @Environment(\.requestReview) private var requestReview

    var body: some View {
        PaperScreen {
            ScrollView {
                VStack(alignment: .leading, spacing: 17) {
                    if !model.free {
                        Button { model.openPaywall() } label: {
                            PremiumHero(
                                title: L.t(model.entitlement?.purchasedPro == true ? "paywall.purchased" : "paywall.title"),
                                subtitle: model.legacyDays.map { L.f("paywall.remaining", $0) } ?? L.t("paywall.intro"),
                                compact: true
                            )
                        }
                        .accessibilityIdentifier("settings-pro")
                    }
                    VStack(spacing: 0) {
                        NavigationLink { BookListView(model: model) } label: {
                            SettingsLabel(key: "book.manage", symbol: "books.vertical")
                        }
                        .accessibilityIdentifier("manage-books")
                        Divider()
                        Button { model.backup() } label: {
                            SettingsLabel(key: "backup.create", symbol: "externaldrive")
                        }
                        .accessibilityIdentifier("backup-create")
                        Divider()
                        NavigationLink { ThemeView(model: model) } label: {
                            SettingsLabel(key: "premium.theme", symbol: "paintpalette")
                        }
                        .accessibilityIdentifier("settings-theme")
                    }
                    .modifier(PaperCard())
                    VStack(spacing: 0) {
                        NavigationLink { PrivacyView() } label: {
                            SettingsLabel(key: "settings.privacy", symbol: "hand.raised")
                        }
                        .accessibilityIdentifier("settings-privacy")
                        Divider()
                        Button {
                            requestReview()
                        } label: {
                            SettingsLabel(key: "settings.rate", symbol: "star")
                        }
                        .accessibilityIdentifier("settings-review")
                    }
                    .modifier(PaperCard())
                    if !model.free {
                        Button { model.restorePurchases() } label: {
                            SettingsLabel(key: "paywall.restore", symbol: "arrow.clockwise", chevron: false)
                        }
                        .accessibilityIdentifier("settings-restore")
                        .modifier(PaperCard())
                    }
                }
                .buttonStyle(.plain)
                .disabled(model.busy)
                .padding(22).frame(maxWidth: 620).frame(maxWidth: .infinity)
            }
        }
        .navigationTitle(L.t("settings.title"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(L.t("common.close")) { model.panel = nil }.accessibilityIdentifier("settings-close")
            }
        }
    }
}

private struct SettingsLabel: View {
    let key: String
    let symbol: String
    var chevron = true
    @Environment(\.recipeTheme) private var theme

    var body: some View {
        HStack(spacing: 13) {
            FeatureIcon(symbol: symbol, color: theme.tint)
            Text(L.t(key)).font(.body.weight(.medium))
            Spacer()
            if chevron {
                Image(systemName: "chevron.right").font(.caption.weight(.semibold))
                    .foregroundStyle(Paper.muted).accessibilityHidden(true)
            }
        }.padding(.horizontal, 15).padding(.vertical, 10)
            .frame(minHeight: 53).contentShape(Rectangle())
    }
}

private struct ThemeView: View {
    @Bindable var model: AppModel

    var body: some View {
        PaperScreen {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(RecipeTheme.allCases) { theme in
                        Button { model.chooseTheme(theme) } label: {
                            HStack {
                                FeatureIcon(symbol: "paintpalette.fill", color: theme.tint)
                                Text(L.t("theme." + theme.rawValue)).fontWeight(.semibold)
                                Spacer()
                                if model.theme == theme {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(theme.tint).accessibilityHidden(true)
                                }
                            }
                            .padding(12).modifier(PaperCard())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(model.theme == theme ? .isSelected : [])
                        .accessibilityIdentifier("theme-" + theme.rawValue)
                    }
                }
                .padding(22).frame(maxWidth: 620).frame(maxWidth: .infinity)
            }
        }
        .navigationTitle(L.t("premium.theme"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct BookListView: View {
    @Bindable var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var editing = false
    @State private var editingID: UUID?
    @State private var name = ""

    var body: some View {
        PaperScreen {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(model.library.books) { book in
                        Button {
                            editingID = book.id
                            name = model.bookName(book)
                            editing = true
                        } label: {
                            HStack {
                                Text(model.bookName(book)).font(.body.weight(.semibold))
                                Spacer()
                                Image(systemName: "pencil").foregroundStyle(Paper.brand).accessibilityHidden(true)
                            }
                            .frame(minHeight: 49)
                            .padding(.horizontal, 14).modifier(PaperCard(radius: 12))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("rename-book-" + book.id.uuidString)
                    }
                    Button {
                        if model.hasPro {
                            editingID = nil
                            name = ""
                            editing = true
                        } else {
                            model.openPaywall(reason: "limit.books")
                        }
                    } label: { Label(L.t("book.add"), systemImage: "plus") }
                        .buttonStyle(PaperButton())
                        .accessibilityIdentifier("book-add")
                }
                .padding(22).frame(maxWidth: 620).frame(maxWidth: .infinity)
            }
        }
        .navigationTitle(L.t("book.manage"))
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button { dismiss() } label: {
                    Label(L.t("common.back"), systemImage: "chevron.left")
                }
                .accessibilityIdentifier("books-back")
            }
        }
        .navigationDestination(isPresented: $editing) {
            PaperScreen {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        TextField(L.t("book.name"), text: $name)
                            .textFieldStyle(.roundedBorder)
                            .accessibilityIdentifier("book-editor-name")
                        Button(L.t("common.save")) {
                            model.saveBook(id: editingID, name: name) { editing = false }
                        }
                        .buttonStyle(PaperButton())
                        .accessibilityIdentifier("book-editor-save")
                    }
                    .disabled(model.busy)
                    .padding(22).frame(maxWidth: 620).frame(maxWidth: .infinity)
                }
            }
            .navigationTitle(L.t(editingID == nil ? "book.add" : "book.rename"))
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L.t("common.cancel")) { editing = false }
                        .disabled(model.busy)
                        .accessibilityIdentifier("book-editor-cancel")
                }
            }
        }
    }
}

private struct PrivacyView: View {
    var body: some View {
        PaperScreen {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Paper.title(L.t("settings.privacy"))
                    Text(L.t("privacy.local"))
                    Text(L.t("privacy.sharing"))
                    Text(L.t("privacy.store"))
                }
                .frame(maxWidth: 620, alignment: .leading).padding(22).frame(maxWidth: .infinity)
            }
        }
        .navigationTitle(L.t("settings.privacy"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

