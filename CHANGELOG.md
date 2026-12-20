# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/).

## [1.0.6] — 2026-12-20

### Adicionado
- **6 regiões jogáveis** (`world.gd`, `RegionManager` ligado ao jogo): floresta, planícies, montanhas, deserto, gelo e pântano, com portal no pátio, portal de saída, layout único, piso do bioma, lagos/obstáculos, vegetação e pedras decorativas com colisão.
- **Marcos por região**: vila (cura, vigor e poção), templo (viagem rápida + 50 XP), portal de masmorra, caverna (guardiões), ruínas (loot) e área secreta (chefe secreto).
- **Mapa do Mundo** na pausa: progresso de abates, templo e botão de viagem rápida; **desbloqueio** da próxima região a cada 8 abates.
- **Recursos renováveis**: 6+ nós garantidos por região + recursos do `RegionManager`; respawn em 45 s.
- **Itens e equipamentos** (`scripts/game/item_db.gd`): 45+ itens (armas, armaduras, acessórios, materiais, poções, pedras de evolução, itens especiais), 3 slots de equipamento e 24 receitas de forja.
- **Tela de Inventário** na pausa: atributos, equipar/desequipar, usar poções e forjar.
- **17 missões** (`scripts/game/quest_db.gd`): principal, secundária, exploração, caça, coleta, escolta (viajante segue até o portal), masmorra, personagem, diária (24 h) e semanal (7 dias); **tela de Missões** na pausa.
- **Raridade de inimigos**: normal, elite e rara, com atributos, tint e escala próprios.
- **Endgame**: Torre Infinita (andares sem fim), Masmorra de Sobrevivência (ondas sem fim), Desafio Individual por herói (50), chefes mundiais (1 por região), chefes secretos com itens exclusivos reais e bônus por desempenho (até +50% por rapidez e +25% por luta sem dano, com recorde salvo).
- **Dungeons**: armadilhas de espinhos (3–5) e 2 baús internos por dungeon; portais de dungeon nas regiões.
- **8 conquistas novas** (17 no total) e **130+ textos PT/EN**.
- **9 trilhas de música** (`forest`, `plains`, `mountains`, `desert`, `ice`, `swamp`, `dungeon`, `arena`, `tower`), geradas por `tools/gen_music.py`.
- `tests/expansion_runner.tscn` (incluído no CI), `tests/expansion_shots.tscn` e capturas em `store/screenshots_expansion/`.

### Corrigido
- **Melhorias da loja se perdiam ao subir de nível**: equipamento e melhorias agora entram em `_apply_base`; `swap_character` também os mantém.
- **Save/load não guardava inventário nem equipamento**; agora guarda e restaura (incluindo ataque resultante).
- **Região salva voltava para o ponto errado**: `_resume_active_mode` restaura a origem da região antes de reentrar.
- **Textos com `%` errado** em `tower_infinite_floor` e `hero_challenge_win` (erro de formatação em execução).
- **Nomes das regiões apareciam como chave crua** (`region_1`) no Mapa do Mundo e no HUD; chaves `region_0..6` adicionadas em PT/EN e "Pântano da Veneno" virou "Pântano Venenoso".
- **Jogador nascia ao lado do portal de saída** da região; início movido para a célula (32, 36).
- **Chave `res_collect` ausente** no `loc.gd`.
- **Layout das telas de Desafios e Inventário** (achado ao incluir as telas novas no `verify_ui.sh`): botões de dungeon/andar/onda e de endgame cortavam o texto em retrato; botões de Criar/Equipar cortavam a letra; o painel de Inventário se sobrepunha à barra de habilidades (HUD agora fica oculto nos subpainéis).

### Verificado
- `data_test.mjs`, `test_runner.tscn`, `smoke_runner.tscn`, `profile_cards_runner.tscn`, `challenges_runner.tscn` e `expansion_runner.tscn`: OK.
- `tools/verify_ui.sh`: 4 execuções, 71 telas por execução (284 no total, incluindo Inventário, Missões, Mapa do Mundo e Desafios em PT/EN, 1280×720 e 720×1280), 25 692 nós, 0 violações.
- Capturas reais das telas novas (1280×720) revisadas em `store/screenshots_expansion/`.

## [1.0.5] — 2026-12-20

