import SwiftUI

struct AdvisorMessage: Identifiable, Equatable {
    var id = UUID()
    var isUser: Bool
    var text: String
}

struct AdvisorView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @StateObject private var advisor = LiveDoughAdvisor()
    @State private var selectedBatchID: UUID?
    @State private var draft = ""
    @State private var messages: [AdvisorMessage] = []
    @State private var isResponding = false
    var initialBatchID: UUID? = nil
    var embedsNavigation: Bool = true
    var ownsNavigationTitle: Bool = true
    var initialQuestion: String? = nil
    @State private var didSendInitialQuestion = false

    private let chips = [
        "Jak zrobić rinfresco Lievito Madre?",
        "85 kulek — jak podzielić na wsady?",
        "Ciasto klei się w dzieży — co robić?",
        "Większe ranty w piecu 450/350°C",
        "Kulki przefermentowały — jak uratować?",
        "Ciasto za szybko rośnie",
        "Kiedy dać do lodówki?",
        "Czy już kulkować?"
    ]

    var body: some View {
        if embedsNavigation {
            NavigationStack { advisorBody }
        } else {
            advisorBody
        }
    }

    private var advisorBody: some View {
        ZStack {
            ScreenBackground()
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            header
                            batchPicker
                            contextCard
                            chipsRow
                            ForEach(messages) { message in
                                bubble(message)
                                    .id(message.id)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 12)
                        .padding(.bottom, 20)
                    }
                    .dismissesKeyboardInteractively()
                    .onChange(of: messages.count) { _, _ in
                        if let last = messages.last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                }
                composer
            }
        }
        .modifier(AdvisorTitleModifier(enabled: ownsNavigationTitle))
        .kitchenKeyboard()
        .onAppear {
            advisor.refreshAvailability()
            if selectedBatchID == nil {
                selectedBatchID = initialBatchID ?? store.urgentBatch?.id
            }
            if let initialQuestion, !didSendInitialQuestion {
                didSendInitialQuestion = true
                Task { await send(initialQuestion) }
            }
        }
        .onChange(of: store.activeBatches.map(\.id)) { _, ids in
            if let selectedBatchID, ids.contains(selectedBatchID) { return }
            self.selectedBatchID = store.urgentBatch?.id
        }
    }

    private var selectedBatch: DoughBatch? {
        if let selectedBatchID {
            return store.batch(id: selectedBatchID)
        }
        return store.urgentBatch
    }

    private var selectedContext: AdvisorBatchContext? {
        selectedBatch.map { AdvisorContextBuilder.context(for: $0) }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Doradca na żywo")
                .font(embedsNavigation ? .largeTitle.weight(.semibold) : .title2.weight(.semibold))
                .fontDesign(.serif)
                .foregroundStyle(theme.text)
            Text(advisor.availability.polishLabel)
                .font(.subheadline)
                .foregroundStyle(theme.secondary)
        }
    }

    private var batchPicker: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionLabel(text: "Partia w kontekście")
                if store.activeBatches.isEmpty {
                    Text("Brak aktywnych partii. Możesz pytać ogólnie albo uruchomić ciasto w Kreatorze.")
                        .font(.subheadline)
                        .foregroundStyle(theme.secondary)
                } else {
                    Picker("Partia", selection: Binding(
                        get: { selectedBatchID ?? store.urgentBatch?.id },
                        set: { selectedBatchID = $0 }
                    )) {
                        ForEach(store.activeBatches) { batch in
                            Text(batch.name).tag(Optional(batch.id))
                        }
                    }
                    .pickerStyle(.menu)
                }
            }
        }
    }

    @ViewBuilder
    private var contextCard: some View {
        if let context = selectedContext {
            ArtisanCard {
                VStack(alignment: .leading, spacing: 8) {
                    SectionLabel(text: "Dołączony kontekst")
                    Text(context.doughName)
                        .font(.headline)
                        .foregroundStyle(theme.text)
                    Text("\(context.styleName) · hydracja \(TimeFormat.percent(context.hydrationPercent)) · W \(Int(context.flourW.rounded()))")
                        .font(.subheadline)
                        .foregroundStyle(theme.secondary)
                    Text(context.currentStepTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.accent)
                    if let next = context.nextScheduledAt {
                        Text(TimeFormat.dayClock.string(from: next) + " · postęp \(Int((context.progress * 100).rounded()))%")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(theme.secondary)
                    }
                }
            }
        }
    }

    private var chipsRow: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 156), spacing: 8)], alignment: .leading, spacing: 8) {
            ForEach(chips, id: \.self) { chip in
                Button {
                    Task { await send(chip) }
                } label: {
                    Text(chip)
                        .font(.subheadline.weight(.semibold))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                        .background(theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(theme.cardStroke, lineWidth: 1)
                        )
                        .foregroundStyle(theme.text)
                }
                .buttonStyle(.plain)
                .disabled(isResponding)
            }
        }
    }

    private func bubble(_ message: AdvisorMessage) -> some View {
        HStack {
            if message.isUser { Spacer(minLength: 40) }
            Text(message.text)
                .font(.body)
                .foregroundStyle(message.isUser ? .white : theme.text)
                .padding(14)
                .background(
                    message.isUser ? theme.accent : theme.card,
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )
            if !message.isUser { Spacer(minLength: 40) }
        }
    }

    private var composer: some View {
        HStack(spacing: 10) {
            TextField("Zapytaj o ciasto…", text: $draft, axis: .vertical)
                .textFieldStyle(.plain)
                .padding(12)
                .background(theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            Button {
                let text = draft
                draft = ""
                KeyboardDismiss.resign()
                Task { await send(text) }
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(theme.accent)
            }
            .disabled(isResponding || draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .accessibilityLabel("Wyślij pytanie")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(theme.background.opacity(0.96))
    }

    private func send(_ raw: String) async {
        let question = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !isResponding else { return }
        KeyboardDismiss.resign()
        isResponding = true
        messages.append(AdvisorMessage(isUser: true, text: question))
        let replyID = UUID()
        messages.append(AdvisorMessage(id: replyID, isUser: false, text: "…"))
        let context = selectedContext
        do {
            for try await chunk in advisor.streamAnswer(question: question, context: context) {
                if let index = messages.firstIndex(where: { $0.id == replyID }) {
                    messages[index].text = chunk
                }
            }
        } catch {
            if let index = messages.firstIndex(where: { $0.id == replyID }) {
                messages[index].text = FallbackDoughAdvisor.answer(question: question, context: context)
            }
        }
        isResponding = false
    }
}

private struct AdvisorTitleModifier: ViewModifier {
    let enabled: Bool

    func body(content: Content) -> some View {
        if enabled {
            content
                .navigationTitle("Doradca")
                .navigationBarTitleDisplayMode(.inline)
        } else {
            content
        }
    }
}
