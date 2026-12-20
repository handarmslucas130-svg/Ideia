# Coroa de Eldergard

RPG 2D medieval de ação e exploração feito em **Godot 4.4.1** (GDScript). Escolha 1 entre **50 heróis**, use até **400 habilidades** (8 por personagem), explore o mapa, cumpra a missão do Ancião e derrote o Cavaleiro das Sombras para recuperar a Coroa de Eldergard. Depois, explore **6 regiões** (floresta, planícies, montanhas, deserto, gelo e pântano), colete recursos, forje equipamentos, cumpra **17 missões** e enfrente o endgame (Torre Infinita, Masmorra de Sobrevivência, Desafio Individual por herói, chefes mundiais e chefes secretos).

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

> A exportação Web exige a build **padrão** (não-Mono) do Godot 4.4.1; a build Mono/.NET não suporta Web no Godot 4.

## Controles

| Ação | Teclado | Toque/Mouse | Gamepad (Xbox/XInput) |
|---|---|---|---|
| Mover | WASD / setas | Joystick virtual | Analógico esquerdo (analógico) ou D-pad |
| Atacar | Espaço | Botão ATACAR | A |
| Habilidades 1–8 | 1–8 | Barra de habilidades | X, LB, RB, LT, RT, L3, R3, Back |
| Interagir / falar / baú | E | Botão USAR | B (também fecha diálogo/pausa) |
| Poção | Q | Botão POÇÃO | Y |
| Pausa / voltar | Esc | Botão II | Start |

As ações ficam no `InputMap` (autoload `GameInput`, `scripts/autoload/input_setup.gd`). O analógico move com velocidade proporcional à inclinação (deadzone 0.25). Menus continuam com mouse/toque.

Objetivo: fale com o Ancião Varen, derrote 8 criaturas, descubra os 3 santuários e vença o Cavaleiro das Sombras no castelo ao nordeste. O progresso salva sozinho a cada 20 s e pelo menu de pausa.

## Screenshots reais

Capturados do jogo em execução (Xvfb + Mesa llvmpipe, 1280×720; ver `store/screenshots/` e [STORE.md](STORE.md)):

![Menu principal](store/screenshots/01_menu.png)
![Seleção de heróis](store/screenshots/02_char_select.png)
![Gameplay com HUD](store/screenshots/04_gameplay.png)
![Chefe em combate](store/screenshots/13_boss_fight.png)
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
godot --headless --path . res://tests/challenges_runner.tscn          # 20 dungeons, 100 andares da torre, 50 ondas da arena
godot --headless --path . res://tests/expansion_runner.tscn           # regiões, itens/forja, missões, endgame, chefes, save/load, UI nova
# recursos em execução real (precisa de display; sob Xvfb use xvfb-run -a -s "-screen 0 1280x720x24"):
godot --path . --rendering-driver opengl3 res://tests/feature_runner.tscn   # gamepad, animações, parallax e chefe
tools/measure_perf.sh --seconds=12                                    # FPS e memória reais (Xvfb + llvmpipe)
# captura visual (precisa de display): ver tools/capture_screenshots.sh e tests/screenshot_runner.tscn
```

`tools/verify_ui.sh` falha com nó + medida se encontrar tela em branco, texto esperado ausente, Control fora do viewport/área segura/container, texto cortado/truncado ou sobreposição de textos. Última execução: 4 execuções × 71 telas = 284 telas, 25 692 nós, 0 violações (inclui Inventário, Missões, Mapa do Mundo e Desafios em PT/EN, 1280×720 e 720×1280).

## Expansão (1.0.6) — o que há de novo

- **Regiões jogáveis**: 6 portais no pátio do castelo levam a floresta, planícies, montanhas, deserto, gelo e pântano. Cada região tem 6 marcos (vila, templo, portal de masmorra, caverna, ruínas e área secreta), recursos renováveis, chefe mundial e encontros do `RegionManager`. A cada 8 abates a próxima região é liberada; o templo de cada região liga a viagem rápida.
- **Pausa**: botões **Inventário** (equipar 3 slots, usar poções, forjar 24 receitas), **Missões** (17 missões de 10 tipos, diárias e semanais) e **Mapa do Mundo** (viagem rápida).
- **Endgame**: Torre Infinita, Masmorra de Sobrevivência, Desafio Individual (1 por herói), chefes mundiais e secretos, bônus por tempo e por luta sem dano. Tudo pelos botões da tela de Desafios.
- **Dungeons**: armadilhas de espinhos e 2 baús internos por dungeon.
- **Música**: 9 trilhas novas em `assets/audio/music/` geradas por `python3 tools/gen_music.py`.
- **Documentação**: `PROJECT_PROGRESS.md` (fases 01, 03, 04, 05 e 06 concluídas), `PENDENCIAS.md` (só FASE 02, FASE 07 e publicação) e `CHANGELOG.md` [1.0.6].
- Capturas das telas novas em `store/screenshots_expansion/` (geradas por `tests/expansion_shots.tscn`).

### Recursos verificados em execução real (18/12/2026)

- **Gamepad** (`tests/feature_runner.tscn`): analógico esquerdo move com velocidade proporcional (meia inclinação 96,2 px/s; inclinação total 186,7 px/s, `move_speed` 175,0 com aceleração); botões A (ataque), X (habilidade 1), Y (poção), B (interagir/fechar diálogo), Start (pausa) e teclado (Espaço) funcionam.
- **Animações quadro a quadro**: herói e inimigos (slime, lobo, esqueleto, chefe) com `idle`, `walk`, `attack` e `death`, 6 quadros cada, ativas em jogo (geradas por `tools/gen_animations.py`).
- **Parallax**: 3 camadas `Parallax2D` (scroll_scale 0.2 / 0.45 / 0.75); com a câmera andando 384 px, as camadas andaram 307,2 / 211,2 / 96,0 px.
- **FPS e memória** (`tools/measure_perf.sh --seconds=12`, Xvfb + Mesa llvmpipe, OpenGL 4.5 por software, 1280×720, chefe + 12 inimigos, movimento e habilidades): FPS médio **18,7** (mín. 8,0, 1% baixo 8,9, máx. 31,8; 188 quadros em 10,06 s); memória estática do Godot **38,8 MB** (pico 38,9 MB); RSS do processo **485,4 MB**; 504 nós, 3 105 objetos, 0 órfãos. Sem GPU no sandbox, o FPS é limitado pela rasterização por CPU.

## Gerar assets e builds

```bash
python3 tools/gen_assets.py                      # refaz data/characters.json, ícones, tileset, sprites e áudio
python3 tools/gen_animations.py                  # refaz folhas de animação (50 heróis + 4 inimigos) e camadas de parallax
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
scripts/autoload/        mapa de ações (gamepad/teclado), dados, localização PT/EN, áudio, save/load
scripts/combat/          fórmulas de dano, cura, crítico e progressão
scripts/game/            jogador, inimigos, mundo (tilemap, parallax, IA, quests, loot), animações, efeitos
scripts/ui/              joystick virtual
data/characters.json     50 personagens + 400 habilidades (gerado de data/habilidades.json)
data/habilidades.json    fonte original das 50 classes × 8 habilidades
assets/                  retratos, sprite sheets, animações, parallax, ícones, tileset, sprites, áudio, fontes, UI
tools/gen_assets.py      gerador de assets
tools/gen_animations.py  gerador das folhas de animação e das camadas de parallax
tests/                   testes Node + Godot (headless e com display), captura e verificação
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
