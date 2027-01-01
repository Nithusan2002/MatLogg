import SwiftUI

struct ProductDetailView: View {
    let product: Product
    @ObservedObject var appState: AppState
    @EnvironmentObject private var productViewModel: ProductViewModel
    let onLogComplete: ((ReceiptPayload) -> Void)?

    var body: some View {
        ProductDetailContent(product: product, appState: appState,
                             repository: productViewModel.barcodeRepository,
                             favorites: productViewModel.favoriteRepository,
                             metadataRepository: productViewModel.metadataRepository,
                             onLogComplete: onLogComplete)
            .id(product.id)
    }
}

private struct ProductDetailContent: View {
    @Environment(\.productImageRepository) private var imageRepository
    @Environment(\.productDetailImageLookup) private var imageLookup
    @StateObject private var detailModel: ProductDetailViewModel
    private var product: Product { detailModel.product }

    init(product: Product, appState: AppState, repository: any BarcodeLookupRepository,
         favorites: any ProductFavoriteRepository, metadataRepository: any ProductRepository,
         onLogComplete: ((ReceiptPayload) -> Void)?) {
        self.appState = appState
        self.onLogComplete = onLogComplete
        _detailModel = StateObject(wrappedValue: ProductDetailViewModel(product: product, repository: repository, favorites: favorites, metadataRepository: metadataRepository))
    }

    @ObservedObject var appState: AppState
    @EnvironmentObject var logViewModel: LogViewModel
    @EnvironmentObject var productViewModel: ProductViewModel
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var preferencesViewModel: PreferencesViewModel
    let onLogComplete: ((ReceiptPayload) -> Void)?
    @Environment(\.dismiss) var dismiss

    private var amountModel: AmountSelectionViewModel { detailModel.amountModel }
    private var isFavorite: Bool { detailModel.isFavorite }
    @State private var selectedMealType = "lunsj"
    @State private var showImagePreview = false
    @State private var showNutritionImproving = true
    @State private var showManualValues = false
    private var isLogging: Bool { detailModel.isLogging }
    private var logError: String? { detailModel.logError }
    @State private var hasConfiguredAmount = false


