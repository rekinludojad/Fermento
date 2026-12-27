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
    @State private var dragOffset: CGFloat = 0
    private let speaker = KitchenSpeaker()
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let batch = store.batch(id: batchID), let step = batch.currentStep {
                VStack(alignment: .leading, spacing: 22) {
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

                    Text(batch.name.uppercased())
                        .font(.caption.weight(.bold))
                        .tracking(1.6)
                        .foregroundStyle(Palette.wheat)

                    Text(step.title)
                        .font(.system(size: 40, weight: .semibold, design: .serif))
                        .foregroundStyle(.white)
                        .minimumScaleFactor(0.6)

                    Text(TimeFormat.clock.string(from: step.scheduledAt))
                        .font(.system(size: 72, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(Palette.terracotta)

                    Text(TimeFormat.countdown(to: step.scheduledAt, now: now))
                        .font(.title.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.white)

                    let guide = StepGuideBuilder.guide(for: step, recipe: batch.recipe)
                    VStack(alignment: .leading, spacing: 10) {
                        if !guide.ingredients.isEmpty {
                            Text("TERAZ DODAJ")
                                .font(.caption.weight(.bold))
                                .tracking(1.4)
                                .foregroundStyle(Palette.wheat)
                            ForEach(guide.ingredients) { item in
                                HStack {
                                    Text(item.name)
                                    Spacer()
                                    Text(item.id == "balls" ? "\(Int(item.grams))" : TimeFormat.grams(item.grams))
                                        .font(.title2.monospacedDigit().weight(.semibold))
                                }
                                .foregroundStyle(.white)
                            }
                        }
                        if let waterC = guide.waterC {
                            Text("Woda \(PolishFormat.celsius(waterC))")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(.white)
                        }
                        ForEach(Array(guide.microSteps.prefix(4).enumerated()), id: \.offset) { index, line in
                            Text("\(index + 1). \(line)")
                                .font(.title3)
                                .foregroundStyle(.white.opacity(0.9))
                        }
                    }

                    Spacer()

                    Text("Gotowe — następny krok")
                        .font(.title2.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 28)
                        .background(Palette.terracotta, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                        .foregroundStyle(.white)
                        .offset(x: dragOffset)
                        .gesture(
                            DragGesture()
                                .onChanged { dragOffset = max($0.translation.width, 0) }
                                .onEnded { value in
                                    if value.translation.width > 80 {
                                        complete(batch: batch, step: step)
                                    }
                                    dragOffset = 0
                                }
                        )
                        .onTapGesture {
                            complete(batch: batch, step: step)
                        }
                }
                .padding(24)
                .onAppear {
                    UIApplication.shared.isIdleTimerDisabled = true
                    speak(batch: batch, step: step)
                }
                .onChange(of: step.id) { _, _ in
                    speak(batch: batch, step: step)
                }
            } else {
                VStack(spacing: 16) {
                    Text("Brak kolejnego kroku")
                        .font(.largeTitle.weight(.semibold))
                        .foregroundStyle(.white)
                    Button("Zamknij") { dismiss() }
                        .foregroundStyle(Palette.wheat)
                }
                .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
            }
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            speaker.stop()
        }
        .onReceive(ticker) { now = $0 }
        .statusBarHidden(true)
    }

    private func complete(batch: DoughBatch, step: GuideStep) {
        Haptics.confirm()
        store.completeStep(batchID: batch.id, stepID: step.id)
    }

    private func speak(batch: DoughBatch, step: GuideStep) {
        guard speakEnabled else { return }
        let guide = StepGuideBuilder.guide(for: step, recipe: batch.recipe)
        let weights = guide.ingredients
            .map { item in
                item.id == "balls" ? "\(Int(item.grams)) kul" : "\(item.name) \(TimeFormat.grams(item.grams))"
            }
            .joined(separator: ", ")
        var text = "\(batch.name). \(step.title). \(guide.microSteps.joined(separator: " "))"
        if !weights.isEmpty {
            text += " Teraz dodaj: \(weights)."
        }
        speaker.speak(text)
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
