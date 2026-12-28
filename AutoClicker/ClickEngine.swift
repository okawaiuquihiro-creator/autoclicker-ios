import Foundation
import UIKit
import AudioToolbox

/// Motor de cliques.
///
/// IMPORTANTE (limitação do iOS): um app comum, mesmo instalado via IPA
/// (AltStore/SideStore/TestFlight/App Store), só consegue simular toques
/// dentro da própria tela. O iOS bloqueia, por segurança, toques
/// automatizados em outros apps. Para clicar em outros apps sem jailbreak,
/// use o Controle por Botões (Switch Control) da Apple — veja o README.
@MainActor
final class ClickEngine: ObservableObject {
    @Published private(set) var isRunning = false
    @Published private(set) var isPaused = false
    @Published private(set) var clickCount = 0
    @Published private(set) var elapsedSec: Double = 0
    @Published private(set) var activePointID: UUID?
    @Published private(set) var lastClick: ClickPoint?
    @Published private(set) var statusText = "Pronto"

    private var task: Task<Void, Never>?
    private var startedAt: Date?
    private var accumulatedSec: Double = 0
    private var ticker: Task<Void, Never>?

    var realCPS: Double {
        elapsedSec > 0.5 ? Double(clickCount) / elapsedSec : 0
    }

    func start(settings: ClickSettings, points: [ClickPoint]) {
        guard !isRunning, !points.isEmpty else { return }
        isRunning = true
        isPaused = false
        clickCount = 0
        elapsedSec = 0
        accumulatedSec = 0
        startedAt = Date()
        statusText = settings.startDelaySec > 0
            ? "Começando em \(Int(settings.startDelaySec))s…"
            : "Executando"

        startTicker()

        task = Task { [weak self] in
            guard let self else { return }
            if settings.startDelaySec > 0 {
                try? await Task.sleep(nanoseconds: UInt64(settings.startDelaySec * 1_000_000_000))
            }
            var index = 0
            while !Task.isCancelled {
                if self.isPaused {
                    try? await Task.sleep(nanoseconds: 100_000_000)
                    continue
                }
                if settings.maxClicks > 0, self.clickCount >= settings.maxClicks { break }
                if settings.maxDurationSec > 0, self.elapsedSec >= settings.maxDurationSec { break }

                let point: ClickPoint
                switch settings.mode {
                case .tap, .longPress, .swipe:
                    point = points[0]
                case .sequence:
                    point = points[index % points.count]
                    index += 1
                }

                await self.perform(point: point, settings: settings, points: points)
                if Task.isCancelled { break }

                // Pausa automática a cada N cliques.
                if settings.pauseEveryClicks > 0,
                   self.clickCount > 0,
                   self.clickCount % settings.pauseEveryClicks == 0,
                   settings.maxClicks == 0 || self.clickCount < settings.maxClicks {
                    self.statusText = "Pausa automática (\(Int(settings.pauseDurationSec))s)"
                    try? await Task.sleep(nanoseconds: UInt64(max(0, settings.pauseDurationSec) * 1_000_000_000))
                    if !Task.isCancelled { self.statusText = "Executando" }
                    continue
                }

                // Intervalo com variação aleatória (jitter).
                var interval = settings.intervalMs
                if settings.timeJitterPercent > 0 {
                    let spread = interval * settings.timeJitterPercent / 100.0
                    interval += Double.random(in: -spread...spread)
                }
                interval = max(1, interval)
                try? await Task.sleep(nanoseconds: UInt64(interval * 1_000_000))
            }
            self.finish()
        }
    }

    private func perform(point: ClickPoint, settings: ClickSettings, points: [ClickPoint]) async {
        var target = point
        if settings.positionJitter > 0 {
            // Jitter aproximado: 400 pt ≈ largura da área de teste.
            let delta = settings.positionJitter / 400.0
            target.x = min(1, max(0, target.x + Double.random(in: -delta...delta)))
            target.y = min(1, max(0, target.y + Double.random(in: -delta...delta)))
        }

        activePointID = point.id
        lastClick = target
        clickCount += 1

        if settings.hapticsEnabled {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
        if settings.soundEnabled {
            AudioServicesPlaySystemSound(1104) // som de toque do sistema
        }

        switch settings.mode {
        case .longPress, .swipe:
            statusText = settings.mode == .swipe && points.count > 1
                ? "Deslizando para o ponto 2"
                : "Pressionando…"
            try? await Task.sleep(nanoseconds: UInt64(max(0, settings.pressDurationMs) * 1_000_000))
            if !isPaused { statusText = "Executando" }
        case .tap, .sequence:
            break
        }
    }

    func pause() {
        guard isRunning, !isPaused else { return }
        isPaused = true
        statusText = "Pausado"
        if let startedAt {
            accumulatedSec += Date().timeIntervalSince(startedAt)
        }
        startedAt = nil
    }

    func resume() {
        guard isRunning, isPaused else { return }
        isPaused = false
        statusText = "Executando"
        startedAt = Date()
    }

    func stop() {
        task?.cancel()
        task = nil
        finish()
    }

    func resetStats() {
        guard !isRunning else { return }
        clickCount = 0
        elapsedSec = 0
        accumulatedSec = 0
        lastClick = nil
        activePointID = nil
        statusText = "Pronto"
    }

    private func finish() {
        guard isRunning else { return }
        isRunning = false
        isPaused = false
        activePointID = nil
        statusText = "Concluído: \(clickCount) cliques"
        ticker?.cancel()
        ticker = nil
        task = nil
    }

    private func startTicker() {
        ticker?.cancel()
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                if let startedAt = self.startedAt {
                    self.elapsedSec = self.accumulatedSec + Date().timeIntervalSince(startedAt)
                }
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
        }
    }
}
