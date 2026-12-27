import SwiftUI
import Combine
import AVFoundation
import UIKit

struct HandsFreeKitchenView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    let batchID: UUID
    @State private var now = Date()
    @State private var speakEnabled = true
    @State private var viewingIndex: Int?
    @State private var checkedIDs: Set<String> = []
    @State private var timerRunning = false
    @State private var remaining: TimeInterval = 10 * 60
    @State private var timerAnchor: Date?
    private let speaker = KitchenSpeaker()
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let batch = store.batch(id: batchID) {
                let steps = batch.steps
                let index = viewingIndex ?? currentIndex(in: batch)
                if steps.indices.contains(index) {
                    kitchenBody(batch: batch, steps: steps, index: index)
                } else {
                    emptyState
                }
            } else {
                emptyState
            }
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            speaker.stop()
        }
        .onReceive(ticker) { date in
            now = date
            tickTimer(date)
        }
        .statusBarHidden(true)
    }

    private func kitchenBody(batch: DoughBatch, steps: [GuideStep], index: Int) -> some View {
        let step = steps[index]
        let guide = StepGuideBuilder.guide(for: step, recipe: batch.recipe)
        return VStack(alignment: .leading, spacing: 16) {
            HStack {
                Button("Zamknij") { dismiss() }
                    .font(.headline)
                    .foregroundStyle(.white.opacity(0.8))
                Spacer()
                Toggle("Głos", isOn: $speakEnabled)
                    .labelsHidden()
                    .tint(Palette.terracotta)
                Text("Głos")
                    .foregroundStyle(.white.opacity(0.8))
            }

            Text("Krok \(index + 1) z \(steps.count) · \(step.title)")
                .font(.system(size: 32, weight: .semibold, design: .serif))
                .foregroundStyle(.white)
                .minimumScaleFactor(0.6)

            timerCard

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if !guide.ingredients.isEmpty {
                        Text("ODWAŻ I ODZNACZ")
                            .font(.caption.weight(.bold))
                            .tracking(1.4)
                            .foregroundStyle(Palette.wheat)
                        ForEach(guide.ingredients) { item in
                            Button {
                                checkedIDs = KitchenChecklistStore.toggle(item.id, batchID: batch.id, stepID: step.id)
                                Haptics.tap()
                            } label: {
                                HStack {
                                    Image(systemName: checkedIDs.contains(item.id) ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(checkedIDs.contains(item.id) ? Palette.terracotta : .white.opacity(0.7))
                                    Text(item.name)
                                        .strikethrough(checkedIDs.contains(item.id))
                                    Spacer()
                                    Text(item.id == "balls" ? "\(Int(item.grams))" : TimeFormat.grams(item.grams))
                                        .font(.title3.monospacedDigit().weight(.semibold))
                                }
                                .foregroundStyle(.white)
                                .padding(.vertical, 8)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    ForEach(Array(guide.microSteps.enumerated()), id: \.offset) { offset, line in
                        Text("\(offset + 1). \(line)")
                            .font(.title3)
                            .foregroundStyle(.white.opacity(0.92))
                    }

                    if !guide.readySigns.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Po czym poznać, że gotowe?")
                                .font(.headline)
                                .foregroundStyle(Palette.wheat)
                            ForEach(guide.readySigns, id: \.self) { sign in
                                Text("• \(sign)")
                                    .foregroundStyle(.white)
                            }
                        }
                        .padding(14)
                        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }
            }

            HStack(spacing: 10) {
                Button("Poprzedni") {
                    viewingIndex = max(index - 1, 0)
                    loadStep(batch: batch, step: steps[max(index - 1, 0)])
                    Haptics.tap()
                }
                .disabled(index == 0)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                Button("Następny krok") {
                    if index == currentIndex(in: batch), let current = batch.currentStep {
                        store.completeStep(batchID: batch.id, stepID: current.id)
                    }
                    let next = min(index + 1, steps.count - 1)
                    viewingIndex = next
                    if let updated = store.batch(id: batch.id), updated.steps.indices.contains(next) {
                        loadStep(batch: updated, step: updated.steps[next])
                    }
                    Haptics.confirm()
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Palette.terracotta, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
            .font(.headline)
            .foregroundStyle(.white)

            Button("Zapytaj Doradcę") {
                store.openAdvisor(batchID: batch.id, prompt: guide.advisorPrompt)
                dismiss()
                Haptics.tap()
            }
            .font(.headline)
            .foregroundStyle(Palette.wheat)
            .frame(maxWidth: .infinity)
        }
        .padding(22)
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            viewingIndex = currentIndex(in: batch)
            loadStep(batch: batch, step: step)
            speak(batch: batch, step: step, guide: guide)
        }
        .onChange(of: step.id) { _, _ in
            loadStep(batch: batch, step: step)
        }
    }

    private var timerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(clock(remaining))
                .font(.system(size: 56, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(Palette.terracotta)
            HStack(spacing: 10) {
                Button(timerRunning ? "Pauza" : "Start") {
                    if timerRunning {
                        timerRunning = false
                        timerAnchor = nil
                    } else {
                        timerRunning = true
                        timerAnchor = Date()
                    }
                    Haptics.tap()
                }
                Button("+5 min") {
                    remaining += 5 * 60
                    Haptics.tap()
                }
            }
            .font(.headline)
            .foregroundStyle(.white)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Text("Brak kolejnego kroku")
                .font(.largeTitle.weight(.semibold))
                .foregroundStyle(.white)
            Button("Zamknij") { dismiss() }
                .foregroundStyle(Palette.wheat)
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
    }

    private func currentIndex(in batch: DoughBatch) -> Int {
        batch.steps.firstIndex(where: { !$0.isComplete }) ?? max(batch.steps.count - 1, 0)
    }

    private func loadStep(batch: DoughBatch, step: GuideStep) {
        checkedIDs = KitchenChecklistStore.checkedIDs(batchID: batch.id, stepID: step.id)
        remaining = 10 * 60
        timerRunning = false
        timerAnchor = nil
    }

    private func tickTimer(_ date: Date) {
        guard timerRunning, let timerAnchor else { return }
        remaining = max(remaining - date.timeIntervalSince(timerAnchor), 0)
        self.timerAnchor = date
        if remaining == 0 {
            timerRunning = false
            Haptics.confirm()
        }
    }

    private func clock(_ interval: TimeInterval) -> String {
        let total = max(Int(interval.rounded()), 0)
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    private func speak(batch: DoughBatch, step: GuideStep, guide: StepGuide) {
        guard speakEnabled else { return }
        speaker.speak("\(batch.name). \(step.title). \(guide.microSteps.joined(separator: " "))")
    }
}

final class KitchenSpeaker {
    private let synthesizer = AVSpeechSynthesizer()

    func speak(_ text: String) {
        stop()
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "pl-PL")
        utterance.rate = 0.47
        synthesizer.speak(utterance)
    }

    func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }
}
