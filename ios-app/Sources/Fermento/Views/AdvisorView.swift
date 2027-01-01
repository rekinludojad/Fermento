import SwiftUI

struct AdvisorMessage: Identifiable, Equatable, Codable {
    var id = UUID()
    var isUser: Bool
    var text: String
}

struct AdvisorView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @StateObject private var advisor = LiveDoughAdvisor()
    @AppStorage("fermento.advisor.transcript") private var persistedTranscript = ""
    @AppStorage("fermento.advisor.transcriptContext") private var persistedTranscriptContext = ""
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
        "Jak ustawić mieszanie na Maxima MSM 50?",
        "Rozpisz kolejność składników dla tej partii",
        "Ciasto klei się w dzieży — co robić?",
        "Czy kulkować już teraz?"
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
                            if messages.isEmpty {
                                emptyState
                                chipsRow
                            }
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
        .toolbar {
            if ownsNavigationTitle {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: startNewChat) {
                        Image(systemName: "square.and.pencil")
                    }
                    .accessibilityLabel("Nowa rozmowa")
                    .disabled(messages.isEmpty && draft.isEmpty)
                }
            }
        }
        .kitchenKeyboard()
        .onAppear {
            advisor.refreshAvailability()
            if selectedBatchID == nil {
                selectedBatchID = initialBatchID ?? store.urgentBatch?.id
            }
            restoreMessagesIfNeeded()
            if let initialQuestion, !didSendInitialQuestion {
                didSendInitialQuestion = true
                Task { await send(initialQuestion) }
            }
        }
        .onChange(of: store.activeBatches.map(\.id)) { _, ids in
            if let selectedBatchID, ids.contains(selectedBatchID) { return }
            self.selectedBatchID = store.urgentBatch?.id
        }
        .onChange(of: selectedBatchID) { oldValue, newValue in
            guard oldValue != nil, oldValue != newValue else { return }
            messages = []
            persistedTranscript = ""
            persistedTranscriptContext = transcriptContextKey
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
        HStack(spacing: 12) {
            Image(systemName: "sparkles")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(theme.accent)
                .frame(width: 44, height: 44)
                .background(theme.card, in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text("Doradca kuchenny")
                    .font(.title2.weight(.semibold))
                    .fontDesign(.serif)
                    .foregroundStyle(theme.text)
                Text(advisor.availability.polishLabel)
                    .font(.caption)
                    .foregroundStyle(theme.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.top, 4)
    }

    private var batchPicker: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("KONTEKST")
                    .font(.caption.weight(.bold))
                    .tracking(1)
                    .foregroundStyle(theme.secondary)
                Text(selectedBatch?.name ?? "Pytania ogólne")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(theme.text)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            if !store.activeBatches.isEmpty {
                Picker("Partia", selection: Binding(
                    get: { selectedBatchID ?? store.urgentBatch?.id },
                    set: { selectedBatchID = $0 }
                )) {
                    ForEach(store.activeBatches) { batch in
                        Text(batch.name).tag(Optional(batch.id))
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .accessibilityHint("Zmiana partii rozpoczyna nową rozmowę, żeby nie pomylić kontekstu.")
            } else {
                Image(systemName: "bubble.left.and.bubble.right")
                    .foregroundStyle(theme.secondary)
            }
        }
        .padding(12)
        .background(theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(theme.cardStroke, lineWidth: 1))
        .disabled(isResponding)
    }

    @ViewBuilder
    private var contextCard: some View {
        if let context = selectedContext {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(context.currentStepTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.accent)
                    Text("\(context.styleName) · \(TimeFormat.percent(context.hydrationPercent)) hydracji · W \(Int(context.flourW.rounded()))")
                        .font(.caption)
                        .foregroundStyle(theme.secondary)
                    if let next = context.nextScheduledAt {
                        Text(TimeFormat.dayClock.string(from: next))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(theme.secondary)
                    }
                }
                Spacer()
                Text("\(Int((context.progress * 100).rounded()))%")
                    .font(.title3.weight(.semibold).monospacedDigit())
                    .foregroundStyle(theme.text)
            }
            .padding(12)
            .background(theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Co dziś robimy z ciastem?")
                .font(.title3.weight(.semibold))
                .foregroundStyle(theme.text)
            Text("Profesjonalna pomoc przy recepturze, Maxima MSM 50, temperaturze, fermentacji i serwisie. Wybierz partię, żeby dołączyć jej recepturę i harmonogram.")
                .font(.subheadline)
                .foregroundStyle(theme.secondary)
        }
        .padding(.vertical, 12)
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
        let conversation = messages.suffix(12).map { message in
            "\(message.isUser ? "Pizzaiolo" : "Doradca"): \(message.text)"
        }.joined(separator: "\n")
        messages.append(AdvisorMessage(isUser: true, text: question))
        let replyID = UUID()
        messages.append(AdvisorMessage(id: replyID, isUser: false, text: "…"))
        persistMessages(messages)
        let context = selectedContext
        do {
            for try await chunk in advisor.streamAnswer(question: question, context: context, conversation: conversation) {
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
        persistMessages(messages)
    }

    private func restoreMessagesIfNeeded() {
        guard persistedTranscriptContext == transcriptContextKey else {
            persistedTranscript = ""
            persistedTranscriptContext = transcriptContextKey
            return
        }
        guard messages.isEmpty,
              let data = persistedTranscript.data(using: .utf8),
              let restored = try? JSONDecoder().decode([AdvisorMessage].self, from: data) else { return }
        messages = restored
        if messages.last?.isUser == false, messages.last?.text == "…" {
            messages.removeLast()
            persistMessages(messages)
        }
    }

    private func persistMessages(_ value: [AdvisorMessage]) {
        persistedTranscriptContext = transcriptContextKey
        guard let data = try? JSONEncoder().encode(Array(value.suffix(60))),
              let transcript = String(data: data, encoding: .utf8) else { return }
        persistedTranscript = transcript
    }

    private var transcriptContextKey: String {
        selectedBatchID?.uuidString ?? "general"
    }

    private func startNewChat() {
        guard !isResponding else { return }
        messages = []
        draft = ""
        persistedTranscript = ""
        persistedTranscriptContext = transcriptContextKey
        Haptics.tap()
    }
}

private struct AdvisorTitleModifier: ViewModifier {
    let enabled: Bool

    func body(content: Content) -> some View {
        if enabled {
            content
                .navigationTitle("Doradca kuchenny")
                .navigationBarTitleDisplayMode(.inline)
        } else {
            content
        }
    }
}
