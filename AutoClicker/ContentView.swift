import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var engine = ClickEngine()
    @State private var settings: ClickSettings
    @State private var points: [ClickPoint]
    @State private var profiles: [ClickProfile]
    @State private var profileName = ""
    @State private var addPointMode = false
    @State private var showingImporter = false
    @State private var alertMessage: String?

    private static let settingsKey = "autoclicker.settings.v1"
    private static let pointsKey = "autoclicker.points.v1"
    private static let profilesKey = "autoclicker.profiles.v1"

    init() {
        _settings = State(wrappedValue: Self.load(Self.settingsKey) ?? ClickSettings())
        _points = State(wrappedValue: Self.load(Self.pointsKey) ?? [
            ClickPoint(x: 0.5, y: 0.5),
            ClickPoint(x: 0.75, y: 0.3)
        ])
        _profiles = State(wrappedValue: Self.load(Self.profilesKey) ?? [])
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    statsCard
                    testAreaCard
                    controlsCard
                    modeCard
                    timingCard
                    limitsCard
                    randomnessCard
                    pointsCard
                    profilesCard
                    optionsCard
                    infoCard
                }
                .padding()
            }
            .navigationTitle("Auto Clicker")
            .background(Color.black.ignoresSafeArea())
        }
        .onAppear { applyKeepAwake() }
        .onChange(of: settings) { _ in
            save(settings, key: Self.settingsKey)
            applyKeepAwake()
        }
        .onChange(of: points) { _ in save(points, key: Self.pointsKey) }
        .onChange(of: profiles) { _ in save(profiles, key: Self.profilesKey) }
        .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.json]) { result in
            importProfiles(result.map { [$0] })
        }
        .alert("Auto Clicker", isPresented: Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )) {
            Button("OK", role: .cancel) { alertMessage = nil }
        } message: {
            Text(alertMessage ?? "")
        }
    }

    // MARK: - Estatísticas

    private var statsCard: some View {
        card {
            HStack {
                stat(title: "Cliques", value: "\(engine.clickCount)")
                stat(title: "Tempo", value: formatTime(engine.elapsedSec))
                stat(title: "CPS real", value: String(format: "%.1f", engine.realCPS))
                stat(title: "Estado", value: engine.isRunning ? (engine.isPaused ? "Pausado" : "Ativo") : "Parado")
            }
            Text(engine.statusText)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func stat(title: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.headline).monospacedDigit()
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Área de teste

    private var testAreaCard: some View {
        card {
            HStack {
                Label("Área de teste", systemImage: "scope").font(.headline)
                Spacer()
                Toggle("Adicionar ponto ao tocar", isOn: $addPointMode)
                    .font(.caption)
                    .fixedSize()
            }

            GeometryReader { geo in
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.white.opacity(0.06))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .strokeBorder(Color.white.opacity(0.15))
                        )

                    if settings.mode == .swipe, points.count > 1 {
                        Path { path in
                            path.move(to: position(of: points[0], in: geo.size))
                            path.addLine(to: position(of: points[1], in: geo.size))
                        }
                        .stroke(Color.cyan.opacity(0.7),
                                style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                    }

                    if let last = engine.lastClick, engine.isRunning {
                        Circle()
                            .stroke(Color.green, lineWidth: 3)
                            .frame(width: 56, height: 56)
                            .position(position(of: last, in: geo.size))
                            .id(engine.clickCount)
                    }

                    ForEach(Array(points.enumerated()), id: \.element.id) { index, point in
                        pointMarker(index: index, point: point, size: geo.size)
                    }

                    if points.isEmpty {
                        Text("Ative “Adicionar ponto” e toque aqui,\nou use o botão + abaixo.")
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                    }
                }
                .coordinateSpace(name: "testArea")
                .gesture(
                    SpatialTapGesture().onEnded { value in
                        guard addPointMode else { return }
                        points.append(ClickPoint(
                            x: clamp(value.location.x / geo.size.width),
                            y: clamp(value.location.y / geo.size.height)
                        ))
                    }
                )
            }
            .frame(height: 320)

            HStack {
                Button {
                    points.append(ClickPoint(x: 0.5, y: 0.5))
                } label: { Label("Adicionar", systemImage: "plus.circle.fill") }

                Button(role: .destructive) {
                    points.removeAll()
                } label: { Label("Limpar", systemImage: "trash") }
                .disabled(points.isEmpty)

                Spacer()
                Text("\(points.count) ponto(s)")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .font(.subheadline)
        }
    }

    private func pointMarker(index: Int, point: ClickPoint, size: CGSize) -> some View {
        let isActive = engine.activePointID == point.id
        return ZStack {
            Circle()
                .fill(isActive ? Color.green : Color.cyan)
                .frame(width: isActive ? 44 : 36, height: isActive ? 44 : 36)
                .shadow(radius: 4)
            Text("\(index + 1)")
                .font(.headline).foregroundStyle(.black)
        }
        .position(position(of: point, in: size))
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .named("testArea"))
                .onChanged { value in
                    guard let i = points.firstIndex(where: { $0.id == point.id }) else { return }
                    points[i].x = clamp(value.location.x / size.width)
                    points[i].y = clamp(value.location.y / size.height)
                }
        )
        .contextMenu {
            Button {
                points.append(ClickPoint(x: clamp(point.x + 0.05), y: clamp(point.y + 0.05)))
            } label: { Label("Duplicar", systemImage: "plus.square.on.square") }
            Button(role: .destructive) {
                points.removeAll { $0.id == point.id }
            } label: { Label("Remover", systemImage: "trash") }
        }
    }

    private func position(of point: ClickPoint, in size: CGSize) -> CGPoint {
        CGPoint(x: point.x * size.width, y: point.y * size.height)
    }

    private func clamp(_ value: Double) -> Double { min(1, max(0, value)) }

    // MARK: - Controles principais

    private var controlsCard: some View {
        card {
            HStack(spacing: 12) {
                if !engine.isRunning {
                    Button {
                        engine.start(settings: settings, points: points)
                    } label: {
                        Label("Iniciar", systemImage: "play.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(points.isEmpty)
                } else if engine.isPaused {
                    Button {
                        engine.resume()
                    } label: {
                        Label("Continuar", systemImage: "play.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button {
                        engine.pause()
                    } label: {
                        Label("Pausar", systemImage: "pause.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }

                Button(role: .destructive) {
                    engine.stop()
                } label: {
                    Label("Parar", systemImage: "stop.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(!engine.isRunning)

                Button {
                    engine.resetStats()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                }
                .buttonStyle(.bordered)
                .disabled(engine.isRunning)
            }
            .controlSize(.large)

            if points.isEmpty {
                Text("Adicione pelo menos um ponto para iniciar.")
                    .font(.footnote).foregroundStyle(.orange)
            }
            if settings.mode == .swipe && points.count < 2 {
                Text("O modo Deslizar usa o ponto 1 → ponto 2. Adicione um segundo ponto.")
                    .font(.footnote).foregroundStyle(.orange)
            }
        }
    }

    // MARK: - Modo

    private var modeCard: some View {
        card {
            Label("Modo de clique", systemImage: "hand.tap.fill").font(.headline)
            ForEach(ClickMode.allCases) { mode in
                Button {
                    settings.mode = mode
                } label: {
                    HStack {
                        Image(systemName: mode.icon)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(mode.rawValue).font(.subheadline.bold())
                            Text(mode.description)
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if settings.mode == mode {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Tempo / velocidade

    private var timingCard: some View {
        card {
            Label("Velocidade e tempo", systemImage: "timer").font(.headline)

            HStack {
                ForEach([1.0, 5, 10, 20, 50, 100], id: \.self) { cps in
                    Button("\(Int(cps)) CPS") {
                        settings.intervalMs = 1000.0 / cps
                    }
                    .buttonStyle(.bordered)
                    .font(.caption)
                }
            }

            sliderRow(title: "Intervalo entre cliques",
                      value: $settings.intervalMs, range: 1...5000, step: 1,
                      display: "\(Int(settings.intervalMs)) ms · \(String(format: "%.1f", settings.cps)) CPS")

            sliderRow(title: "Duração do toque (longo/deslizar)",
                      value: $settings.pressDurationMs, range: 0...10000, step: 50,
                      display: "\(Int(settings.pressDurationMs)) ms")

            sliderRow(title: "Atraso para começar",
                      value: $settings.startDelaySec, range: 0...60, step: 1,
                      display: "\(Int(settings.startDelaySec)) s")
        }
    }

    // MARK: - Limites e pausas

    private var limitsCard: some View {
        card {
            Label("Limites e pausas", systemImage: "gauge.with.dots.needle.50percent").font(.headline)

            stepperRow(title: "Máx. de cliques (0 = infinito)",
                       value: $settings.maxClicks, range: 0...1_000_000, step: 10)

            sliderRow(title: "Duração máxima (0 = sem limite)",
                      value: $settings.maxDurationSec, range: 0...3600, step: 10,
                      display: settings.maxDurationSec == 0 ? "Sem limite" : formatTime(settings.maxDurationSec))

            stepperRow(title: "Pausar a cada N cliques (0 = off)",
                       value: $settings.pauseEveryClicks, range: 0...100_000, step: 10)

            sliderRow(title: "Duração da pausa automática",
                      value: $settings.pauseDurationSec, range: 0...300, step: 1,
                      display: "\(Int(settings.pauseDurationSec)) s")
        }
    }

    // MARK: - Aleatoriedade

    private var randomnessCard: some View {
        card {
            Label("Aleatoriedade (anti-detecção de padrão)", systemImage: "shuffle").font(.headline)

            sliderRow(title: "Variação do intervalo",
                      value: $settings.timeJitterPercent, range: 0...90, step: 1,
                      display: "±\(Int(settings.timeJitterPercent))%")

            sliderRow(title: "Variação da posição",
                      value: $settings.positionJitter, range: 0...50, step: 1,
                      display: "±\(Int(settings.positionJitter)) pt")
        }
    }

    // MARK: - Pontos

    private var pointsCard: some View {
        card {
            Label("Pontos (\(points.count))", systemImage: "mappin.and.ellipse").font(.headline)
            if points.isEmpty {
                Text("Nenhum ponto. Arraste os marcadores na área de teste para posicionar.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            ForEach(Array(points.enumerated()), id: \.element.id) { index, point in
                HStack {
                    Text("\(index + 1)").font(.headline)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(Color.cyan.opacity(0.25)))
                    Text(point.label).font(.subheadline).monospacedDigit()
                    Spacer()
                    Button {
                        points.append(ClickPoint(x: clamp(point.x + 0.05), y: clamp(point.y + 0.05)))
                    } label: { Image(systemName: "plus.square.on.square") }
                    Button(role: .destructive) {
                        points.removeAll { $0.id == point.id }
                    } label: { Image(systemName: "trash") }
                }
            }
            Text("Dica: segure um marcador para duplicar/remover. Arraste para mover.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    // MARK: - Perfis

    private var profilesCard: some View {
        card {
            Label("Perfis", systemImage: "folder.fill").font(.headline)

            HStack {
                TextField("Nome do perfil", text: $profileName)
                    .textFieldStyle(.roundedBorder)
                Button("Salvar") {
                    let name = profileName.trimmingCharacters(in: .whitespaces)
                    profiles.append(ClickProfile(
                        name: name.isEmpty ? "Perfil \(profiles.count + 1)" : name,
                        settings: settings,
                        points: points
                    ))
                    profileName = ""
                }
                .buttonStyle(.borderedProminent)
            }

            ForEach(profiles) { profile in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(profile.name).font(.subheadline.bold())
                        Text("\(profile.settings.mode.rawValue) · \(String(format: "%.1f", profile.settings.cps)) CPS · \(profile.points.count) ponto(s)")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Carregar") {
                        settings = profile.settings
                        points = profile.points
                    }
                    .buttonStyle(.bordered)
                    Button(role: .destructive) {
                        profiles.removeAll { $0.id == profile.id }
                    } label: { Image(systemName: "trash") }
                }
            }

            HStack {
                ShareLink(item: exportJSON()) {
                    Label("Exportar JSON", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.bordered)
                .disabled(profiles.isEmpty)

                Button {
                    showingImporter = true
                } label: {
                    Label("Importar JSON", systemImage: "square.and.arrow.down")
                }
                .buttonStyle(.bordered)
            }
            .font(.subheadline)
        }
    }

    // MARK: - Opções

    private var optionsCard: some View {
        card {
            Label("Opções", systemImage: "gearshape.fill").font(.headline)
            Toggle("Som a cada clique", isOn: $settings.soundEnabled)
            Toggle("Vibração a cada clique", isOn: $settings.hapticsEnabled)
            Toggle("Manter tela acesa", isOn: $settings.keepScreenAwake)
            Button(role: .destructive) {
                settings = ClickSettings()
                points = [ClickPoint(x: 0.5, y: 0.5), ClickPoint(x: 0.75, y: 0.3)]
            } label: {
                Label("Restaurar padrões", systemImage: "arrow.counterclockwise")
            }
        }
    }

    // MARK: - Informação / limitação do iOS

    private var infoCard: some View {
        card {
            Label("Importante: limitação do iOS", systemImage: "info.circle.fill")
                .font(.headline).foregroundStyle(.orange)
            Text("""
            Nenhum app instalado por IPA (AltStore, SideStore, TestFlight ou App Store) consegue clicar automaticamente dentro de outros apps ou jogos. O iOS bloqueia isso por segurança — só é possível com jailbreak.

            Este app simula e testa os cliques na própria tela, com todos os controles (CPS, multiponto, sequência, deslizar, pausas, aleatoriedade e perfis).

            Alternativa oficial da Apple para tocar em outros apps: Ajustes → Acessibilidade → Controle por Botões → Receitas → crie uma receita com toques personalizados e ative-a com o botão lateral (clique triplo).
            """)
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
    }

    // MARK: - Componentes reutilizáveis

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) { content() }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(Color.white.opacity(0.07))
            )
    }

    private func sliderRow(title: String, value: Binding<Double>,
                           range: ClosedRange<Double>, step: Double,
                           display: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(.subheadline)
                Spacer()
                Text(display).font(.subheadline.bold()).monospacedDigit()
            }
            Slider(value: value, in: range, step: step)
        }
    }

    private func stepperRow(title: String, value: Binding<Int>,
                            range: ClosedRange<Int>, step: Int) -> some View {
        Stepper(value: value, in: range, step: step) {
            HStack {
                Text(title).font(.subheadline)
                Spacer()
                Text("\(value.wrappedValue)")
                    .font(.subheadline.bold()).monospacedDigit()
            }
        }
    }

    private func formatTime(_ seconds: Double) -> String {
        let total = Int(seconds)
        let h = total / 3600, m = (total % 3600) / 60, s = total % 60
        return h > 0
            ? String(format: "%d:%02d:%02d", h, m, s)
            : String(format: "%02d:%02d", m, s)
    }

    // MARK: - Persistência / importação / exportação

    private func applyKeepAwake() {
        UIApplication.shared.isIdleTimerDisabled = settings.keepScreenAwake
    }

    private static func load<T: Decodable>(_ key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    private func save<T: Encodable>(_ value: T, key: String) {
        if let data = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func exportJSON() -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(profiles),
              let text = String(data: data, encoding: .utf8) else { return "[]" }
        return text
    }

    private func importProfiles(_ result: Result<[URL], Error>) {
        do {
            guard let url = try result.get().first else { return }
            let accessing = url.startAccessingSecurityScopedResource()
            defer { if accessing { url.stopAccessingSecurityScopedResource() } }
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            if let imported = try? decoder.decode([ClickProfile].self, from: data) {
                profiles.append(contentsOf: imported)
                alertMessage = "\(imported.count) perfil(is) importado(s)."
            } else if let single = try? decoder.decode(ClickProfile.self, from: data) {
                profiles.append(single)
                alertMessage = "Perfil “\(single.name)” importado."
            } else {
                alertMessage = "Arquivo inválido. Selecione um JSON exportado por este app."
            }
        } catch {
            alertMessage = "Não foi possível importar: \(error.localizedDescription)"
        }
    }
}