    var body: some View {
        FoodLoggingCard(mode: .add, amount: amountModel, meal: $selectedMealType,
                        dateLabel: logDateLabel, isSaving: isLogging,
                        nutrition: { amount in
                            guard let amount else { return nil }
                            return detailModel.nutrition(for: amount)
                        }) {
            cardHeader
        } identity: {
            if let error = detailModel.favoriteError {
                ErrorMessageView(error)
                Button("Prøv igjen") {
                    Task { await detailModel.loadFavorite(owner: authViewModel.currentUser?.id) }
                }
                .frame(minHeight: 44)
            }
            FoodLoggingIdentity(mode: .add, name: product.name, brand: product.brand) {
                if imageUrl != nil || product.localImageData != nil {
                    Button { showImagePreview = true } label: { heroView }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Vis produktbildet")
                        .accessibilityIdentifier("food-card-photo")
                } else {
                    heroView
                }
            }
        } details: {
            if product.source == "user" {
                CardContainer {
                    VStack(alignment: .leading, spacing: 8) {
                        FoodGroupPicker(selection: Binding(
                            get: { product.selectedFoodGroup.flatMap(FoodGroup.init(rawValue:)) },
                            set: { group in
                                Task { await detailModel.updateFoodGroup(group, owner: authViewModel.currentUser?.id) }
                            }
                        ))
                        .disabled(detailModel.isSavingFoodGroup || isLogging)
                        if let error = detailModel.foodGroupError {
                            ErrorMessageView(error)
                        }
                    }
                }
            }


            if product.nutritionPreparation == .prepared {
                Button("Registrer verdier fra pakken") { showManualValues = true }
                    .font(AppTypography.body)
                    .foregroundStyle(AppColors.actionText)
                    .frame(minHeight: 44)
                    .disabled(isLogging)
                    .accessibilityIdentifier("prepared-register-manual-values")
            }
            FoodCardProductInformation(product: product) {
                if detailModel.canRefresh {
                    Divider()
                    refreshProductButton.frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
        } footer: {
            if let message = detailModel.refreshMessage {
                Text(message)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
                    .accessibilityIdentifier("productRefreshMessage")
            }
            if let logError {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.circle.fill")
                    Text(logError)
                    Spacer()
                    Button("Prøv igjen", action: logProduct)
                        .font(AppTypography.captionEmphasis)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.actionText)
                .accessibilityElement(children: .combine)
            }
            ProductLogButton(amountModel: amountModel, selectedMealType: selectedMealType,
                             unit: product.amountUnit, isLogging: isLogging, onLog: logProduct)
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Ferdig") { hideKeyboard() }
                    .foregroundColor(AppColors.actionText)
            }
        }
        .task { await detailModel.refresh(manually: false) }
        .task(id: detailModel.catalogImageRequest) {
            await detailModel.loadCatalogImage(using: imageLookup, images: imageRepository)
        }
        .onChange(of: detailModel.product.selectedFoodGroup) { _, _ in
            productViewModel.metadataDidChange()
        }
        .task(id: authViewModel.currentUser?.id) {
            await detailModel.loadFavorite(owner: authViewModel.currentUser?.id)
        }
        .onChange(of: detailModel.product.servings) { _, servings in
            amountModel.updateServings(servings ?? [])
        }
        .onAppear {
            guard !hasConfiguredAmount else { return }
            hasConfiguredAmount = true
            if product.nutritionPreparation != .prepared,
               let userId = authViewModel.currentUser?.id,
               let lastUsed = preferencesViewModel.lastUsedAmount(for: product.id, userId: userId) {
                amountModel.restore(amount: lastUsed, portion: preferencesViewModel.lastUsedPortion(for: product.id, userId: userId))
            } else if let suggested = amountModel.servings.first(where: \.isDefaultSuggestion) {
                amountModel.select(suggested)
            } else {
                amountModel.restore(amount: 100, portion: nil)
            }
            selectedMealType = appState.selectedMealType
            showNutritionImproving = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                showNutritionImproving = false
            }
        }
        .fullScreenCover(isPresented: $showManualValues) {
            RecoverableManualLoggingView(barcode: product.barcodeEan) { receipt in
                showManualValues = false
                onLogComplete?(receipt)
                dismiss()
            }
        }
        .sheet(isPresented: $showImagePreview) {
            ImagePreviewView(imageUrl: imageUrl?.absoluteString, localData: product.localImageData,
                             source: usesCatalogImageLookup ? detailModel.catalogImage?.source ?? .none : product.imageSource)
        }
    }

    private var cardHeader: some View {
        MatLoggSheetHeader(title: "Legg til matvare", isCloseDisabled: isLogging,
                            closeIdentifier: "product-detail-close") { dismiss() }
            .overlay(alignment: .trailing) {
                Button(action: toggleFavorite) {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .font(.system(size: 18))
                        .foregroundStyle(isFavorite ? AppColors.action : AppColors.textSecondary)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isFavorite ? "Fjern fra favoritter" : "Legg til favoritt")
                .disabled(detailModel.isChangingFavorite || detailModel.favoriteError != nil)
            }
    }

    @ViewBuilder
    private var refreshProductButton: some View {
        if detailModel.canRefresh {
            Button {
                Task { await detailModel.refresh(manually: true) }
            } label: {
                Text(detailModel.isRefreshing ? "Henter …" : "Oppdater")
                    .font(AppTypography.secondaryEmphasis)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .buttonStyle(.plain)
            .foregroundStyle(AppColors.actionText)
            .accessibilityLabel(detailModel.isRefreshing ? "Henter produktdata" : "Hent oppdaterte produktdata")
            .disabled(detailModel.isRefreshing || isLogging)
        }
    }

    private func logProduct() {
        let mealType = selectedMealType
        let loggedDate = appState.logSelectedDate
        Task {
            let success = await detailModel.log(amount: amountModel) { product, amount, portion in
                guard let userId = authViewModel.currentUser?.id else { return false }
                guard await logViewModel.logFood(product: product, amountG: Float(amount),
                    mealType: mealType, userId: userId, date: loggedDate, portionSelection: portion) else { return false }
                if product.nutritionPreparation != .prepared {
                    preferencesViewModel.setLastUsedAmount(amount, for: product.id, userId: userId)
                    preferencesViewModel.setLastUsedPortion(portion, for: product.id, userId: userId)
                }
                HapticFeedbackService.shared.trigger(.loggingSuccess, isEnabled: preferencesViewModel.hapticsFeedbackEnabled)
                SoundFeedbackService.shared.play(.loggingSuccess, isEnabled: preferencesViewModel.soundFeedbackEnabled)
                onLogComplete?(ReceiptPayload(product: product, amountG: amount,
                    amountUnit: product.amountUnit, mealType: mealType, loggedDate: loggedDate, portionSelection: portion))
                return true
            }
            guard success else { return }
            dismiss()
            if let userId = authViewModel.currentUser?.id {
                await logViewModel.loadTodaysSummary(userId: userId)
                await appState.refreshSyncStatus()
            }
        }
    }

    private var logDateLabel: String {
        let date = appState.logSelectedDate
        if Calendar.current.isDateInToday(date) { return "Logges i dag" }
        if Calendar.current.isDateInYesterday(date) { return "Logges i går" }
        if Calendar.current.isDateInTomorrow(date) { return "Logges i morgen" }
        let formattedDate = date.formatted(
            .dateTime.day().month(.abbreviated).locale(Locale(identifier: "nb_NO"))
        )
        return "Logges \(formattedDate)"
    }

    @ViewBuilder private var heroView: some View {
        if let pixels = detailModel.catalogImage?.pixels {
            ProductHeroImageView(image: UIImage(cgImage: pixels), height: 160, cornerRadius: 18)
        } else {
            ProductHeroImageView(localData: product.localImageData, url: imageUrl, height: 160, cornerRadius: 18, hidesPlaceholder: true)
        }
    }

    private var usesCatalogImageLookup: Bool {
        imageLookup != nil && imageRepository != nil && detailModel.catalogImageRequest != nil
    }

    private var imageUrl: URL? {
        if usesCatalogImageLookup { return detailModel.catalogImage?.url }
        return product.displayImageURL.flatMap(URL.init(string:))
    }

    private func toggleFavorite() {
        Task {
            guard let userId = authViewModel.currentUser?.id else { return }
            if await detailModel.toggleFavorite(owner: userId) {
                HapticFeedbackService.shared.trigger(
                    .favoriteToggle,
                    isEnabled: preferencesViewModel.hapticsFeedbackEnabled
                )
                await appState.refreshSyncStatus()
            } else {
                appState.errorMessage = detailModel.favoriteError
            }
        }
    }
}

