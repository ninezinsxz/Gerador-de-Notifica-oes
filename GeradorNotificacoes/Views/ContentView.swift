import PhotosUI
import SwiftUI
import UIKit

struct ContentView: View {
    @EnvironmentObject private var model: AppModel
    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case title
        case subtitle
        case message
        case quantity
        case customInterval
        case previewTitle
        case previewMessage
        case customPreviewGap
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    AppIconPickerView(
                        activeIcon: model.activeIcon,
                        isChangingIcon: model.isChangingIcon,
                        feedback: model.iconFeedback,
                        onSelect: { option in
                            Task { await model.selectIcon(option) }
                        }
                    )

                    PermissionBannerView(
                        status: model.scheduler.authorizationStatus,
                        onRequest: {
                            Task { await model.requestPermission() }
                        },
                        onOpenSettings: model.openSystemSettings
                    )

                    displayModeSection
                    attachmentToggleSection
                    if model.showsGalleryPicker {
                        imageSection
                    }
                    contentSection
                    timingSection
                    quantitySection
                    previewSection
                    previewCards
                    queueSection
                    actionButtons
                    limitNote
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Gerador de Notificações")
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("OK") { focusedField = nil }
                }
            }
            .alert("Atenção", isPresented: alertBinding) {
                Button("OK", role: .cancel) { model.alertMessage = nil }
            } message: {
                Text(model.alertMessage ?? "")
            }
            .onChange(of: model.selectedPhotoItem) { _ in
                Task { await model.loadSelectedPhoto() }
            }
        }
    }

    private var alertBinding: Binding<Bool> {
        Binding(
            get: { model.alertMessage != nil },
            set: { if !$0 { model.alertMessage = nil } }
        )
    }

    private var imageSection: some View {
        SectionCard(title: "Imagem da notificação", systemImage: "photo.on.rectangle") {
            HStack(spacing: 14) {
                Group {
                    if let image = model.selectedImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                    } else {
                        ZStack {
                            Color(.tertiarySystemFill)
                            Image(systemName: "photo")
                                .font(.title)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .frame(width: 84, height: 84)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                VStack(alignment: .leading, spacing: 10) {
                    PhotosPicker(selection: $model.selectedPhotoItem, matching: .images, photoLibrary: .shared()) {
                        Text(model.selectedImage == nil ? "Escolher da galeria" : "Trocar foto")
                            .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.borderedProminent)

                    if model.selectedImage != nil {
                        Button("Remover imagem", role: .destructive) {
                            model.clearImage()
                        }
                        .font(.subheadline)
                    } else {
                        Text("A foto da galeria só é usada no avatar de comunicação ou na imagem anexa à direita.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
            }

            Text("Em sideload gratuito, o iPhone usa só o ícone do app à esquerda. Troque esse ícone no seletor acima ou substitua os PNGs em IconesPersonalizados e gere um IPA novo. Sideloadly e ESign também podem trocar o ícone na hora de instalar.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var attachmentToggleSection: some View {
        SectionCard(title: "Imagem à direita", systemImage: "photo") {
            Toggle("Mostrar imagem anexa à direita", isOn: $model.showRightAttachment)
                .font(.subheadline.weight(.semibold))
            Text("Desligado por padrão. Quando ligado, a foto da galeria aparece como miniatura no lado direito do banner.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var displayModeSection: some View {
        SectionCard(title: "Modo de exibição", systemImage: "rectangle.stack") {
            ForEach(DisplayMode.allCases) { mode in
                Button {
                    model.displayMode = mode
                } label: {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: model.displayMode == mode ? "largecircle.fill.circle" : "circle")
                            .foregroundStyle(model.displayMode == mode ? Color.accentColor : Color.secondary)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(mode.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text(mode.detail)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.leading)
                        }
                        Spacer()
                    }
                    .padding(12)
                    .background(
                        model.displayMode == mode ? Color.accentColor.opacity(0.10) : Color(.tertiarySystemFill),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var contentSection: some View {
        SectionCard(title: "Conteúdo", systemImage: "text.alignleft") {
            labeledField("Remetente / Título", text: $model.senderTitle, field: .title)
            labeledField("Subtítulo (opcional)", text: $model.subtitle, field: .subtitle)

            VStack(alignment: .leading, spacing: 6) {
                Text("Mensagem")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                TextEditor(text: $model.message)
                    .focused($focusedField, equals: .message)
                    .frame(minHeight: 96)
                    .padding(8)
                    .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }

    private var timingSection: some View {
        SectionCard(title: "Atraso inicial", systemImage: "timer") {
            Text("Use o atraso para bloquear a tela e receber o aviso na tela bloqueada.")
                .font(.caption)
                .foregroundStyle(.secondary)
            chipRow(InitialDelay.allCases, selected: model.initialDelay, label: { $0.label }) { delay in
                model.initialDelay = delay
            }
        }
    }

    private var quantitySection: some View {
        SectionCard(title: "Quantidade e intervalo", systemImage: "square.stack.3d.up") {
            VStack(alignment: .leading, spacing: 6) {
                Text("Quantidade livre")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                TextField("Ex.: 100", text: $model.quantityText)
                    .keyboardType(.numberPad)
                    .focused($focusedField, equals: .quantity)
                    .padding(12)
                    .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            chipRow([1, 5, 10, 20, 50], selected: Int(model.quantityText), label: { "\($0)" }) { value in
                model.quantityText = "\(value)"
            }

            Text("Intervalo entre notificações")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            chipRow(IntervalOption.allCases, selected: model.intervalOption, label: { $0.label }) { option in
                model.intervalOption = option
            }

            if model.intervalOption == .custom {
                TextField("Segundos personalizados", text: $model.customIntervalText)
                    .keyboardType(.numberPad)
                    .focused($focusedField, equals: .customInterval)
                    .padding(12)
                    .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }

    private var previewSection: some View {
        SectionCard(title: "Notificação prévia", systemImage: "bell.badge.fill") {
            Toggle("Enviar notificação antes (prévia)", isOn: $model.previewEnabled)
                .font(.subheadline.weight(.semibold))

            if model.previewEnabled {
                Text("Útil para enviar Pix gerado ou Boleto gerado antes de Venda aprovada. Cada par usa 2 vagas das 64 pendentes.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                chipRow(PreviewPreset.allCases, selected: model.previewPreset, label: { $0.label }) { preset in
                    model.applyPreviewPreset(preset)
                }

                labeledField("Título da prévia", text: $model.previewTitle, field: .previewTitle)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Mensagem da prévia")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    TextEditor(text: $model.previewMessage)
                        .focused($focusedField, equals: .previewMessage)
                        .frame(minHeight: 80)
                        .padding(8)
                        .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                Text("Intervalo entre a prévia e a notificação principal")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                chipRow(PreviewGapOption.allCases, selected: model.previewGapOption, label: { $0.label }) { option in
                    model.previewGapOption = option
                }

                if model.previewGapOption == .custom {
                    TextField("Segundos personalizados", text: $model.customPreviewGapText)
                        .keyboardType(.numberPad)
                        .focused($focusedField, equals: .customPreviewGap)
                        .padding(12)
                        .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
    }

    private var previewCards: some View {
        SectionCard(title: "Pré-visualização", systemImage: "eye") {
            if model.previewEnabled, let preview = model.makePreviewPlan() {
                NotificationPreviewCard(
                    heading: "1º aviso",
                    title: preview.firstTitle,
                    subtitle: model.subtitle,
                    message: preview.firstBody,
                    galleryImage: model.selectedImage,
                    appIconAssetName: model.activeIcon.previewAssetName,
                    displayMode: model.displayMode,
                    showRightAttachment: model.showRightAttachment
                )
                NotificationPreviewCard(
                    heading: "2º aviso",
                    title: preview.secondTitle,
                    subtitle: model.subtitle,
                    message: preview.secondBody,
                    galleryImage: model.selectedImage,
                    appIconAssetName: model.activeIcon.previewAssetName,
                    displayMode: model.displayMode,
                    showRightAttachment: model.showRightAttachment
                )
            } else {
                NotificationPreviewCard(
                    heading: "Aviso principal",
                    title: model.senderTitle,
                    subtitle: model.subtitle,
                    message: model.message,
                    galleryImage: model.selectedImage,
                    appIconAssetName: model.activeIcon.previewAssetName,
                    displayMode: model.displayMode,
                    showRightAttachment: model.showRightAttachment
                )
            }
        }
    }

    private var queueSection: some View {
        SectionCard(title: "Fila e limite do iOS", systemImage: "list.bullet.rectangle") {
            HStack(spacing: 12) {
                counterTile(title: "Pendentes", value: "\(model.scheduler.pendingCount)/\(NotificationScheduler.pendingLimit)")
                counterTile(title: "Na fila", value: "\(model.scheduler.queuedCount)")
                counterTile(title: "Vagas livres", value: "\(model.scheduler.availableSlots)")
            }

            Text("O iPhone aceita no máximo 64 notificações pendentes por app. O gerador agenda o que couber agora e completa o restante automaticamente enquanto o app estiver aberto.")
                .font(.caption)
                .foregroundStyle(.secondary)

            if model.previewEnabled {
                Text("Com a prévia ligada, cada par ocupa 2 vagas. Um lote imediato comporta até 32 pares.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var actionButtons: some View {
        VStack(spacing: 10) {
            Button {
                focusedField = nil
                Task { await model.sendBatch() }
            } label: {
                Label(model.isWorking ? "Agendando..." : "Enviar notificações", systemImage: "paperplane.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .disabled(model.isWorking)

            HStack(spacing: 10) {
                Button {
                    focusedField = nil
                    Task { await model.scheduleNextBatch() }
                } label: {
                    Text("Agendar próximo lote")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(model.isWorking)

                Button(role: .destructive) {
                    Task { await model.cancelPending() }
                } label: {
                    Text("Cancelar pendentes")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private var limitNote: some View {
        Text("Dica: mantenha o app aberto para repor a fila depois que as primeiras notificações forem entregues. Se o iPhone suspender o app, reabra-o para continuar o lote.")
            .font(.footnote)
            .foregroundStyle(.secondary)
            .padding(.bottom, 24)
    }

    private func labeledField(_ title: String, text: Binding<String>, field: Field) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            TextField(title, text: text)
                .focused($focusedField, equals: field)
                .padding(12)
                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private func counterTile(title: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3.weight(.bold))
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func chipRow<Item>(
        _ items: [Item],
        selected: Item?,
        label: @escaping (Item) -> String,
        action: @escaping (Item) -> Void
    ) -> some View where Item: Equatable {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    ChipButton(title: label(item), selected: selected == item) {
                        action(item)
                    }
                }
            }
        }
    }
}
