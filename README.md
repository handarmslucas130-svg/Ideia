# Coroa de Eldergard

RPG 2D medieval de ação e exploração feito em **Godot 4.4.1** (GDScript). Escolha 1 entre **50 heróis**, use até **400 habilidades** (8 por personagem), explore o mapa, cumpra a missão do Ancião e derrote o Cavaleiro das Sombras para recuperar a Coroa de Eldergard.

![capa](assets/ui/menu_bg.png)

## Rodar

Requisitos: Godot 4.4.1 (ou abrir o projeto no editor Godot 4.4+). Não há dependências externas.

```bash
# abrir no editor
godot --path .

# rodar direto (Linux/PC)
godot --path . --headless --quit-after 2   # teste rápido, sem janela
godot --path .                             # com janela
```

Builds empacotados em `builds/` (pasta ignorada pelo git):

| Plataforma | Arquivo |
|---|---|
| Linux x86_64 | `builds/linux/CoroaDeEldergard.x86_64` |
| Windows x86_64 | `builds/windows/CoroaDeEldergard.exe` |
| Android (APK assinado em debug, arm64) | `builds/android/CoroaDeEldergard.apk` |
| Web (HTML5, sem threads) | `builds/web/index.html` (servir a pasta em um servidor HTTP) |

## Controles

| Ação | Teclado | Toque/Mouse |
|---|---|---|
| Mover | WASD / setas | Joystick virtual |
| Atacar | Espaço | Botão ATACAR |
| Habilidades | 1–8 | Barra de habilidades |
| Interagir / falar / baú | E | Botão USAR |
| Poção | Q | Botão POÇÃO |
| Pausa / voltar | Esc | Botão II |

Objetivo: fale com o Ancião Varen, derrote 8 criaturas, descubra os 3 santuários e vença o Cavaleiro das Sombras no castelo ao nordeste. O progresso salva sozinho a cada 20 s e pelo menu de pausa.

## Screenshots reais

Capturados do jogo em execução (Xvfb + Mesa llvmpipe, 1280×720; ver `store/screenshots/` e [STORE.md](STORE.md)):

![Menu principal](store/screenshots/01_menu.png)
![Seleção de heróis](store/screenshots/02_char_select.png)
![Gameplay com HUD](store/screenshots/04_gameplay.png)
![Opções](store/screenshots/06_settings.png)
![Game over](store/screenshots/08_game_over.png)
![Vitória](store/screenshots/09_victory.png)

Para gerar de novo (precisa de Xvfb e Mesa instalados; `GODOT=/caminho/godot tools/capture_screenshots.sh`):

```bash
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
  res://tests/screenshot_runner.tscn -- --shots-dir=$PWD/store/screenshots
```

## Testes

```bash
godot --headless --path . --import                                    # checkout limpo: gera cache de classes e importa assets
tools/verify_ui.sh                                                    # layout real sob Xvfb: 1280x720 e 720x1280, PT e EN (importa sozinho se preciso)
tools/verify_ui.sh --self-test                                       # prova que a verificação detecta violações injetadas
node tests/data_test.mjs                                              # dados e arquivos (50 personagens, 400 habilidades)
godot --headless --path . res://tests/test_runner.tscn                # lógica: combate, save, mundo, missão, chefe
godot --headless --path . res://tests/smoke_runner.tscn               # fluxo de UI e telas
# captura visual (precisa de display): ver tools/capture_screenshots.sh e tests/screenshot_runner.tscn
```

`tools/verify_ui.sh` falha com nó + medida se encontrar tela em branco, texto esperado ausente, Control fora do viewport/área segura/container, texto cortado/truncado ou sobreposição de textos. Última execução: 4 execuções × 64 telas = 256 telas, 21 188 nós, 0 violações.

## Gerar assets e builds

```bash
python3 tools/gen_assets.py                      # refaz data/characters.json, ícones, tileset, sprites e áudio
godot --headless --path . --import               # importa os recursos
godot --headless --path . --export-release "Linux Desktop" builds/linux/CoroaDeEldergard.x86_64
godot --headless --path . --export-release "Windows Desktop" builds/windows/CoroaDeEldergard.exe
godot --headless --path . --export-release "Web" builds/web/index.html
godot --headless --path . --export-debug "Android" builds/android/CoroaDeEldergard.apk
```

O workflow `.github/workflows/build.yml` roda os testes e exporta Linux, Windows, Web e Android a cada push e envia os artefatos.

## Estrutura

```
project.godot            configuração (autoloads GameData, Loc, AudioManager, SaveManager)
scenes/main.tscn         cena principal (raiz -> scripts/main.gd)
scripts/main.gd          fluxo de telas, HUD, menus, pausa, opções, diálogos
scripts/autoload/        dados, localização PT/EN, áudio, save/load
scripts/combat/          fórmulas de dano, cura, crítico e progressão
scripts/game/            jogador, inimigos, mundo (tilemap, IA, quests, loot), efeitos
scripts/ui/              joystick virtual
data/characters.json     50 personagens + 400 habilidades (gerado de data/habilidades.json)
data/habilidades.json    fonte original das 50 classes × 8 habilidades
assets/                  retratos, sprite sheets, ícones, tileset, sprites, áudio, fontes, UI
tools/gen_assets.py      gerador de assets
tests/                   testes Node + Godot headless e captura de screenshots
store/                   screenshots reais da loja, ícone 512 e banner 1024x500
```

## Documentação

- [GDD.md](GDD.md) — Game Design Document completo
- [CHECKLIST.md](CHECKLIST.md) — checklist do projeto com status
- [STORE.md](STORE.md) — textos da loja, screenshots, trailer e passos de publicação
- [PRIVACY.md](PRIVACY.md) — política de privacidade
- [LICENSES.md](LICENSES.md) — licenças de fontes e assets
- [CHANGELOG.md](CHANGELOG.md) — histórico de versões

## Créditos

Design, programação, arte procedural, áudio sintetizado, UI e testes: equipe do projeto. Retratos e sprite sheets dos 50 heróis: acervo original do repositório. Fontes Cinzel e EB Garamond (SIL Open Font License). Feito com Godot Engine 4.4.1 (MIT).
