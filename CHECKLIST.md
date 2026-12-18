# CHECKLIST — Coroa de Eldergard

Legenda: `[x]` concluído e verificado · `[~]` parcial (ver observação) · `[ ]` pendente

## 1. Conceito e design
- [x] **Gênero, público e referências** — RPG de ação 2D medieval, público 10+, referências em GDD §1–2.
- [x] **Core loop** — explorar → combater → evoluir → missão/loja → chefe (GDD §3).
- [x] **Regras, objetivos, vitória/derrota** — GDD §4; vitória ao matar o chefe, derrota com HP 0 (testado).
- [x] **Progressão, dificuldade e balanceamento** — níveis 1–20, XP `50+40×nv`, inimigos nível 1–8 por distância, fórmulas e tabelas no GDD §6–9.
- [x] **Game Design Document (GDD)** — `GDD.md` completo, com decisões registradas.

## 2. Programação (núcleo)
- [x] **Engine/linguagem e estrutura do projeto** — Godot 4.4.1 / GDScript, autoloads e pastas organizadas (`README.md`).
- [x] **Game loop, cenas e máquina de estados** — `scripts/main.gd` com estados menu, seleção, jogo, pausa, game over, vitória e telas secundárias; testado no smoke test.
- [x] **Input (teclado, mouse, touch, controle)** — teclado, mouse e toque (botões + joystick virtual) funcionam; **gamepad implementado** (`scripts/autoload/input_setup.gd`): ações no `InputMap` (move_left/right/up/down, attack, interact, potion, pause, skill_1..skill_8), eixos analógicos do analógico esquerdo (deadzone 0,25, velocidade proporcional) e D-pad, botões A/X/Y/B/LB/RB/LT/RT/L3/R3/Back/Start mapeados; **navegação de menus por gamepad** (D-pad/setas move o foco, A ativa) e **remapeamento de teclas** pelo jogador; convive com teclado/mouse/touch (testado em `tests/feature_runner.tscn` e `tools/verify_ui.sh`).
- [x] **Física e colisões** — `CharacterBody2D` do jogador, `StaticBody2D` em árvores/rochas/castelo/NPCs/santuários, limites do mapa (testado no mundo).
- [x] **Câmera (seguir, limites, zoom, shake)** — `Camera2D` suavizada, zoom 1,15×, limites 4096×2816, shake configurável.
- [x] **Movimento do jogador e mecânicas principais** — movimento 8 direções (WASD/setas/joystick), ataque, 8 habilidades, poção, interação.
- [x] **IA de inimigos/NPCs e pathfinding** — IA de vagar/perseguir/atacar, atordoado, aggro do chefe; sem A* (campo aberto, decisão registrada no GDD §9).
- [x] **Sistema de combate/dano/vida** — `Combat` + `Player` + `Enemy`, crítico, defesa, escudo, cura, 8 tipos de habilidade; testes unitários passando.
- [x] **Itens, inventário, loot, economia** — poções, moedas, cristais, baús, drops, loja com 3 itens e upgrades permanentes.
- [x] **Diálogos, quests, eventos** — diálogos do Ancião e do Mercador, missão de 8 abates com recompensa, toasts e conquistas.
- [x] **Save/load e persistência** — `SaveManager` (save.json, settings.cfg, records.json), autosave 20 s, salvar manual, restaurar mundo; testado.
- [x] **Gerador/editor de fases (tilemap)** — `World._generate_map()` determinístico em `TileMapLayer` 64×44 com tileset 4×2.

## 3. Arte
- [x] **Estilo visual e paleta** — 2D medieval, ouro/madeira escura, fontes Cinzel + EB Garamond (GDD §14).
- [x] **Sprites e animações (idle, andar, atacar, morrer)** — folhas 6×4 (6 quadros por animação) em `assets/animations/` para os 50 heróis (`heroes/hero_01..50.png`, célula 64×64) e os 4 inimigos (`enemies/{slime,wolf,skeleton,boss}.png`, células 96×96 e 160×160), geradas por `tools/gen_animations.py` a partir dos retratos; `Player` e `Enemy` usam `AnimatedSprite2D` com `SpriteFrames` montado por `SpriteAnim` (`scripts/game/sprite_anim.gd`), alternando idle/walk/attack/death em jogo (testado em `tests/feature_runner.tscn`).
- [x] **Tilesets e cenários, parallax** — tileset 4×2, lago, praia, bosque, pátio e caminhos; **parallax real** com 3 camadas `Parallax2D` tileáveis 1024×1024 (`assets/parallax/far_haze.png`, `mid_shade.png`, `near_mist.png`) e scroll_scale 0,2/0,45/0,75 (medido: com a câmera andando 384 px, as camadas andaram 307,2/211,2/96,0 px; `tests/feature_runner.tscn`).
- [x] **Efeitos visuais (partículas, hit, magia)** — anéis expansivos por tipo de habilidade, flash de impacto, números de dano flutuantes, tremor de tela e **partículas CPUParticles2D** em impactos, habilidades (Dano, Ultimate, Defesa, Cura, Controle, Invocação, summon), cura, loot, santuários e level up; testado no build (verify_ui e feature_runner).
- [x] **Ícones de itens e habilidades** — 400 ícones de habilidade 128×128 + poção, moeda, espada, escudo, cristal.
- [x] **Interface (HUD, menus, botões, fontes)** — construída em código, 1280×720, responsiva com `canvas_items`/`expand`.
- [x] **Logo e arte de capa/loja** — capa `assets/ui/menu_bg.png` (1392×752), título estilizado no menu, ícone `icon.svg`; retratos 72×72.