struct ImagePreviewView: View {
    let imageUrl: String?
    var localData: Data? = nil
    var source: ImageSource = .none
    @Environment(\.dismiss) var dismiss
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0

    private var attribution: String? {
        guard localData == nil, imageUrl != nil else { return nil }
        switch source {
        case .openFoodFacts: return "Bilde fra Open Food Facts"
        case .kassalapp: return "Bildelenke fra Kassalapp"
        case .user, .none: return nil
        }
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            VStack(spacing: 12) {
                HStack {
                    Spacer()
                    Button("Lukk") { dismiss() }
                        .foregroundColor(AppColors.actionText)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                Spacer()

                ProductPhotoView(localData: localData, url: imageUrl.flatMap(URL.init(string:)))
                    .padding(16)
                if let attribution {
                    Text(attribution)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                        .accessibilityIdentifier("product-image-attribution")
                }

                Spacer()
            }
        }
    }
}

// MARK: - Supporting Views

struct FoodCardProductInformation<Actions: View>: View {
    let product: Product
    @ViewBuilder let actions: Actions
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @EnvironmentObject private var preferences: PreferencesViewModel
    @State private var isExpanded = false
    @State private var showPer100g = false
    @State private var showNutriScoreInfo = false
    @State private var showProcessingInfo = false

