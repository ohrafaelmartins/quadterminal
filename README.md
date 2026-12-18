# Quad Terminal

A tiny macOS menu bar app that tiles your terminal windows into a grid with
one click. It **never closes, kills or minimizes** anything: it only moves and
resizes windows.

![Quad Terminal in the menu bar](docs/menubar.png)

*Português (Brasil): [veja abaixo](#português-brasil).*

## Usage

- **Click** the ▦ icon in the menu bar → tiles all terminal windows (Auto
  mode: 1 = full screen, 2 = side by side, 3 = one on the left and two on the
  right, 4 = quadrants, 5+ = grid).
- **Right-click** (or ⌥/⌃ + click) → menu with the number of windows found,
  permission status, "Organizar (Auto)" and "Sair".

Windows are tiled on the screen that holds most of them. The icon briefly
shows ✓ on success or ⚠ when no windows were found or permission is missing.

Supported terminals: Terminal, iTerm2, Warp, Alacritty, kitty, WezTerm, Hyper,
Ghostty, Tabby and Termius.

The app's interface is currently in Portuguese (the preview above shows the labels in English).

## Requirements

- macOS 13 or later
- Apple Silicon (`build.sh` targets `arm64`; for Intel, change `-target` to
  `x86_64-apple-macos13.0`)
- Xcode Command Line Tools (`xcode-select --install`)

## Build and install

```bash
./build.sh
```

The script generates the icon, compiles, signs and installs the app at
`/Applications/Quad Terminal.app`.

### Accessibility permission

macOS requires the Accessibility permission to move other apps' windows. On
first launch, enable **Quad Terminal** in **System Settings → Privacy &
Security → Accessibility**.

### Code signing (optional)

With no setup, `build.sh` falls back to ad-hoc signing. In that case macOS
may ask for the Accessibility permission again after each rebuild.

To keep the permission across rebuilds, create a self-signed **Code Signing**
certificate named `QuadTerminal Signing` in Keychain Access. `build.sh` picks
it up automatically.

## Command line

The binary also has a few modes, handy for testing:

```bash
"/Applications/Quad Terminal.app/Contents/MacOS/QuadTerminal" --list
"/Applications/Quad Terminal.app/Contents/MacOS/QuadTerminal" --arrange 4
"/Applications/Quad Terminal.app/Contents/MacOS/QuadTerminal" --check
```

## License

[MIT](LICENSE)

---

## Português (Brasil)

App mínimo para macOS que vive na barra de menus e organiza as janelas do
terminal em quadrantes com um clique. Ele **nunca fecha, mata ou minimiza**
nada: só move e redimensiona.

### Como usar

- **Clique** no ícone ▦ da barra de menus → organiza todas as janelas de
  terminal (modo Auto: 1 = tela cheia, 2 = lado a lado, 3 = uma à esquerda e
  duas à direita, 4 = quadrantes, 5+ = grade).
- **Clique direito** (ou ⌥/⌃ + clique) → menu com o número de janelas
  detectadas, status da permissão, "Organizar (Auto)" e "Sair".

As janelas são organizadas na tela onde está a maioria delas. O ícone mostra
✓ por um instante quando dá certo, ou ⚠ quando não encontra janelas ou falta
permissão.

### Requisitos

- macOS 13 ou mais recente
- Apple Silicon (para Intel, troque o `-target` do `build.sh` para
  `x86_64-apple-macos13.0`)
- Xcode Command Line Tools (`xcode-select --install`)

### Compilar e instalar

```bash
./build.sh
```

Na primeira execução, ative o **Quad Terminal** em **Ajustes do Sistema →
Privacidade e Segurança → Acessibilidade**.

Sem configuração, o `build.sh` usa assinatura ad-hoc, e o macOS pode pedir a
permissão de novo a cada recompilação. Para evitar isso, crie no Acesso às
Chaves um certificado autoassinado de **Assinatura de Código** chamado
`QuadTerminal Signing`.