## 4. Áudio
- [x] **Trilha por cena (menu, fase, chefe)** — `menu.wav`, `field.wav`, `boss.wav` em loop; troca automática perto do chefe.
- [x] **Efeitos sonoros (passos, golpes, UI)** — ui, hit, hurt, coin, skill, step, levelup, victory, gameover.
- [x] **Mixagem e controle de volume** — buses Music/SFX, sliders 0–100% nas Opções, persistidos.

## 5. Interface e experiência
- [x] **Menu principal, pausa, opções, créditos** — todos implementados e exercitados no smoke test.
- [x] **Tutorial/onboarding** — painel na primeira partida com controles e objetivo; não reaparece depois.
- [x] **Telas de game over e vitória** — com estatísticas, tentar novamente/jogar de novo e menu principal.
- [x] **Configurações (áudio, controles, idioma)** — música, efeitos, PT/EN, tremor de tela, números de dano; **remapeamento de teclas** por ação no painel de Opções (persistido em settings.cfg via `SaveManager` e aplicado por `GameInput`), controles exibidos no tutorial.
- [x] **Feedback visual/sonoro e acessibilidade** — toasts, números de dano, anéis, sons; botões grandes, alto contraste, opções de tremor/números de dano, idiomas e volume.

## 6. Conteúdo
- [x] **Fases/mapas, chefes, inimigos** — 1 mapa aberto, 4 tipos de inimigo (3 comuns + chefe), 3 santuários, 6 baús, 2 NPCs.
- [x] **Textos, história, localização (idiomas)** — `Loc` com ~120 chaves em PT e EN; história na intro do Ancião e nos créditos.
- [x] **Conquistas, ranking** — 6 conquistas e ranking local (vitórias, melhor tempo, maior nível).

## 7. Qualidade e performance
- [x] **Testes de jogabilidade e bugs** — `data_test.mjs` (dados), `test_runner.tscn` (lógica/mundo), `smoke_runner.tscn` (UI e fluxos), `screenshot_runner.tscn` (15 telas renderizadas) e `ui_verify_runner.tscn` via `tools/verify_ui.sh` (verificação automática de layout: 4 execuções, 256 telas, 21 188 nós, 0 violações; auto-teste 4/4); todos passando em 18/12/2026. Defeitos visuais encontrados foram corrigidos (ver CHANGELOG 1.0.1 e 1.0.2).
- [x] **Otimização (FPS, memória, tamanho)** — medição real em 18/12/2026 (`tools/measure_perf.sh --seconds=12`, Xvfb + Mesa llvmpipe, OpenGL 4,5 por software, 1280×720, chefe + 12 inimigos, movimento e habilidades): FPS médio **20,3** (mín. 7,8, 1% baixo 11,5, máx. 29,5; 204 quadros em 10,07 s), memória estática do Godot **39,0 MB** (pico 39,1 MB), RSS do processo **487,6 MB**, 502 nós, 2 894 objetos, 0 órfãos. Peso do pacote reduzido: folhas de pixels não usadas (≈122 MB) removidas; dados agora usam as folhas de animação geradas (≈6 MB). Restante vem dos retratos e ícones (GDD §17).
- [~] **Testes em vários dispositivos/resoluções** — renderização e layout verificados automaticamente em 1280×720 e retrato 720×1280 (PT e EN) e capturas em 960×540, sob Xvfb + Mesa llvmpipe; **falta testar em aparelho Android real** e em telas muito pequenas.

## 8. Publicação
- [x] **Build e empacotamento (Web, PC, Android)** — Linux (`builds/linux/CoroaDeEldergard.x86_64`), Windows (`builds/windows/CoroaDeEldergard.exe`), Web (`builds/web/index.html`, exportado com a build padrão não-Mono do Godot 4.4.1) e Android (`builds/android/CoroaDeEldergard.apk`, assinado em debug e verificado como APK válido).
- [~] **Página da loja, screenshots, trailer** — textos PT/EN, ficha técnica, ícone 512, banner 1024×500 e **16 screenshots reais** em `store/screenshots/` (1280×720, incluindo `13_boss_fight.png` da luta contra o chefe, mais conjuntos em 960×540 e 720×1280), incorporados em `STORE.md`; **trailer em vídeo ainda pendente**.
- [x] **Política de privacidade, licenças, ícone** — `PRIVACY.md`, `LICENSES.md`, `icon.svg` e capa.
- [~] **Analytics, monetização (anúncios/compras), atualizações** — decisão: jogo offline, sem anúncios/compras/analytics (GDD §19); atualizações via CHANGELOG + CI. *Integração de anúncios/analytics não feita por escolha de design.*

