# PROJECT PROGRESS — Coroa de Eldergard Expansion

## Current State (snapshot: audit commit)
- Godot 4.4.1, GDScript, 50 characters, 400 skills, 1 map (64×44 tiles)
- 1 quest (kill 8 wolves), 1 boss, 3 shrines, 6 chests
- Systems: combat, save/load, UI, gamepad, parallax, particles, audio
- Exported: Linux, Windows, Web (standard build), Android debug

## Expansion Phases

### FASE 00 — AUDIT (concluído)
[✓] Analisar o projeto completo
[✓] Identificar todos os sistemas existentes
[✓] Identificar os 50 personagens e suas classes/atributos/habilidades/arte/anim
[✓] Identificar a fase atual (1 mapa, 1 quest, 1 boss)
[✓] Identificar mapas e cenas (scenes/main.tscn)
[✓] Identificar sistemas incompletos (mundo expandido, dungeons, towers, post-game)
[✓] Identificar bugs (a verificar durante expansão)
[✓] Criar backup (commit audit)
[✓] Criar planejamento de expansão (este documento)
\nFASE 01 — ESTRUTURA DO MUNDO (em andamento)
[✓] Criar gerenciamento de mapas (estrutura de regiões adicionada em world.gd)
[✓] Criar transição entre regiões (funções change_region, _load_region_map implementadas)
[✓] Criar mapa mundial (constantes de região e portais definidas)
[✓] Criar sistema de desbloqueio de capítulos/regiões (current_region tracking)
[✓] Criar pontos de teletransporte (portais definidos por região)
[✓] Implementar salvamento de localização por região (build_save/_restore adaptados)
\nFASE 02 — CAMPANHA (próxima após FASE 01 consolidada)
[ ] Desenvolver os 10 capítulos com histórias próprias
[ ] Criar mapas exclusivos por capítulo
[ ] Criar missões principais e secundárias por capítulo
[ ] Criar NPCs com diálogos por capítulo
[ ] Criar eventos narrativos por capítulo
[ ] Criar chefes de capítulo com padrões de combate próprios
[ ] Criar conclusão da campanha e desbloqueio do próximo capítulo

### FASE 01 — ESTRUTURA DO MUNDO (próximo)
[ ] Criar gerenciamento de mapas (transição entre regiões)
[ ] Criar mapa mundial
[ ] Criar sistema de desbloqueio de capítulos/regiões
[ ] Criar pontos de teletransporte (fast travel)
[ ] Implementar salvamento de localização por região
[ ] **Testar**: transição entre mapa base e nova região funciona

### FASE 02 — CAMPANHA (próxima após FASE 01)
[ ] Desenvolver os 10 capítulos com histórias próprias
[ ] Criar mapas exclusivos por capítulo
[ ] Criar missões principais e secundárias por capítulo
[ ] Criar NPCs com diálogos por capítulo
[ ] Criar eventos narrativos por capítulo
[ ] Criar chefes de capítulo com padrões de combate próprios
[ ] Criar conclusão da campanha e desbloqueio do próximo capítulo

### FASE 03 — SANDBOX (após FASE 02)
[ ] Expandir regiões: florestas, planícies, montanhas, desertos, congeladas, pântanos
[ ] Criar cavernas e ruínas
[ ] Criar cidades e vilarejos
[ ] Criar templos
[ ] Criar áreas secretas
[ ] Implementar exploração livre
[ ] Implementar coleta de recursos
[✓] Criar eventos aleatórios por região
[ ] Implementar recursos renováveis

### FASE 04 — DUNGEONS (após FASE 03)
[ ] Criar 20 dungeons diferentes
[ ] Cada dungeon: entrada própria, ambientação exclusiva, monstros, salas, corredores, armadilhas, baús, mini chefes, chefe principal
[ ] Criar portais distribuídos pelo mundo
[ ] Implementar retorno automático à localização de origem após concluir/abandonar dungeon
[ ] Testar entrada e saída em todas as dungeons

### FASE 05 — CONTEÚDO E PROGRESSÃO (após FASE 04)
[ ] Expandir monstros por bioma/região/ capítulos/dificuldade/raridade
[ ] Expandir equipamentos (armas, armaduras, acessórios, materiais, poções, pedras de evolução, itens especiais)
[ ] Expandir habilidades (mantendo 50 personagens × 8 habilidades cada = 400 totais)
[ ] Expandir missões (principais, secundárias, exploração, caça, coleta, escolta, dungeon, personagens, diárias, semanais)
[ ] Expandir crafting
[ ] Expandir recompensas