    var body: some View {
        let catalog = ProductCatalogPresentation(product: product)
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                Button { isExpanded.toggle() } label: {
                    HStack(spacing: 8) {
                        Text("Produktinformasjon")
                            .font(AppTypography.sectionTitle)
                        Spacer(minLength: 0)
                        Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                            .foregroundStyle(AppColors.action)
                            .accessibilityHidden(true)
                    }
                    .foregroundStyle(AppColors.ink)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityValue(isExpanded ? "Utvidet" : "Skjult")
                .accessibilityIdentifier("food-card-product-information")
                if isExpanded {
                    DisclosureGroup(isExpanded: $showPer100g) {
                        VStack(spacing: 8) {
                            NutritionRowView(
                            label: "Energi",
                            value: per100Energy(product)
                            )
                            NutritionRowView(
                            label: "Protein",
                            value: per100Grams(product.proteinGPer100g)
                            )
                            NutritionRowView(
                            label: "Fett",
                            value: per100Grams(product.fatGPer100g)
                            )
                            optionalNutritionRow("Hvorav mettet fett", grams: product.saturatedFatGPer100g, indented: true)
                            optionalNutritionRow("Hvorav enumettet fett", grams: product.monounsaturatedFatGPer100g, indented: true)
                            optionalNutritionRow("Hvorav flerumettet fett", grams: product.polyunsaturatedFatGPer100g, indented: true)
                            NutritionRowView(
                            label: "Karbohydrat",
                            value: per100Grams(product.carbsGPer100g)
                            )
                            optionalNutritionRow("Hvorav sukkerarter", grams: product.sugarGPer100g, indented: true)
                            optionalNutritionRow("Hvorav stivelse", grams: product.starchGPer100g, indented: true)
                            optionalNutritionRow("Hvorav sukkeralkoholer", grams: product.polyolsGPer100g, indented: true)
                            optionalNutritionRow("Kostfiber", grams: product.fiberGPer100g)
                            optionalNutritionRow("Salt", grams: product.saltGPer100g)
                            nutritionSource
                        }
                        .padding(.top, 8)
                    } label: {
                        Text("Næringsinnhold per 100 \(product.amountUnit.rawValue)\(product.nutritionPreparation == .prepared ? " tilberedt mat" : "")")
                        .font(AppTypography.bodyEmphasis)
                        .foregroundColor(AppColors.ink)
                        .frame(minHeight: 44, alignment: .leading)
                    }
                    if catalog.processingInfo != nil {
                        Divider()
                        Button { showNutriScoreInfo = true } label: {
                            let layout = dynamicTypeSize.isAccessibilitySize
                                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                                : AnyLayout(HStackLayout(spacing: 12))
                            layout {
                                Text("Nutri-Score").font(AppTypography.bodyEmphasis)
                                if !dynamicTypeSize.isAccessibilitySize { Spacer(minLength: 8) }
                                HStack(spacing: 12) {
                                    if let info = catalog.nutriScoreInfo {
                                        NutriScoreLogo(info: info, width: dynamicTypeSize.isAccessibilitySize ? 88 : 80)
                                    } else {
                                        Text("Ikke tilgjengelig").font(AppTypography.secondary)
                                            .foregroundColor(AppColors.textSecondary)
                                    }
                                    Image(systemName: "chevron.right")
                                    .foregroundColor(AppColors.textSecondary)
                                }
                            }
                            .foregroundColor(AppColors.ink)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("productNutriScoreInfo")
                        .accessibilityHint("Åpner forklaring og kilde")
                        Divider()
                        Button { showProcessingInfo = true } label: {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Bearbeidingsgrad")
                                        .font(AppTypography.bodyEmphasis)
                                    if let presentation = catalog.processingPresentation,
                                       let isUltraProcessed = presentation.isUltraProcessed,
                                       let info = catalog.processingInfo {
                                        Text(info.groupTitle)
                                            .font(AppTypography.secondaryEmphasis)
                                            .foregroundColor(AppColors.ink)
                                            .fixedSize(horizontal: false, vertical: true)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(
                                                isUltraProcessed
                                                    ? AppColors.processingUltraSurface
                                                    : AppColors.processingNonUltraSurface,
                                                in: RoundedRectangle(cornerRadius: 12)
                                            )
                                    } else {
                                        Text("Ikke tilgjengelig")
                                            .font(AppTypography.secondaryEmphasis)
                                            .foregroundColor(AppColors.ink)
                                            .fixedSize(horizontal: false, vertical: true)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(
                                                AppColors.processingUnknownSurface,
                                                in: RoundedRectangle(cornerRadius: 12)
                                            )
                                    }
                                }
                                Spacer(minLength: 8)
                                Image(systemName: "chevron.right")
                                .foregroundColor(AppColors.textSecondary)
                            }
                            .foregroundColor(AppColors.ink)
                            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("productProcessingInfo")
                        .accessibilityHint("Åpner forklaring, ingredienser og kilde")
                    }
                    actions
                }
            }
        }
        .sheet(isPresented: $showNutriScoreInfo) {
            ProductNutriScoreSheet(productName: product.name, info: catalog.nutriScoreInfo,
                                   sourceURL: catalog.processingSourceURL, fetchedAt: product.fetchedAt,
                                   excludedProteinValue: catalog.excludedProteinValue)
        }
        .sheet(isPresented: $showProcessingInfo) {
            if let info = catalog.processingInfo, let presentation = catalog.processingPresentation {
                ProductProcessingInfoSheet(productName: product.name, info: info,
                                           sourceURL: catalog.processingSourceURL,
                                           presentation: presentation, fetchedAt: product.fetchedAt)
            }
        }
    }

    @ViewBuilder private var nutritionSource: some View {
        if preferences.showNutritionSource || product.nutritionSource == .openFoodFacts || product.nutritionSource == .kassalapp {
            let catalog = ProductCatalogPresentation(product: product)
            if product.nutritionSource == .openFoodFacts, let url = catalog.processingSourceURL {
                Link(product.nutritionSource.displayName, destination: url)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.actionText)
                    .frame(minHeight: 44)
            } else {
                Text(product.nutritionSource.displayName)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
    }
}