### Corrigido
- **Dungeons, Torre e Arena funcionam como mapas próprios**: o mapa base (praça, estruturas, NPCs, baús, árvores) é escondido ao entrar e restaurado ao sair; a interação com NPCs/estruturas/baús fica desligada durante o desafio.
- **Inimigos nascem no chão do layout** (`_random_floor_pos`), nunca dentro de paredes; antes dungeon/torre/arena sorteavam posições no mapa inteiro.
- **Dungeon** limpa o mapa para paredes antes de abrir salas (com folga, sem sobreposição), corredores em L, pilares longe do centro; o jogador nasce na primeira sala e o chefe na última; nível e tema variam por dungeon.
- **Fim da onda/andar**: ao limpar, o jogador recebe a recompensa, libera o próximo e volta automaticamente à localização exata de origem (antes ficava preso no layout).
- **Abandonar desafio**: botão "Sair do desafio" no menu de pausa, só dentro de dungeon/torre/arena; volta à origem.
- **Salvar e continuar dentro do modo** restaura o layout, os inimigos e o ponto de origem (`_resume_active_mode`, `mode_return_pos`).
- Modos são mutuamente exclusivos (`active_dungeon`, `active_tower`, `current_arena_wave`), música do modo é mantida ao se afastar do chefe e o chefe do mapa base não renasce depois de derrotado.

### Adicionado
- **20 dungeons** com layout exclusivo e ambientação por bioma (tema, piso, monstros com tint), chefes/mini-chefes e níveis 1–10.
- **100 andares da Torre** com layouts distintos, dificuldade crescente (nível 1–20, 5–14 inimigos) e guardião elite a cada 10 andares.
- **50 ondas da Arena** com 5 padrões em ciclo (enxame, variado, ágeis, mortos-vivos, elite), nível 1–17 e layouts distintos.
- Conquistas `ach_dungeon`, `ach_tower`, `ach_arena`, textos localizados de conclusão (`dungeon_clear`, `dungeon_clear_boss`, `exit_challenge`, `challenge_abandoned`, objetivos do HUD) em PT/EN.
- HUD mostra o objetivo do modo atual (dungeon, andar da torre ou onda da arena).
- Teste `tests/challenges_runner.tscn` (incluído no CI).

### Verificado
- `tests/challenges_runner.tscn`: OK; `data_test.mjs`, `test_runner.tscn`, `smoke_runner.tscn` e `profile_cards_runner.tscn`: OK.
- `tools/verify_ui.sh`: 4 execuções, 264 telas, 23 404 nós, 0 violações.

## [1.0.4] — 2026-12-18

### Adicionado
- **Suporte a gamepad** (`scripts/autoload/input_setup.gd`, autoload `GameInput`): ações no `InputMap` para teclado, mouse, toque e controle; eixos analógicos do analógico esquerdo (deadzone 0,25, velocidade proporcional à inclinação) e D-pad, botões A/X/Y/B/LB/RB/LT/RT/L3/R3/Back/Start; convive com os controles existentes (testado em `tests/feature_runner.tscn`).
- **Animações quadro a quadro**: `tools/gen_animations.py` gera folhas 6×4 (6 quadros por animação) em `assets/animations/` para os 50 heróis (`heroes/hero_01..50.png`, célula 64×64) e os 4 inimigos (`enemies/{slime,wolf,skeleton,boss}.png`, células 96×96/160×160), a partir dos retratos. `Player` e `Enemy` usam `AnimatedSprite2D` com `SpriteFrames` montado por `SpriteAnim` (`scripts/game/sprite_anim.gd`), alternando idle/walk/attack/death em jogo.
- **Parallax real**: `World._build_parallax()` cria 3 camadas `Parallax2D` tileáveis 1024×1024 (`assets/parallax/far_haze.png`, `mid_shade.png`, `near_mist.png`) com scroll_scale 0,2/0,45/0,75.
- **Screenshot real do chefe**: `store/screenshots/13_boss_fight.png` (1280×720), gerada pelo jogo rodando (`tests/screenshot_runner.gd` ganhou o passo de combate contra o chefe).
- **Medição real de FPS e memória**: `tests/perf_runner.tscn` + `tools/measure_perf.sh`; números registrados no GDD §17, README e CHECKLIST (FPS médio 28,6, estática 38,8 MB, RSS 478,2 MB).
- **Teste de recursos em execução real**: `tests/feature_runner.tscn` (gamepad, animações, parallax e chefe) e `tests/perf_runner.tscn`.
- `data_test.mjs` passa a exigir as folhas de animação, as camadas de parallax, o autoload de input, os runners e a captura do chefe.

