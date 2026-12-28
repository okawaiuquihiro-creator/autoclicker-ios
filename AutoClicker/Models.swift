import Foundation

enum ClickMode: String, CaseIterable, Codable, Identifiable {
    case tap = "Toque"
    case longPress = "Toque longo"
    case swipe = "Deslizar"
    case sequence = "Sequência multiponto"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .tap: return "hand.tap.fill"
        case .longPress: return "hand.point.up.left.fill"
        case .swipe: return "arrow.up.and.down.and.arrow.left.and.right"
        case .sequence: return "list.number"
        }
    }

    var description: String {
        switch self {
        case .tap: return "Toques rápidos no primeiro ponto."
        case .longPress: return "Mantém pressionado pelo tempo configurado."
        case .swipe: return "Desliza do ponto 1 para o ponto 2."
        case .sequence: return "Executa todos os pontos em ordem, repetindo a sequência."
        }
    }
}

struct ClickPoint: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    /// Posição normalizada (0...1) dentro da área de teste.
    var x: Double
    var y: Double

    var label: String {
        "X \(Int((x * 100).rounded()))% · Y \(Int((y * 100).rounded()))%"
    }
}

struct ClickSettings: Codable, Equatable {
    var mode: ClickMode = .tap
    /// Intervalo entre ações, em milissegundos. 100 ms = 10 CPS.
    var intervalMs: Double = 100
    /// Tempo que o toque fica pressionado (toque longo / deslizar), em ms.
    var pressDurationMs: Double = 500
    /// Atraso antes de começar, em segundos.
    var startDelaySec: Double = 0
    /// 0 = infinito.
    var maxClicks: Int = 0
    /// 0 = sem limite. Em segundos.
    var maxDurationSec: Double = 0
    /// Pausa automática a cada N cliques. 0 = desligado.
    var pauseEveryClicks: Int = 0
    var pauseDurationSec: Double = 5
    /// Variação aleatória do intervalo, em % (0...90).
    var timeJitterPercent: Double = 0
    /// Variação aleatória da posição, em pontos da tela (0...50).
    var positionJitter: Double = 0
    var soundEnabled: Bool = false
    var hapticsEnabled: Bool = true
    var keepScreenAwake: Bool = true

    var cps: Double {
        intervalMs > 0 ? 1000.0 / intervalMs : 0
    }
}

struct ClickProfile: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var settings: ClickSettings
    var points: [ClickPoint]
    var createdAt: Date = Date()
}
