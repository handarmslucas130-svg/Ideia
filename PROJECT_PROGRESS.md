# PROJECT PROGRESS — Coroa de Eldergard Expansion

Atualizado em 20/12/2026. Legenda: `[x]` feito e testado · `[~]` parcial (código/dados prontos, mas não ligado ao jogo) · `[ ]` pendente.
A lista só com o que falta está em `PENDENCIAS.md`.

## Estado atual (verificado)
- Godot 4.4.1, GDScript, 50 personagens, 400 habilidades (8 por personagem), 50 cards de perfil (inalterados).
- Mapa base 64×44 com praça central (11 estruturas interativas), 4 tipos de inimigo, 26 inimigos + chefe, 3 santuários, 6 baús, 2 NPCs, 1 missão antiga.
- **6 regiões jogáveis** (floresta, planícies, montanhas, deserto, gelo, pântano) com portais no pátio, 6 marcos cada (vila, templo, portal de masmorra, caverna, ruínas, área secreta), recursos renováveis, chefe mundial, 30+ obstáculos decorativos e spawns/eventos do `RegionManager`.
- **Inventário, equipamentos (arma/armadura/acessório), forja (24 receitas), 45+ itens** e **17 missões** (principal, secundária, exploração, caça, coleta, escolta, masmorra, personagem, diária, semanal).
- **Endgame**: Torre Infinita (sem limite de andares), Masmorra de Sobrevivência (ondas sem fim), Desafio Individual (1 por herói), chefes mundiais (1 por região), chefes secretos (até 3, com itens exclusivos reais) e bônus por desempenho (tempo e sem dano, com recorde salvo).
- Dungeons com **armadilhas de espinhos** e **2 baús internos** por dungeon; portais de dungeon nas regiões.
- **9 trilhas de música novas** (`forest`, `plains`, `mountains`, `desert`, `ice`, `swamp`, `dungeon`, `arena`, `tower`) geradas por `tools/gen_music.py`.
- Modos de desafio anteriores preservados: 20 dungeons, 100 andares da Torre, 50 ondas da Arena; salvar/continuar dentro do modo/região; conquistas por modo (17 no total).
- Exportação: Linux, Windows, Web (build padrão) e Android debug.
- Testes: `data_test.mjs`, `test_runner`, `smoke_runner`, `profile_cards_runner`, `challenges_runner`, `expansion_runner`, `verify_ui.sh` (4 execuções × 71 telas = 284 telas, 0 violações, incluindo as telas novas em PT/EN e nos dois formatos).

## FASE 00 — AUDIT (concluído)
- [x] Analisar o projeto completo.
- [x] Identificar sistemas existentes e incompletos.
- [x] Auditoria da expansão: chaves de idioma PT/EN (paridade + chaves usadas em código), catálogo de itens/receitas/missões, 6 regiões, textos com `%` (3 erros de formatação corrigidos), save/load de inventário/equipamento/região, início do jogador x portal de saída da região, 2 fatos achados nos testes (ver CHANGELOG 1.0.6).

## FASE 01 — ESTRUTURA DO MUNDO (concluído)
- [x] Dados de regiões no autoload `RegionManager` (10 regiões, música, portais, desbloqueio).
- [x] `RegionManager` ligado ao jogo: spawns de bioma (`_load_region_map`), eventos aleatórios (`_check_random_events`), sinais de inimigo/recurso/aviso ligados a `World`.
- [x] Transição real entre regiões: 6 portais no pátio + portal de saída em cada região; mapa base guardado, escondido e restaurado.
- [x] Mapa mundial na pausa: lista das 7 áreas, progresso de abates, templo e botão de viagem rápida.
- [x] Desbloqueio em jogo: 8 abates em uma região liberam a próxima (floresta já liberada no início).
- [x] Viagem rápida: liberada ao ativar o templo de cada região; voltar ao pátio sempre disponível dentro de região.
- [x] Salvar/localizar o jogador por região (posição na região, retorno à origem, marcos, recursos, chefes, missões).
- [x] Teste de transição, desbloqueio, viagem e save/load em `tests/expansion_runner.tscn`.