### Alterado
- GDD §13 (controles) ganha coluna de gamepad e detalhes do analógico; §14 descreve animações quadro a quadro e parallax; §17 registra a medição de FPS/memória; §20 remove os itens concluídos.
- README e CHECKLIST atualizados com os recursos verificados e os números medidos.
- Workflow de CI roda `feature_runner.tscn` e `measure_perf.sh` além da verificação de layout.

### Verificado
- `tools/verify_ui.sh`: 4 execuções, 256 telas, 21 188 nós, 0 violações; self-test 4/4.
- `tests/feature_runner.tscn`: gamepad (meia inclinação 96,2 px/s, inclinação total 175,0 px/s), animações e parallax (307,2/211,2/96,0 px para 384 px de câmera) OK.
- `tools/measure_perf.sh --seconds=12`: FPS médio 28,6 (mín. 14,5, 1% baixo 17,9, máx. 46,6), estática 38,8 MB, RSS 478,2 MB, 494 nós, 3 010 objetos, 0 órfãos.
- `data_test.mjs`, `test_runner.tscn` e `smoke_runner.tscn` continuam passando.

## [1.0.3] — 2026-12-18

### Corrigido
- **Checkout limpo**: `tools/verify_ui.sh` e `tools/capture_screenshots.sh` agora rodam `godot --headless --import` quando não existe `.godot/` (cache de classes `class_name` e assets importados). Sem isso, num clone novo de `origin/main`, `test_runner`, `smoke_runner` e a verificação falhavam com erros de parse (`Identifier "Combat" not declared`, `Could not find type "World"`) e o script de verificação não chegava a rodar.
- README passa a incluir o passo de importação no bloco de testes; `data_test.mjs` exige que `verify_ui.sh` faça a importação.

### Verificado (clone limpo de `origin/main`)
- `tools/verify_ui.sh` parte do zero (sem `.godot/`): importa, roda as 4 execuções e termina com `UI VERIFY TOTAL ... telas=256 ... nos=21188 violacoes=0`.
- `tools/verify_ui.sh --self-test`: 4/4 violações detectadas.
- `data_test.mjs`, `test_runner.tscn` e `smoke_runner.tscn` passam a partir do clone limpo.
- Screenshots em `store/screenshots` (50 arquivos versionados: raiz, `small/` e `mobile/`) conferidos por diff: 19 alterados no commit da correção (1.0.2), incluindo os títulos com margem.

## [1.0.2] — 2026-12-18

### Adicionado
- **Verificação automática de layout da UI**: `tests/ui_verify_runner.gd/.tscn` e `tools/verify_ui.sh` (comando único, roda sob Xvfb + Mesa llvmpipe). Percorre o fluxo real em 1280×720 e 720×1280, em PT e EN (64 telas por execução: menu, seleção dos 50 heróis + detalhes de cada herói, tutorial, gameplay, pausa, opções, diálogos, loja, game over, vitória, conquistas, ranking, créditos) e falha com diagnóstico nomeando o nó e a medida quando encontra:
  - (a) imagem em branco/uniforme (mede cores e pixels de “tinta”) ou texto esperado da tela ausente;
  - (b) Control visual fora do viewport, fora da área segura (4 px) ou fora do container que o abriga;
  - (c) texto cortado, truncado ou maior que o recipiente (medido com a fonte real: Label, Button, CheckButton, OptionButton);
  - (d) sobreposição entre dois controles com texto visível (retângulos de texto desenhados).
- `tools/verify_ui.sh --self-test`: injeta 4 violações conhecidas (overflow, truncate, overlap, blank) e prova que todas são detectadas (4/4).
- Nomes de nós na UI (PlayerPanel, Bar/BarLabel, SkillSlot_N, Hero_01..50, HeroDetailsPanel, ToastLabel, AttackButton etc.) para diagnósticos legíveis.
- Etapa de verificação de layout no workflow de CI.

### Corrigido (violações acusadas pela verificação)
- 61 violações de área segura, todas de Labels que ocupavam a largura toda (x = 0..1280): título da seleção de heróis, ToastLabel (avisos flutuantes) e títulos das telas Conquistas, Ranking e Créditos. Agora têm margem lateral de 16 px e ficam dentro da área segura.
- `data_test.mjs` passa a exigir os arquivos da verificação e as referências em STORE/CHECKLIST/CHANGELOG.

