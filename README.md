# Auto Clicker — iOS (IPA)

App de auto clique completo em SwiftUI (iOS 16+), pronto para compilar e
gerar um `.ipa` instalável via **AltStore / SideStore**.

## ⚠️ Limitação importante do iOS (leia antes)

Nenhum app instalado por IPA — AltStore, SideStore, TestFlight ou App Store —
consegue clicar automaticamente **dentro de outros apps ou jogos**. O iOS
bloqueia toques automatizados entre apps por segurança (sandbox). Isso só é
possível com **jailbreak** (tweak injetado no SpringBoard).

Portanto este app simula/testa os cliques **na própria tela**, com todos os
controles abaixo. Para tocar em outros apps sem jailbreak, use o recurso
oficial da Apple:

### Alternativa oficial: Controle por Botões (Switch Control)
1. **Ajustes → Acessibilidade → Controle por Botões** → ative.
2. **Receitas → Criar nova receita** → atribua um botão (ex.: toque na tela).
3. Em **Gestos personalizados**, grave os toques nos lugares desejados.
4. Volte e defina a receita como padrão em **Iniciar receita**.
5. Para ligar/desligar rápido: **Ajustes → Acessibilidade → Atalho de
   Acessibilidade → Controle por Botões** (clique triplo no botão lateral).

## Funções do app

- **Modos:** toque, toque longo, deslizar (ponto 1 → ponto 2) e sequência
  multiponto (todos os pontos em ordem, repetindo)
- **Velocidade:** presets de 1/5/10/20/50/100 CPS + intervalo fino de
  1 ms a 5.000 ms
- **Duração do toque** (longo/deslizar): 0 a 10.000 ms
- **Atraso para começar:** 0 a 60 s
- **Limites:** máximo de cliques, duração máxima
- **Pausa automática** a cada N cliques, com duração configurável
- **Aleatoriedade:** variação do intervalo (±%) e da posição (±pt)
- **Pontos ilimitados:** adicionar tocando na área, arrastar, duplicar,
  remover, limpar; coordenadas em %
- **Perfis:** salvar, carregar, excluir, **exportar/importar JSON**
- **Estatísticas ao vivo:** cliques, tempo, CPS real, estado
- **Pausar / continuar / parar / zerar**, som, vibração, manter tela acesa
- Configurações e perfis **salvos automaticamente** no aparelho
- Ícone próprio, tema escuro, iPhone e iPad

## Como gerar o IPA

Compilar um IPA exige **macOS + Xcode** (a Apple não permite compilar iOS no
Windows/Linux). Você tem duas opções:

### Opção 1 — Sem Mac: GitHub Actions (grátis)
1. Crie um repositório no GitHub e envie esta pasta (inclui
   `.github/workflows/build-ipa.yml`).
2. Vá em **Actions → Build IPA → Run workflow**.
3. Ao terminar, baixe o artefato **AutoClicker-IPA** — dentro está o
   `AutoClicker.ipa`.

### Opção 2 — Com Mac
```bash
chmod +x build_ipa.sh
./build_ipa.sh
```
Isso gera `AutoClicker.ipa` (não assinado) na pasta do projeto.
Requer Xcode e Homebrew (o script instala o XcodeGen sozinho).

## Como instalar o IPA no iPhone

O IPA sai **sem assinatura** de propósito: quem assina é você, com seu
Apple ID, usando uma ferramenta de sideload:

- **SideStore** (sem computador depois da instalação inicial) ou
  **AltStore** (com AltServer no PC/Mac).
- Abra o `AutoClicker.ipa` no app → ele assina e instala.
- Com Apple ID gratuito, o app vale **7 dias** e renova automaticamente
  (SideStore/AltStore renovam em segundo plano). Limite de 3 apps sideloaded.
- Com conta de desenvolvedor paga (US$ 99/ano), vale 1 ano.

## Estrutura

```
AutoClicker/
  AutoClickerApp.swift   entrada do app
  ContentView.swift      interface completa (PT-BR)
  ClickEngine.swift      motor de cliques
  Models.swift           modos, pontos, configurações, perfis
  Assets.xcassets/       ícone
project.yml              projeto Xcode (XcodeGen)
build_ipa.sh             gera o IPA no Mac
.github/workflows/       gera o IPA no GitHub Actions
```

Bundle ID: `com.yoshie.autoclicker` (troque em `project.yml` se quiser).