### FASE 06 — ENDGAME (após FASE 05)
[ ] Criar Torre dos Desafios
[ ] Criar Torre Infinita
[ ] Criar Arena de Combate
[ ] Criar Masmorras de sobrevivência
[ ] Criar desafios individuais
[ ] Criar chefes mundiais
[ ] Implementar progressão de dificuldade e recompensas por desempenho

### FASE 07 — FINALIZAÇÃO
[ ] Revisar campanha (10 capítulos completos)
[ ] Revisar todas as regiões e biomas
[ ] Revisar os 50 personagens (progressão, evolução, despertar, equipamentos)
[ ] Revisar todas as dungeons (20 funcionais)
[ ] Revisar todas as missões (tipos implementados e funcionais)
[ ] Revisar inventário e equipamentos
[ ] Revisar interfaces (HUD, menus, novas telas)
[ ] Revisar salvamento (por região + global)
[ ] Revisar desempenho (FPS, memória com novo conteúdo)
[ ] Preparar versão final e checklist completo

## Critério de Conclusão
- Campanha principal jogável do início ao fim (10 capítulos)
- Todos os capítulos implementados
- Todas as regiões acessíveis conforme progressão
- Dungeons funcionais (20+)
- Sistema de teletransporte funcional
- 50 personagens preservados e utilizáveis
- Sistemas de combate e progressão integrados
- Missões funcionais (todos os tipos)
- Conteúdo pós-jogo disponível
- Salvamento funcionando (global + por região)
- Nenhum erro crítico conhecido
- Testes de regressão aprovados

## Arquivos Criados / Modificados (em andamento)
- PROJECT_PROGRESS.md (este arquivo)
- scripts/game/world.gd (modificado para suportar múltiplos mapas/regiões)
- scripts/game/player.gd (modificado para progressão expandida)
- scripts/main.gd (adicionado seleção de capítulo/região)
- data/characters.json (expansão mantendo 50 personagens)
- data/habilidades.json (mantendo 400 habilidades)
- .github/workflows/build.yml (mantido)

## Testes Automatizados (para manter passando)
- `node tests/data_test.mjs` — DADOS TEST OK (50 personagens, 400 habilidades)
- `godot --headless --path . res://tests/test_runner.tscn` — GODOT TESTS OK
- `godot --headless --path . res://tests/smoke_runner.tscn` — SMOKE TESTS OK
- `godot --headless --path . res://tests/feature_runner.tscn` — FEATURE TESTS OK (gamepad, animações, parallax, chefe)
- `tools/verify_ui.sh` — Layout verificado (256 telas, 21188 nós, 0 violações)

## Blocoers Conhecidos
- Testes em aparelho Android real e telas muito pequenas
- Trailer em vídeo
- Publicação em loja (conta/chaves do desenvolvedor)
- Assinatura de release Android e geração de AAB
- Tamanho do pacote com novo conteúdo

## Próximos Passos Imediatos
1. Fase 01: Criar estrutura de gerenciamento de mapas e transição entre regiões
2. Testar que o jogador pode sair do mapa base para uma nova região
3. Marcar FASE 01 como concluída
4. Continuar para FASE 02 (campanha)
---

## Checklist — Modos de Desafio (Arena, Dungeon, Torre)

### Diagnóstico
- [x] Confirmado: arena, dungeon e torre reutilizavam o mapa base; apenas moviam o jogador para um ponto (teleporte no mesmo mapa).
- [x] Dungeon já reconstruía o layout, mas na mesma faixa de tiles do mapa base.
- [x] Torre e arena não reconstruíam layout: apenas limpavam inimigos, spawnnavam novos e moviam o jogador.

### Correções aplicadas
- [x] Adicionadas regiões dedicadas: REGION_DUNGEON, REGION_ARENA, REGION_TOWER (linha 2 do mapa).
- [x] enter_dungeon: snapshot + layout dedicado + música "dungeon" + gravação de active_mode.
- [x] enter_tower: snapshot + layout dedicado (_build_tower_layout) + música "tower" + gravação de active_mode.
- [x] enter_arena: snapshot + layout dedicado (_build_arena_layout) + música "arena" + gravação de active_mode.
- [x] exit_dungeon, exit_tower, exit_arena: restauram snapshot, voltam ao portal da região anterior, restauram música.
- [x] build_save/_restore: salvam/restauram active_mode, active_dungeon, active_tower, active_arena_wave.
- [x] region_manager: novas regiões com nomes, música, portais e desbloqueio.

### Vinculação aos serviços
- [x] region_manager: regiões dungeon/arena/tower registradas.
- [x] save_manager: estado dos modos persistido em save.json.
- [x] audio_manager: música por modo (dungeon/arena/tower) via play_music.
- [x] game_data: inimigos por nível/bioma reutilizados (get_enemy_for_level, get_enemy_for_biome).
- [x] loc: nomes localizados via REGION_NAMES e estruturas do hub.