private struct ProductLogButton: View {
    @ObservedObject var amountModel: AmountSelectionViewModel
    let selectedMealType: String
    let unit: AmountUnit
    let isLogging: Bool
    let onLog: () -> Void

    private var mealTitle: String {
        switch selectedMealType {
        case "frokost": "frokosten"
        case "lunsj": "lunsjen"
        case "middag": "middagen"
        case "snacks": "kveldsmaten"
        default: selectedMealType
        }
    }

    var body: some View {
        let amount = amountModel.amount ?? 0
        let isEnabled = amountModel.isValid && !isLogging
        PrimaryButton(
            title: isLogging ? "Lagrer …" : "Legg til i \(mealTitle) · \(PortionDisplay.number(Double(amount))) \(unit.rawValue)",
            systemImage: "plus.circle.fill",
            action: onLog
        )
        .accessibilityIdentifier("product-log-save")
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1.0 : 0.5)
    }
}


private func per100Energy(_ product: Product) -> String {
    let calories = "\(NutritionDisplay.wholeCalories(product.caloriesPer100g)) kcal"
    guard let energyKj = product.energyKjPer100g, energyKj.isFinite, energyKj >= 0 else { return calories }
    let kilojoules = energyKj.formatted(.number.precision(.fractionLength(0...3)).locale(Locale(identifier: "nb_NO")))
    return "\(calories) / \(kilojoules) kJ"
}

private func per100Grams(_ grams: Float) -> String {
    let value = grams.formatted(.number.precision(.fractionLength(0...3)).locale(Locale(identifier: "nb_NO")))
    return "\(value) g"
}

@ViewBuilder
private func optionalNutritionRow(_ label: String, grams: Float?, indented: Bool = false) -> some View {
    if let grams, (0...100).contains(grams) {
        NutritionRowView(label: label, value: per100Grams(grams), indented: indented)
    }
}