## FASE 02 — CAMPANHA (pendente)
- [ ] Desenvolver os 10 capítulos com histórias próprias.
- [ ] Criar mapas exclusivos por capítulo.
- [ ] Criar missões principais e secundárias por capítulo.
- [ ] Criar NPCs com diálogos por capítulo.
- [ ] Criar eventos narrativos por capítulo.
- [ ] Criar chefes de capítulo com padrões de combate próprios.
- [ ] Criar conclusão da campanha e desbloqueio do próximo capítulo.

## FASE 03 — SANDBOX (concluído)
- [x] 6 regiões jogáveis: floresta, planícies, montanhas, deserto, gelo, pântano (layouts únicos, piso do bioma, lagos/obstáculos, início e portal de saída garantidos).
- [x] Cavernas e ruínas: marcos interativos (caverna gera guardiões; ruínas dão ouro e item).
- [x] Cidades e vilarejos: vila cura, enche vigor e dá poção de presente.
- [x] Templos: ativam a viagem rápida da região e curam; +50 XP na primeira ativação.
- [x] Áreas secretas: despertam chefe secreto (limite de 3 chefes secretos no total).
- [x] Exploração livre: 6 marcos por região, obstáculos decorativos com colisão, encontros de bioma.
- [x] Coleta de recursos e recursos renováveis: 6+ nós garantidos por região + recursos do `RegionManager`; voltam depois de 45 s.
- [x] Spawns de bioma e eventos aleatórios do `RegionManager` ligados ao jogo (avisos localizados).

## FASE 04 — DUNGEONS (concluído)
- [x] 20 dungeons diferentes, cada uma com layout exclusivo (seed por id), salas com folga, corredores em L e pilares.
- [x] Ambientação por bioma: tema cicla 11 biomas, piso próprio e monstros do bioma com tint; nível 1–10 por dungeon.
- [x] Monstros, mini-chefe e chefe principal por dungeon.
- [x] Entrada pelo Portal das Dungeons, por registro na praça e por portal de masmorra nas regiões.
- [x] Retorno automático à localização de origem ao concluir ou abandonar.
- [x] Armadilhas de espinhos: 3 a 5 por dungeon, longe da entrada e dos baús, com recarga de 2,5 s.
- [x] Baús internos: 2 por dungeon (salas do meio), com ouro, 2 materiais e chance de elixir; abrem uma vez por visita.
- [x] Portais de dungeon distribuídos pelo mundo (marco `gate` em cada região).
- [x] Teste em `tests/challenges_runner.tscn` (20 dungeons) e `tests/expansion_runner.tscn` (extras).

## FASE 05 — CONTEÚDO E PROGRESSÃO (concluído; habilidades mantidas em 400)
- [x] 50 personagens × 8 habilidades = 400 habilidades preservadas (dados e balanceamento dos personagens não alterados).
- [x] Inimigos por raridade (`normal`, `elite`, `rare`) com atributos, tint e escala próprios; usados em regiões, dungeon, torre, arena, sobrevivência e chefes.
- [x] 16 tipos de monstros e 12 pools de bioma com tint (12 biomas temáticos).
- [x] Equipamentos: 45+ itens em `scripts/game/item_db.gd` (armas, armaduras, acessórios, materiais, poções, pedras de evolução, itens especiais como `unique_weapon1`, `unique_armor1`, `secret_talent1`), todos com nome, descrição, ícone e raridade em PT/EN.
- [x] Inventário e equipar/desequipar (3 slots) + tela de inventário com atributos, mochila e forja.
- [x] Crafting: 24 receitas em ouro + materiais.
- [x] Correção: bônus de melhorias da loja não se perdem mais ao subir de nível (equipamento + melhorias aplicados em `_apply_base`).
- [x] Missões: 17 em `scripts/game/quest_db.gd` cobrindo principal, secundária, exploração, caça, coleta, escolta, dungeon, personagem, diária e semanal; tela de missões na pausa com aceitar e acompanhar progresso.
- [x] Recompensas: ouro, XP e itens; diárias (24 h) e semanais (7 dias) com recarga e reaceite.
- [x] 17 conquistas (8 novas: `ach_secret`, `ach_world_boss`, `ach_infinite`, `ach_survival`, `ach_individual`, `ach_crafter`, `ach_equipped`, `ach_traveler`).
- [x] Teste de itens, equipamento, forja, save/load e todos os tipos de missão em `tests/expansion_runner.tscn`.

