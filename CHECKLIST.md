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
- [~] **Input (teclado, mouse, touch, controle)** — teclado, mouse e toque (botões + joystick virtual) funcionam; **gamepad não implementado**.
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
- [~] **Sprites e animações (idle, andar, atacar, morrer)** — sprites de heróis, inimigos e objetos presentes; movimento por posição, virar sprite, flash de dano e efeitos; **sem animações quadro a quadro**.
- [~] **Tilesets e cenários, parallax** — tileset 4×2, lago, praia, bosque, pátio e caminhos; **parallax não implementado** (câmera top-down).
- [x] **Efeitos visuais (partículas, hit, magia)** — anéis expansivos por tipo de habilidade, flash de impacto, números de dano flutuantes e tremor de tela (partículas não usadas).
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
- [x] **Configurações (áudio, controles, idioma)** — música, efeitos, PT/EN, tremor de tela, números de dano; controles exibidos no tutorial.
- [x] **Feedback visual/sonoro e acessibilidade** — toasts, números de dano, anéis, sons; botões grandes, alto contraste, opções de tremor/números de dano, idiomas e volume.

## 6. Conteúdo
- [x] **Fases/mapas, chefes, inimigos** — 1 mapa aberto, 4 tipos de inimigo (3 comuns + chefe), 3 santuários, 6 baús, 2 NPCs.
- [x] **Textos, história, localização (idiomas)** — `Loc` com ~120 chaves em PT e EN; história na intro do Ancião e nos créditos.
- [x] **Conquistas, ranking** — 6 conquistas e ranking local (vitórias, melhor tempo, maior nível).

## 7. Qualidade e performance
- [x] **Testes de jogabilidade e bugs** — `data_test.mjs` (dados), `test_runner.tscn` (lógica/mundo), `smoke_runner.tscn` (UI e fluxos), `screenshot_runner.tscn` (15 telas renderizadas) e `ui_verify_runner.tscn` via `tools/verify_ui.sh` (verificação automática de layout: 4 execuções, 256 telas, 21 188 nós, 0 violações; auto-teste 4/4); todos passando em 18/12/2026. Defeitos visuais encontrados foram corrigidos (ver CHANGELOG 1.0.1 e 1.0.2).
- [~] **Otimização (FPS, memória, tamanho)** — decisões de performance no GDD §17; **FPS/memória não medidos** (renderização por software, llvmpipe). Peso do pacote (~200–270 MB por build) dominado pelos sprites originais dos 50 heróis.
- [~] **Testes em vários dispositivos/resoluções** — renderização e layout verificados automaticamente em 1280×720 e retrato 720×1280 (PT e EN) e capturas em 960×540, sob Xvfb + Mesa llvmpipe; **falta testar em aparelho Android real** e em telas muito pequenas.

## 8. Publicação
- [x] **Build e empacotamento (Web, PC, Android)** — Linux (`builds/linux/CoroaDeEldergard.x86_64`), Windows (`builds/windows/CoroaDeEldergard.exe`), Web (`builds/web/index.html`) e Android (`builds/android/CoroaDeEldergard.apk`, assinado em debug e verificado com apksigner).
- [~] **Página da loja, screenshots, trailer** — textos PT/EN, ficha técnica, ícone 512, banner 1024×500 e **15 screenshots reais** em `store/screenshots/` (1280×720, mais conjuntos em 960×540 e 720×1280), incorporados em `STORE.md`; **trailer em vídeo ainda pendente**.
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
- Lista de concluídos/pendentes: este arquivo + GDD §20 (pendências: trailer, chefe em screenshot, animações quadro a quadro, gamepad, Android real, publicação em loja).
- Instruções para rodar e publicar: `README.md` e `STORE.md`.