struct NutritionRowView: View {
    let label: String
    let value: String
    var indented = false

    var body: some View {
        HStack {
            Text(label)
                .font(AppTypography.body)
                .foregroundColor(AppColors.textSecondary)
                .padding(.leading, indented ? 8 : 0)
            Spacer()
            Text(value)
                .font(AppTypography.bodyEmphasis)
                .foregroundColor(AppColors.ink)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(AppColors.background)
        .cornerRadius(8)
    }
}

#Preview {
    let mockProduct = Product(
        id: UUID(),
        name: "Test Produkt",
        brand: nil,
        category: nil,
        barcodeEan: "1234567890",
        source: "manual",
        kind: .packaged,
        caloriesPer100g: 200,
        proteinGPer100g: 10,
        carbsGPer100g: 20,
        fatGPer100g: 8,
        sugarGPer100g: nil,
        fiberGPer100g: nil,
        sodiumMgPer100g: nil,
        imageUrl: nil,
        nutritionSource: .user,
        imageSource: .none,
        verificationStatus: .unverified,
        isVerified: false,
        createdAt: Date()
    )

    let appState = AppState()

    ProductDetailView(product: mockProduct, appState: appState, onLogComplete: nil)
        .environmentObject(LogViewModel(repository: DatabaseService()))
        .environmentObject(ProductViewModel(repository: DatabaseService()))
        .environmentObject(AuthViewModel())
        .environmentObject(PreferencesViewModel())
}

/// Presentation only: opening this sheet performs no catalog lookup.
private struct ProductProcessingInfoSheet: View {
    let productName: String
    let info: ProductProcessingInfo
    let sourceURL: URL?
    let presentation: ProductProcessingPresentation
    let fetchedAt: Date?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text(productName)
                        .font(AppTypography.title)
                        .accessibilityAddTraits(.isHeader)
                    CardContainer {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(presentation.status).font(AppTypography.sectionTitle)
                            Text(presentation.explanation)
                                .font(AppTypography.secondary)
                                .foregroundColor(AppColors.textSecondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Hva bygger vurderingen på?")
                            .font(AppTypography.sectionTitle)
                            .accessibilityAddTraits(.isHeader)
                        Text(presentation.basis)
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Ingredienser")
                            .font(AppTypography.sectionTitle)
                            .accessibilityAddTraits(.isHeader)
                        Text(info.ingredients ?? "Ingrediensliste ikke tilgjengelig.")
                        Text("Kontroller emballasjen hvis opplysningene avviker.")
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.textSecondary)
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        DisclosureGroup("Hva betyr NOVA?") {
                            Text("NOVA deler matvarer i fire grupper etter bearbeiding. Klassifiseringen bygger på registrerte produktopplysninger og kan være ufullstendig. NOVA beskriver ikke produktets samlede næringskvalitet.")
                        }
                        Text("Kilde: Open Food Facts")
                            .font(AppTypography.secondary)
                        if let fetchedAt {
                            Text("Sist hentet: \(fetchedAt.formatted(.dateTime.day().month(.abbreviated).year().locale(Locale(identifier: "nb_NO"))))")
                                .font(AppTypography.caption)
                                .foregroundColor(AppColors.textSecondary)
                        }
                        if let sourceURL {
                            Link("Se produktet hos Open Food Facts", destination: sourceURL)
                                .foregroundColor(AppColors.actionText)
                                .frame(minHeight: 44, alignment: .leading)
                        }
                    }
                }
                .font(AppTypography.body)
                .foregroundColor(AppColors.ink)
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(AppColors.background)
            .navigationTitle("Bearbeidingsgrad")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lukk") { dismiss() }
                        .foregroundColor(AppColors.actionText)
                        .accessibilityIdentifier("processing-info-close")
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}