## FASE 06 — ENDGAME (concluído)
- [x] Torre dos Desafios: 100 andares, layout único por andar, nível 1–20, 5–14 inimigos, elite a cada 10 andares, liga o próximo andar, volta à origem.
- [x] Arena de Combate: 50 ondas, layout único por onda, 5 padrões de inimigos em ciclo, nível 1–17, elite nas ondas múltiplas de 5, liga a próxima onda, volta à origem.
- [x] Pós-jogo (Altar do Pós-jogo): libera todos os 100 andares, 50 ondas e a Torre Infinita.
- [x] Chefes secretos: área secreta nas regiões chama `try_spawn_secret_boss()`; até 3; ao derrotar dá item exclusivo real, 500 de ouro, 800 XP e a conquista `ach_secret`.
- [x] Chefes mundiais: 1 por região (nomeado `worldboss_<id>`), com ouro, XP, 3 materiais da região, chance de elixir e conquista; não renascem depois de derrotados.
- [x] Torre Infinita: liberada no pós-jogo ou ao concluir o andar 100; andares sem limite (nível escala até 80, chefes a cada 10 andares), próximo andar começa na hora, recorde salvo.
- [x] Masmorra de Sobrevivência: liberada ao concluir a Dungeon 2 (índice 1) ou no pós-jogo; ondas sem fim, elite a cada 5, prêmio por onda, recorde salvo.
- [x] Desafios individuais: 1 por herói (50 no total), rival com nome próprio `rival_<id>`, prêmio por herói, marca de concluído salva.
- [x] Recompensas por desempenho: até +50% de ouro por rapidez e +25% por luta sem dano; melhor tempo salvo por modo/andar/onda.
- [x] Entrada pelos botões na tela de Desafios (Torre Infinita, Masmorra de Sobrevivência, Desafio Individual); HUD mostra o objetivo do modo; "Sair do desafio" funciona também nos modos novos.
- [x] Teste de todos os modos, chefes, bônus e save/load em `tests/expansion_runner.tscn`.

## FASE 07 — FINALIZAÇÃO (PENDENTE — não iniciada nesta rodada)
- [ ] Revisar campanha (10 capítulos completos) — depende da FASE 02.
- [ ] Revisar todas as regiões e biomas.
- [ ] Revisar os 50 personagens (progressão, evolução, despertar, equipamentos).
- [x] Revisar dungeons: 20 funcionais e testadas.
- [ ] Revisar todas as missões (as 17 atuais estão testadas; falta a revisão de conteúdo da FASE 07).
- [ ] Revisar inventário e equipamentos (telas e regras testadas por código; falta a revisão de balanceamento da FASE 07).
- [x] Revisar interfaces novas: Desafios, HUD com objetivo do modo, pausa com sair do desafio, conquistas (verificado em `verify_ui.sh`).
- [x] Revisar interfaces novas de Inventário, Missões, Mapa do Mundo e Desafios em 1280×720 e 720×1280, PT e EN (`verify_ui.sh`: 5 telas novas por execução, 0 violações; capturas em `store/screenshots_expansion/`).
- [x] Revisar salvamento global, do modo ativo e do ponto de origem.
- [ ] Revisar desempenho com o conteúdo novo (medir FPS/memória de novo).
- [ ] Preparar versão final e checklist completo.

## Bloqueios conhecidos
- Teste em aparelho Android real e telas muito pequenas.
- Trailer em vídeo.
- Publicação em loja (conta/chaves do desenvolvedor).
- Assinatura de release Android e geração de AAB.
- Tamanho do pacote com o conteúdo novo (as 9 músicas somam ~2,8 MB de WAV).

## Próximos passos imediatos (ordem sugerida)
1. FASE 02: campanha de 10 capítulos.
2. FASE 07: revisão final de conteúdo/balanceamento, desempenho e Android real.