### Verificado
- `tools/verify_ui.sh`: 4 execuções (PT/EN × 1280×720/720×1280), 256 telas, 21 188 nós checados, 0 violações.
- `tools/verify_ui.sh --self-test`: 4/4 violações injetadas detectadas.
- Screenshots em `store/screenshots` (desktop, small e mobile) regenerados após as correções.
- `data_test.mjs`, `test_runner.tscn` e `smoke_runner.tscn` continuam passando.

## [1.0.1] — 2026-12-18

### Adicionado
- `tests/screenshot_runner.gd/.tscn`: renderiza o jogo de verdade e salva 15 telas em PNG (menu, seleção, tutorial, gameplay, pausa, opções, diálogos, game over, vitória, conquistas, ranking, créditos). Aceita `--shots-dir`, `--tag` e `--resolution`.
- `tools/capture_screenshots.sh`: sobe Xvfb + Mesa llvmpipe e gera os conjuntos 1280×720, 960×540 e 720×1280.
- `store/screenshots/` com capturas reais (desktop, janela menor e retrato), `store/icon_512.png` e `store/banner_1024x500.png`.
- Chaves de localização PT/EN `crit_short` e `speed_short`.

### Corrigido (defeitos achados nas imagens renderizadas)
- HUD: texto de HP/SP/MP/XP cortado e sem contraste nas barras. Barras mais altas (22/20/20/18 px), cores mais escuras, fonte centralizada com sombra e sem contorno grosso.
- Seleção de heróis: painel de detalhes transbordava para fora da tela em 1280×720 (botões 262 px, painel 410 px) e a lista de 8 habilidades ficava cortada. Layout compactado (retrato 92 px, ícones 34 px, texto 11 px) e atributos em duas linhas; as 8 habilidades aparecem inteiras.
- Opções: painel de pausa aparecia por trás do painel de opções; agora é fechado ao abrir as opções e reconstruído ao voltar. Seletor de idioma recebeu o estilo dos demais botões.
- Game over e vitória: HUD (barras, slots, botões) aparecia atrás do overlay; agora é ocultado.
- Rótulo de bloqueio das habilidades com fonte 11 px (mais legível).

### Verificado
- Renderização com Xvfb + Mesa llvmpipe (OpenGL 4.5), sem erros de script no log, em 1280×720, 960×540 e 720×1280.
- `data_test.mjs`, `test_runner.tscn` e `smoke_runner.tscn` continuam passando.

## [1.0.0] — 2026-12-18

### Adicionado
- Jogo **Coroa de Eldergard** em Godot 4.4.1: mundo 64×44 tiles, câmera com limites e shake, 50 heróis jogáveis e 400 habilidades.
- Combate com ataque básico, 8 tipos de efeito de habilidade, crítico, defesa, escudo, cura, atalhos 1–8, recarga e desbloqueio por nível.
- Inimigos Slime, Lobo, Esqueleto e chefe Cavaleiro das Sombras, com IA de vaga/persegue/ataca e níveis por distância.
- Missão do Ancião, loja do Mercador, 3 santuários, 6 baús, loot (moedas, poções, cristais) e economia.
- Save/load JSON com autosave (20 s) e manual; configurações; conquistas (6); ranking local.
- Interface completa em código: menu, seleção de herói, HUD, pausa, opções (áudio, idioma PT/EN, tremor, números de dano), tutorial, game over, vitória, conquistas, ranking, créditos.
- Joystick virtual e botões de toque para Android; teclado no PC.
- Arte procedural (tileset, sprites, 400 ícones, itens, capa), áudio sintetizado (3 trilhas + 9 efeitos).
- Testes: `tests/data_test.mjs`, `tests/test_runner.tscn`, `tests/smoke_runner.tscn`.
- Exportação Linux e Android (`export_presets.cfg`) e CI GitHub Actions.
- Documentação: GDD, README, CHECKLIST, STORE, PRIVACY, LICENSES.

### Decisões
- Cooldown efetivo `max(1,5; cooldown × 0,25)` e desbloqueio `max(1; round(nível/5))` para adaptar os dados originais à sessão curta.