private struct ProductNutriScoreSheet: View {
    let productName: String
    let info: ProductNutriScoreInfo?
    let sourceURL: URL?
    let fetchedAt: Date?
    let excludedProteinValue: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text(productName)
                        .font(AppTypography.title)
                        .accessibilityAddTraits(.isHeader)
                    CardContainer {
                        VStack(alignment: .leading, spacing: 8) {
                            if let info {
                                NutriScoreLogo(info: info, width: 180)
                            } else {
                                Text("Nutri-Score ikke tilgjengelig")
                                    .font(AppTypography.sectionTitle)
                            }
                            Text(info == nil
                                 ? "Open Food Facts har ingen tilgjengelig karakter for dette produktet."
                                 : "Oppgitt av Open Food Facts.")
                                .font(AppTypography.secondary)
                                .foregroundColor(AppColors.textSecondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    if let calculation = info?.calculation {
                        NutriScoreCalculationView(calculation: calculation, excludedProteinValue: excludedProteinValue)
                    } else if info != nil {
                        Text("Vi har ikke detaljer om hvordan denne poengsummen ble beregnet.")
                            .foregroundColor(AppColors.textSecondary)
                    }
                    DisclosureGroup("Om Nutri-Score") {
                    Text("Nutri-Score oppsummerer produktets næringsprofil fra A til E og kan brukes til å sammenligne lignende produkter. Den beskriver ikke bearbeidingsgrad eller hele kostholdet.")
                    }
                    if let info {
                        Text(info.version.map { "Beregningsversjon: \($0)" } ?? "Beregningsversjon ikke oppgitt.")
                            .font(AppTypography.secondary)
                    }
                    Text("Registrerte opplysninger kan være ufullstendige. Karakteren kan avvike fra emballasjen dersom beregningsversjonen er forskjellig.")
                        .foregroundColor(AppColors.textSecondary)
                    if let fetchedAt {
                        Text("Sist hentet: \(fetchedAt.formatted(.dateTime.day().month(.abbreviated).year().locale(Locale(identifier: "nb_NO"))))")
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.textSecondary)
                    }
                    if let sourceURL {
                        Link("Se produktet hos Open Food Facts", destination: sourceURL)
                            .foregroundColor(AppColors.actionText)
                            .frame(minHeight: 44, alignment: .leading)
                    }
                }
                .font(AppTypography.body)
                .foregroundColor(AppColors.ink)
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(AppColors.background)
            .navigationTitle("Nutri-Score")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lukk") { dismiss() }
                        .foregroundColor(AppColors.actionText)
                        .accessibilityIdentifier("nutriscore-info-close")
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}

/// Official vector artwork bundled for offline use; original colors are preserved.
private struct NutriScoreLogo: View {
    let info: ProductNutriScoreInfo
    let width: CGFloat

    var body: some View {
        if let assetName = info.imageAssetName {
            Image(assetName)
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
                .frame(width: width)
                .accessibilityLabel("Nutri-Score \(info.grade)")
                .accessibilityIdentifier("nutriscore-logo")
        } else {
            Text("Nutri-Score \(info.grade)")
                .font(AppTypography.bodyEmphasis)
        }
    }
}

private struct NutriScoreCalculationView: View {
    let calculation: NutriScoreCalculation
    let excludedProteinValue: String?
    @State private var showProteinExplanation = false
    private var presentation: NutriScoreCalculationPresentation {
        NutriScoreCalculationPresentation(calculation: calculation)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(calculation.nutritionBasis.map { "Grunnlag per 100 \($0.amountUnit.rawValue)" } ?? "Beregningsgrunnlag")
                .font(AppTypography.sectionTitle)
            if calculation.preparation == "as_sold" {
                Text("For varen som solgt").font(AppTypography.secondary)
            } else if calculation.preparation == "prepared" {
                Text("For tilberedt vare").font(AppTypography.secondary)
            }
            if calculation.estimated {
                Text("Beregningen inneholder estimerte opplysninger.")
                    .foregroundColor(AppColors.textSecondary)
                    .accessibilityIdentifier("nutriscore-estimated")
            }
            Text("Boksene viser bidrag til Nutri-Score, ikke en daglig anbefaling.")
                .font(AppTypography.caption)
                .foregroundColor(AppColors.textSecondary)
            componentGroup("Plusspoeng", components: calculation.positive,
                           points: calculation.positivePoints, maximum: calculation.positiveMaximum, tint: AppColors.nutritionPositiveContribution)
            componentGroup("Minuspoeng", components: calculation.negative,
                           points: calculation.negativePoints, maximum: calculation.negativeMaximum, tint: AppColors.nutritionNegativeContribution)
            if presentation.incomplete {
                Text("Ikke hele beregningsgrunnlaget kan vises.")
                    .foregroundColor(AppColors.textSecondary)
            }
        }
    }

