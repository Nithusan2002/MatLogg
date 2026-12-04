import SwiftUI

struct MealShareView: View {
    @ObservedObject var model: MealShareViewModel
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isCustomizing = false
    @FocusState private var isTitleFocused: Bool

    var body: some View {
        NavigationStack {
            GeometryReader { available in
                ScrollView {
                    VStack(spacing: 16) {
                        if model.isPreparing { ProgressView("Klargjør bilde …") }
                        Picker("Delingsformat", selection: Binding(get: { model.output }, set: { model.selectOutput($0) })) {
                            ForEach(MealShareOutput.allCases) { Text($0.title).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        .accessibilityIdentifier("meal-share-output")
                        .disabled(model.isWorking)
                        if let snapshot = model.snapshot {
                            if model.output == .card {
                                cardPreview(snapshot, availableHeight: available.size.height)
                            } else {
                                stickerPreview(snapshot)
                            }
                        }
                        if !model.logRows.isEmpty {
                            DisclosureGroup("Velg matvarer (\(model.selectedLogIDs.count) av \(model.logRows.count))") {
                                VStack(spacing: 8) {
                                    ForEach(model.logRows) { row in
                                        Toggle(isOn: Binding(get: { model.selectedLogIDs.contains(row.id) },
                                                             set: { _ in model.toggleLog(row.id) })) {
                                            VStack(alignment: .leading) {
                                                Text(row.title).font(AppTypography.body)
                                                Text(row.amount).font(AppTypography.caption).foregroundStyle(AppColors.textSecondary)
                                            }
                                        }
                                        .frame(minHeight: 44)
                                        .accessibilityIdentifier("meal-share-log-\(row.id)")
                                    }
                                }.padding(.top, 8)
                            }
                            .accessibilityIdentifier("meal-share-log-selection")
                            .disabled(model.isWorking)
                        }
                        VStack(spacing: 0) {
                            Button {
                                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                                    isCustomizing.toggle()
                                }
                            } label: {
                                HStack {
                                    Text("Tilpass innhold").font(AppTypography.bodyEmphasis)
                                    Spacer()
                                    Text("\(model.content.selectedCount) av 5")
                                        .font(AppTypography.caption).foregroundStyle(AppColors.textSecondary)
                                    Image(systemName: isCustomizing ? "chevron.up" : "chevron.down")
                                        .font(AppTypography.captionEmphasis)
                                }
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityValue(isCustomizing ? "Utvidet" : "Skjult")
                            .accessibilityIdentifier("meal-share-customize")
                            if isCustomizing {
                                VStack(spacing: 12) {
                                    TextField("Tittel (valgfritt)", text: Binding(get: { model.title }, set: { model.setTitle($0) }))
                                        .textFieldStyle(.roundedBorder)
                                        .focused($isTitleFocused)
                                        .submitLabel(.done)
                                        .accessibilityIdentifier("meal-share-title")
                                    Text("Tittelen endrer bare delingen.").font(AppTypography.caption)
                                    contentToggle("Kalorier", keyPath: \.calories, id: "calories")
                                    contentToggle("Protein", keyPath: \.protein, id: "protein")
                                    contentToggle("Karbohydrater", keyPath: \.carbs, id: "carbs")
                                    contentToggle("Fett", keyPath: \.fat, id: "fat")
                                    contentToggle("Spor Mat-logo", keyPath: \.logo, id: "logo")
                                    Text("Bare forhåndsvisningen deles. Mål, vekt og dagsbudsjett følger ikke med.")
                                        .font(AppTypography.caption)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }.padding(.top, 12)
                            }
                        }
                        .tint(AppColors.action)
                        .disabled(model.isWorking)
                        if let warning = model.photoWarning { Text(warning).font(AppTypography.caption) }
                        if let error = model.errorMessage { ErrorMessageView(error) }
                    }.padding(16).padding(.bottom, 24)
                }
                .accessibilityIdentifier("meal-share-scroll")
                .background(AppColors.background)
            }
            .navigationTitle("Del måltid")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Lukk") { dismiss() }.accessibilityIdentifier("meal-share-close")
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Ferdig") { isTitleFocused = false }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 12) {
                let layout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
                layout {
                    Button {
                        Task { await model.saveToPhotos() }
                    } label: {
                        Text(model.isSaving ? "Lagrer …" : "Lagre bilde")
                            .font(AppTypography.bodyEmphasis)
                            .foregroundStyle(AppColors.ink)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .background(AppColors.surface, in: Capsule())
                            .overlay(Capsule().stroke(AppColors.controlBorder, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("meal-share-save")
                    PrimaryButton(title: model.isExporting ? "Lager bilde …" : (model.output == .card ? "Del kortet" : "Del klistremerket")) {
                        Task { await model.export() }
                    }
                    .accessibilityIdentifier("meal-share-export")
                }
                .disabled(!model.canExport || model.isPreparing || model.isWorking)
                .padding(16).background(AppColors.background)
            }
        }
        .sheet(item: $model.sharedImage) { item in
            ShareSheet(activityItems: [MealSharePNGItem(data: item.pngData)], onCompletion: { model.sharedImage = nil })
                .accessibilityIdentifier("meal-share-system-sheet")
        }
        .alert("Lagre bilde", isPresented: Binding(
            get: { model.saveNotice != nil },
            set: { if !$0 { model.saveNotice = nil } })) {
                Button("OK", role: .cancel) { model.saveNotice = nil }
            } message: {
                Text(model.saveNotice ?? "")
            }
        .onChange(of: model.snapshot == nil) { _, empty in
            if empty && model.logRows.isEmpty && model.errorMessage == nil { dismiss() }
        }
    }

    private func cardPreview(_ snapshot: MealShareSnapshot, availableHeight: CGFloat) -> some View {
        VStack(spacing: 16) {
            Picker("Bildeformat", selection: Binding(get: { model.format }, set: { model.selectFormat($0) })) {
                ForEach(MealShareFormat.allCases) { format in
                    Text(format.title).tag(format)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityLabel("Bildeformat")
            .accessibilityIdentifier("meal-share-format")
            .disabled(model.isWorking)
            TabView(selection: Binding(get: { model.style }, set: { model.select($0) })) {
                ForEach(MealShareStyle.allCases) { style in
                    GeometryReader { geometry in
                        let width = min(geometry.size.width - 24, (geometry.size.height - 16) * model.format.aspectRatio)
                        MealShareCardView(snapshot: snapshot, style: style, photo: model.photo, content: model.content, format: model.format)
                            .scaleEffect(width / 360)
                            .frame(width: width, height: width / model.format.aspectRatio)
                            .overlay(Rectangle().stroke(AppColors.controlBorder.opacity(0.5), lineWidth: 1))
                            .shadow(color: AppColors.deepInk.opacity(0.12), radius: 6, y: 3)
                            .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
                    }
                    .padding(.horizontal, 8)
                    .tag(style)
                    .accessibilityLabel("\(style.title) måltidskort")
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: dynamicTypeSize.isAccessibilitySize
                ? min(260, max(160, availableHeight * 0.45))
                : min(500, max(200, availableHeight - 340)))
            .disabled(model.isWorking)
            let layout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
            layout {
                ForEach(MealShareStyle.allCases) { style in
                    Button {
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) { model.select(style) }
                    } label: {
                        let contentLayout = dynamicTypeSize.isAccessibilitySize
                            ? AnyLayout(HStackLayout(spacing: 16)) : AnyLayout(VStackLayout(spacing: 8))
                        contentLayout {
                            MealShareCardView(snapshot: snapshot, style: style, photo: model.photo, content: model.content, format: model.format)
                                .scaleEffect(96 / model.format.canvasSize.height)
                                .frame(width: 96 * model.format.aspectRatio, height: 96)
                                .accessibilityHidden(true)
                            Label(style.title, systemImage: model.style == style ? "checkmark.circle.fill" : "circle")
                                .font(AppTypography.captionEmphasis)
                                .frame(maxWidth: .infinity, alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .center)
                        }.frame(maxWidth: .infinity, minHeight: 44).padding(12)
                            .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(model.style == style ? AppColors.action : AppColors.separator, lineWidth: 2))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(style.title)
                    .accessibilityAddTraits(model.style == style ? .isSelected : [])
                    .accessibilityIdentifier("meal-share-style-\(style.rawValue)")
                    .disabled(model.isWorking)
                }
            }
            if model.style == .photo && model.photo == nil && model.logRows.isEmpty {
                Text("Legg til et måltidsbilde for fotobakgrunn.").font(AppTypography.caption)
            }
        }
    }

    private func stickerPreview(_ snapshot: MealShareSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("Tekstfarge", selection: Binding(get: { model.stickerTone }, set: { model.selectStickerTone($0) })) {
                ForEach(MealShareStickerTone.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("meal-share-sticker-tone")
            ViewThatFits(in: .horizontal) {
                MealShareStickerView(snapshot: snapshot, tone: model.stickerTone, content: model.content)
                MealShareStickerView(snapshot: snapshot, tone: model.stickerTone, content: model.content)
                    .scaleEffect(0.75).frame(width: 270)
            }
            .frame(maxWidth: .infinity)
            .background {
                HStack(spacing: 0) {
                    Color.white
                    AppColors.deepInk
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .accessibilityHint("Vises mot lys og mørk bakgrunn. Eksportert bilde er gjennomsiktig.")
            Text("Bakgrunnen er gjennomsiktig i det eksporterte PNG-bildet. Legg bildet over foto eller video i en app som støtter bildeoverlegg.")
                .font(AppTypography.caption)
        }
        .disabled(model.isWorking)
    }

    private func contentToggle(_ title: String, keyPath: WritableKeyPath<MealShareContent, Bool>, id: String) -> some View {
        Toggle(title, isOn: Binding(
            get: { model.content[keyPath: keyPath] },
            set: { enabled in
                var content = model.content
                content[keyPath: keyPath] = enabled
                model.setContent(content)
            }))
            .font(AppTypography.body)
            .frame(minHeight: 44)
            .accessibilityIdentifier("meal-share-include-\(id)")
    }
}