### Pendências (concluídas em 20/12/2026)
- [x] Gerar mapas exclusivos por dungeon (20) com ambientação por bioma. — `_build_dungeon_layout` limpa o mapa (tudo parede) antes de abrir salas/corredores; `_dungeon_theme(id)` cicla 11 biomas, `_dungeon_floor_tile(theme)` escolhe o piso, o piso e a parede são do layout; 20 layouts distintos (seed por dungeon) e nível 1–10 por dungeon.
- [x] Gerar 100 andares da Torre com dificuldade crescente. — `_build_tower_layout` (mapa exclusivo, salas + corredores em L + nichos), `tower_enemy_level` 1–20 (cresce a cada 5 andares), `tower_enemy_count` 5–14, guardião elite a cada 10 andares, bioma/tint a cada 10 andares; 100 layouts distintos.
- [x] Gerar 50 ondas da Arena com padrões de inimigos. — `_build_arena_layout` (mapa exclusivo, 3 formas, pilares por onda, centro livre), `arena_pattern_for` em ciclo de 5 (enxame, variado, ágeis, mortos-vivos, elite com mini-chefe), `arena_enemy_level` 1–17, `_arena_wave_kinds`; 50 layouts distintos.
- [x] Implementar retorno automático à localização de origem após concluir/abandonar. — `_mode_return_pos` guardado ao entrar; `_end_mode` devolve o jogador ao ponto exato de origem; ao concluir (chefe da dungeon, última morte da torre/arena) a saída é automática; botão "Sair do desafio" no menu de pausa (só dentro de um modo) abandona e volta à origem.
- [x] Testar entrada e saída em todos os modos. — `tests/challenges_runner.tscn`: 20 dungeons, 100 andares e 50 ondas (entrada, layout, piso, inimigos no chão, chefes, padrões, conclusão, recompensa, conquistas, saída para a origem, mapa base restaurado, salvar/continuar dentro do modo, botão de pausa).
- [x] Vincular conquistas e recompensas por modo. — conquistas `ach_dungeon`, `ach_tower`, `ach_arena` (PT/EN); recompensas de ouro/XP da dungeon (com bônus do chefe), torre e arena; toasts localizados `dungeon_clear`/`dungeon_clear_boss`.

### Correções desta rodada (20/12/2026)
- [x] Inimigos de dungeon/torre/arena nasciam em tiles aleatórios do mapa inteiro (dentro de paredes); agora usam `_random_floor_pos` (células de chão do layout).
- [x] Mapa base (praça, estruturas, NPCs, baús, árvores) aparecia por cima da dungeon/torre/arena; agora os nós do mapa base são escondidos ao entrar e restaurados ao sair, e a interação com NPCs/estruturas/baús fica desligada no modo.
- [x] A dungeon não limpava o mapa base antes de desenhar salas; agora preenche tudo com parede e abre salas com folga (sem sobreposição) e corredores em L; o jogador nasce no centro da primeira sala e o chefe na última.
- [x] `enter_arena`/`enter_tower`/`enter_dungeon` não zeravam os outros modos; agora `active_dungeon`, `active_tower` e `current_arena_wave` são mutuamente exclusivos, e `current_region`/música seguem o modo.
- [x] Música da região era trocada por "field" ao sair de perto do chefe dentro da dungeon; agora volta para a música do modo/região (`_current_region_music`).
- [x] Ao limpar onda/andar o jogador ficava preso no layout sem saída; agora recebe a recompensa, libera a próxima onda/andar e volta automaticamente à origem.
- [x] Salvar e continuar dentro de dungeon/torre/arena restaurava o modo pela metade; agora `setup` retoma o modo (`_resume_active_mode`) com layout, inimigos e ponto de origem salvos.
- [x] Chefe do mapa base era recriado ao sair de um modo mesmo depois de derrotado; agora `_spawn_enemies` não cria o chefe se `boss_defeated`.
- [x] HUD mostra o objetivo do modo atual (`objective_dungeon`, `objective_tower`, `objective_arena`).

### Verificação (20/12/2026)
- `tests/challenges_runner.tscn`: CHALLENGES TESTS OK (20 dungeons, 100 andares, 50 ondas, conclusão, recompensas, conquistas, salvar/continuar, botão de saída).
- `node tests/data_test.mjs`, `tests/test_runner.tscn`, `tests/smoke_runner.tscn`, `tests/profile_cards_runner.tscn`: OK.
- `tools/verify_ui.sh`: 4 execuções, 264 telas, 23 404 nós, 0 violações.