    private func componentGroup(_ title: String, components: [NutriScoreComponent], points: Int?, maximum: Int?, tint: Color) -> some View {
        let rows = presentation.rows(components)
        return CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                ViewThatFits(in: .horizontal) {
                    HStack {
                        Text(title).font(AppTypography.sectionTitle).fixedSize()
                        Spacer(minLength: 12)
                        if let total = NutriScoreCalculationPresentation.points(points, maximum: maximum) {
                            Text(total).font(AppTypography.secondary).fixedSize()
                        }
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title).font(AppTypography.sectionTitle)
                        if let total = NutriScoreCalculationPresentation.points(points, maximum: maximum) {
                            Text(total).font(AppTypography.secondary)
                        }
                    }
                }
                .accessibilityAddTraits(.isHeader)
                ForEach(rows) { row in
                    Divider()
                    NutriScoreComponentRow(row: row, tint: tint)
                }
                if title == "Plusspoeng", let explanation = presentation.proteinExplanation {
                    Divider()
                    VStack(alignment: .leading, spacing: 4) {
                        ViewThatFits(in: .horizontal) {
                            HStack {
                                Text("Protein").font(AppTypography.bodyEmphasis)
                                Spacer(minLength: 12)
                                if let excludedProteinValue { Text(excludedProteinValue).font(AppTypography.secondary) }
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Protein").font(AppTypography.bodyEmphasis)
                                if let excludedProteinValue { Text(excludedProteinValue).font(AppTypography.secondary) }
                            }
                        }
                        Button { showProteinExplanation = true } label: {
                            HStack(spacing: 8) {
                                Text("Teller ikke med i Nutri-Score")
                                    .font(AppTypography.caption)
                                Image(systemName: "info.circle")
                            }
                            .foregroundColor(AppColors.textSecondary)
                            .frame(minHeight: 44, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("nutriscore-protein-explanation")
                        .accessibilityHint("Forklarer hvorfor protein ikke er medregnet")
                        .alert("Protein i Nutri-Score", isPresented: $showProteinExplanation) {
                            Button("Lukk", role: .cancel) { }
                        } message: { Text(explanation) }
                    }
                }
                if rows.isEmpty, title != "Plusspoeng" || presentation.proteinExplanation == nil {
                    Text("Komponentdetaljer ikke tilgjengelig.")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct NutriScoreComponentRow: View {
    let row: NutriScoreCalculationPresentation.Row
    let tint: Color
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) {
                    Text(row.title).font(AppTypography.bodyEmphasis)
                    Text(row.value).font(AppTypography.secondary)
                }
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text(row.title).font(AppTypography.bodyEmphasis).fixedSize()
                        Spacer(minLength: 0)
                        Text(row.value).font(AppTypography.secondary).fixedSize()
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(row.title).font(AppTypography.bodyEmphasis)
                        Text(row.value).font(AppTypography.secondary)
                    }
                }
            }
            if let segments = row.segments {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 8, maximum: 12), spacing: 3)], alignment: .leading, spacing: 3) {
                    ForEach(0..<segments.count, id: \.self) { index in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(index < segments.filled ? tint : AppColors.separator)
                            .frame(height: 7)
                    }
                }
                .accessibilityHidden(true)
            }
            if let points = row.points {
                Text("\(points) poeng")
                    .font(AppTypography.caption)
                    .foregroundColor(AppColors.textSecondary)
            }
        }
    }
}