## Verificação automática de layout (18/12/2026)

Comando único: `tools/verify_ui.sh` (roda o jogo de verdade sob Xvfb + Mesa llvmpipe; `tests/ui_verify_runner.gd`). Percorre 64 telas por execução (menu, seleção dos 50 heróis + detalhes de cada um dos 50 heróis, tutorial, gameplay, pausa, opções, diálogo do Ancião, loja do Mercador, game over, vitória, conquistas, ranking, créditos) em **1280×720 e 720×1280**, em **PT e EN**, e falha indicando nó e medida quando encontra:

- (a) imagem em branco/uniforme (mede cores e pixels de tinta) ou texto esperado ausente;
- (b) Control visual fora do viewport, fora da área segura (4 px) ou fora do container;
- (c) texto cortado, truncado ou maior que o recipiente (medido com a fonte real, em Label/Button/CheckButton/OptionButton);
- (d) sobreposição entre dois controles com texto visível.

Resultado final: **4 execuções, 256 telas, 21 188 nós checados, 0 violações**. `tools/verify_ui.sh --self-test` injeta 4 violações (overflow, truncate, overlap, blank) e todas são detectadas (4/4).

Primeira execução acusou 61 violações reais (Labels de largura total encostando na borda: título da seleção de heróis, avisos flutuantes e títulos de Conquistas/Ranking/Créditos); todas corrigidas com margem lateral de 16 px e as capturas foram regeneradas.

Em um clone limpo (`git clone` de `origin/main`, sem `.godot/`) o script detecta a falta do cache e roda `godot --headless --import` antes de verificar; por isso `test_runner`, `smoke_runner` e a verificação funcionam do zero. Validado em 18/12/2026 a partir de um clone novo: verify (256 telas, 21 188 nós, 0 violações), self-test 4/4 e os três testes passando.

## Verificação visual (18/12/2026)

O jogo foi renderizado de verdade com Xvfb (display virtual) + Mesa llvmpipe, driver OpenGL 4.5, sem `--headless`. Capturas em `store/screenshots/`:

- Desktop 1280×720: menu, seleção de heróis (2 heróis), tutorial, gameplay (2 momentos), pausa, opções, diálogos (Ancião e Mercador), game over, vitória, conquistas, ranking, créditos.
- Janela menor 960×540: seleção, gameplay, opções.
- Retrato de celular 720×1280: menu, seleção, gameplay, pausa, opções, game over, vitória.

Defeitos visuais corrigidos após revisar as imagens: texto das barras de HP/SP/MP/XP cortado e com contraste ruim; painel de detalhes do herói transbordando para fora da tela (3ª coluna + painel largo demais) e lista de habilidades cortada; painel de pausa aparecendo atrás das opções; HUD aparecendo atrás de game over/vitória; caixa de idioma sem estilo. Log de renderização sem erros de script.

## Entregáveis finais
- Jogo jogável: sim (Godot 4.4.1, builds Linux e Android).
- Lista de concluídos/pendentes: este arquivo + GDD §20 (pendências: trailer em vídeo, Android real, publicação em loja, assinatura de release Android, tamanho do pacote).
- Instruções para rodar e publicar: `README.md` e `STORE.md`.

## Verificação de recursos (18/12/2026)

- **Gamepad** (`tests/feature_runner.tscn`): analógico esquerdo move com velocidade proporcional (meia inclinação 96,2 px/s; inclinação total 186,7 px/s, `move_speed` 175,0 com aceleração); botões A (ataque), X (habilidade 1), Y (poção), B (interagir/fechar diálogo), Start (pausa) e teclado (Espaço) funcionam.
- **Animações quadro a quadro**: herói e inimigos (slime, lobo, esqueleto, chefe) com `idle`, `walk`, `attack` e `death`, 6 quadros cada, ativas em jogo (geradas por `tools/gen_animations.py`).
- **Parallax**: 3 camadas `Parallax2D` (scroll_scale 0,2/0,45/0,75); com a câmera andando 384 px, as camadas andaram 307,2/211,2/96,0 px.
- **FPS e memória** (`tools/measure_perf.sh --seconds=12`, Xvfb + Mesa llvmpipe, OpenGL 4,5 por software, 1280×720, chefe + 12 inimigos, movimento e habilidades): FPS médio **20,3** (mín. 7,8, 1% baixo 11,5, máx. 29,5; 204 quadros em 10,07 s); memória estática do Godot **38,8 MB** (pico 38,9 MB); RSS do processo **485,4 MB**; 504 nós, 3 105 objetos, 0 órfãos. Sem GPU no sandbox, o FPS é limitado pela rasterização por CPU.
- **Screenshot real do chefe**: `store/screenshots/13_boss_fight.png` (1280×720), gerada pelo jogo rodando.
