# Coroa de Eldergard — Game Design Document (GDD)

Versão 1.0 — 18/12/2026
Engine: **Godot 4.4.1** (GDScript, renderer GL Compatibility) — Android e Linux/PC; UI 100% em código.

---

## 1. Visão geral

| Item | Definição |
|---|---|
| Nome | **Coroa de Eldergard** (EN: *Crown of Eldergard*) — gerado aleatoriamente entre nomes medievais |
| Gênero | RPG 2D de ação com exploração e progressão |
| Estilo visual | 2D medieval refinado: paleta de ouro, madeira escura e tons naturais; fontes Cinzel (títulos) e EB Garamond (texto) |
| Plataforma | Android (APK, landscape) e Linux/PC (x86_64); build Web opcional |
| Core loop | Explorar → combater criaturas e ganhar XP/ouro → subir de nível e desbloquear habilidades → enfrentar o chefe |
| Público | Jogadores casuais de RPG de ação, 10+ anos, sessões de 10 a 20 minutos |
| Idiomas | Português (PT-BR) e Inglês |
| Sessão | 1 mapa aberto, 1 chefe, 50 heróis jogáveis, 400 habilidades, ~10–20 min por vitória |
| Estado | Jogo offline, sem anúncios, sem compras, sem coleta de dados |

## 2. Referências

RPGs de ação 2D com câmera superior (estilo *Zelda* clássico / *Vampire Survivors* na fluidez das habilidades), progressão por níveis e classes, fantasia medieval. Arte dos heróis fornecida no repositório original (50 retratos + sprite sheets); todo o restante da arte e do áudio é gerado por `tools/gen_assets.py`.

## 3. Core loop

1. **Explorar** o mapa (lago a oeste, bosque a sudoeste, pátio do castelo a nordeste) e descobrir 3 santuários e 6 baús.
2. **Combater** criaturas (ataque básico + 8 habilidades) → XP, ouro, poções e cristais.
3. **Evoluir**: nível máximo 20, até 8 habilidades desbloqueadas por nível; melhorar arsenal no mercador (poção 25 g, +2 ATK 50 g, +2 DEF 50 g).
4. **Missão do Ancião Varen**: derrotar 8 criaturas → +100 XP e +60 ouro.
5. **Enfrentar o Cavaleiro das Sombras** no pátio do castelo (900 HP) → tela de vitória (a coroa é sua).

Cada volta do loop dura de 3 a 5 minutos e termina com uma recompensa visível (nível, habilidade, baú, santuário ou chefe).

## 4. Regras, objetivo, vitória e derrota

- **Objetivo principal**: derrotar o chefe no castelo (tile 54,10) e recuperar a Coroa de Eldergard.
- **Vitória**: HP do chefe chega a 0. Registra recorde local (vitórias, melhor tempo, maior nível), desbloqueia a conquista *Matador de Sombras*, apaga o save e mostra a tela de vitória com estatísticas.
- **Derrota**: HP do herói chega a 0. Tela de game over com estatísticas (nível, abates, ouro, tempo), opções "Tentar Novamente" e "Menu Principal".
- **Regras**: não há morte permanente; o save é automático a cada 20 s e manual no menu de pausa; a partida salva é única (1 slot) e "Continuar" aparece no menu quando existe save.

## 5. Mundo e exploração

- Mapa único de **64 × 44 tiles de 64 px** (4096 × 2816 px), gerado por código em `TileMapLayer` com seed fixa `20261218` (determinístico).
- Tileset 4 × 2: grama, grama florida, terra (caminhos), água (lago), pedra, muralha, areia (praia) e grama escura (bosque).
- **Locais** (posições em tiles): spawn (32,30); Ancião Varen (29,26); Mercador Odo (35,26); castelo (54,4); chefe (54,10); santuários (10,8), (58,34), (9,40); baús (24,18), (40,20), (50,26), (18,36), (55,38), (44,12).
- **Colisão**: árvores, rochas, castelo e NPCs/santuários têm corpo estático; a água não bloqueia (é apenas visual). Limites do mapa prendem o jogador e os inimigos.
- **Câmera**: segue o jogador com suavização 7,0, zoom 1,15×, limites no tamanho do mapa, shake configurável (0,18–0,3 s).
- **Exploração**: 3 santuários (cada um dá +40 XP e +20 ouro na primeira visita; todos = conquista *Explorador*) e 6 baús (25–60 moedas, 1 cristal, 50% poção).

## 6. Personagens e classes

50 personagens, cada um com classe única e 8 habilidades (400 no total). Os dados vêm de `data/characters.json` (gerado a partir de `data/habilidades.json`).

| Categoria | Personagens | HP | SP | MP | ATK | DEF | MAG | INT | SOR | Crítico | Vel. |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Combate Físico | 10 | 150 | 100 | 50 | 20 | 14 | 6 | 6 | 10 | 12% | 175 |
| Agilidade e Furtividade | 8 | 110 | 100 | 60 | 18 | 8 | 8 | 8 | 18 | 18% | 215 |
| Mágicas | 10 | 95 | 60 | 120 | 10 | 6 | 22 | 20 | 12 | 8% | 160 |
| Suporte e Restauração | 7 | 105 | 70 | 120 | 10 | 8 | 18 | 18 | 12 | 7% | 155 |
| Invocação e Controle | 7 | 100 | 70 | 120 | 10 | 7 | 19 | 19 | 14 | 8% | 160 |
| Especiais e Híbridas | 8 | 125 | 90 | 90 | 18 | 10 | 14 | 14 | 14 | 10% | 178 |

Crescimento por nível: HP +14, SP +5, MP +5, ATK +2, DEF +1, MAG +2, INT +2, SOR +1, Crítico +0,5%, Velocidade +1.

Classes: Guerreiro, Berserker, Paladino, Cavaleiro, Gladiador, Espadachim, Lanceiro, Bárbaro, Monge, Guardião, Assassino, Ladrão, Ninja, Arqueiro, Atirador, Caçador, Duelista, Acrobata, Mago, Arquimago, Piromante, Criomante, Eletromante, Geomante, Hidromante, Necromante, Ilusionista, Cronomante, Sacerdote, Clérigo, Druida, Bardo, Oráculo, Alquimista, Xamã, Invocador, Domador, Espiritualista, Demonologista, Marionetista, Engenheiro Arcano, Conjurador, Cavaleiro Arcano, Ceifador, Espadachim Mágico, Caçador de Dragões, Vampiro, Manipulador de Sombras, Transcendente, Soberano.

## 7. Habilidades (400)

Cada personagem tem 8 slots com `nome`, `tipo`, `descricao`, `custo` (SP ou MP), `cooldown` (3–90 s no dado original), `nivel_desbloqueio` (1–40 no original), `poder_base` (20–180) e `escala` (ATK/MAG/INT/SOR/DEF/CRI).

Distribuição por tipo: Dano 197, Ultimate 50, Controle 36, Buff/Passiva 35, Mobilidade 29, Defesa 22, Invocação 20, Cura 11.

Comportamento em combate (`scripts/game/world.gd::execute_skill`):

| Tipo | Efeito |
|---|---|
| Dano | Atinge o inimigo mais próximo em até 420 px (pode ser crítico) |
| Ultimate | Dano em área de 360 px + tremor de tela |
| Defesa | Escudo de `0,25 × HP máx + poder_base` por 6 s |
| Cura | Cura `poder_base × 1,5 × (1 + MAG/100)` |
| Mobilidade | Avanço de 170 px na direção em que olha + 0,5 s de invulnerabilidade |
| Buff / Passiva | +25% de velocidade e +25% de ataque por 6 s |
| Controle | Atordoa inimigos em 280 px por 3 s e causa 40% do dano |
| Invocação | 6 s de pulsos em área de 240 px (50% do dano a cada 0,8 s) |

**Balanceamento dos dados originais** (decisão registrada): para caber em uma sessão curta, o cooldown efetivo é `max(1,5; cooldown × 0,25)` s e o nível de desbloqueio efetivo é `max(1; round(nivel_desbloqueio / 5))` → {1, 1, 2, 3, 4, 5, 6, 8}. Os valores originais permanecem intactos em `data/habilidades.json`.

## 8. Fórmulas de combate e progressão

- Poder de habilidade: `poder_base × (1 + Σ escala[attr] × stat / 100) × (1 + 0,05 × (nível − 1))`
- Ataque básico: `ATK × 1,1 + MAG × 0,4 + nível × 0,8` (alcance 92 px, recarga 0,40 s)
- Crítico: multiplicador 1,5×, chance = atributo Crítico (%)
- Defesa: `dano_final = round(dano × 100 / (100 + DEF × 2))`, mínimo 1
- XP para o próximo nível: `50 + 40 × nível`; nível máximo 20
- Regeneração: SP e MP recuperam `5 + 0,5 × nível` por segundo
- Poção: cura 45% do HP máximo; começa com 3

## 9. Inimigos e chefe

| Inimigo | HP | ATK | Vel. | XP | Ouro | Observações |
|---|---|---|---|---|---|---|
| Slime | 34 + 8×nv | 7 + 1,5×nv | 62 + 2×nv | 14 + 2×nv | 4 + nv | Inimigo comum |
| Lobo | 48 + 10×nv | 10 + 1,8×nv | 118 + 2×nv | 22 + 3×nv | 7 + nv | Rápido, aparece longe do spawn |
| Esqueleto | 70 + 14×nv | 14 + 2×nv | 84 + 2×nv | 34 + 4×nv | 10 + nv | Nível ≥ 5 |
| **Cavaleiro das Sombras** (chefe) | 900 | 26 | 95 | 400 | 250 | Aggro 620 px, alcance 72 px, barra de vida grande |

- 26 inimigos comuns espalhados pelo mapa; nível 1–8 conforme a distância do spawn (`1 + distância/420`), o que cria dificuldade crescente natural.
- IA: vaga aleatoriamente; ao entrar no raio de aggro (340 px), persegue e ataca por contato no intervalo definido. Sem pathfinding (mapa aberto, obstáculos pequenos).
- Música de chefe troca automaticamente a menos de 800 px do chefe.
- Loot: moedas sempre; 18% de chance de poção. Chefe derrotado = vitória.

## 10. Itens, economia e loja

- Moedas (drop de inimigos, baús, santuários), Poção de Vida (cura 45% do HP), Cristal (baús: +25 XP e +15 ouro).
- Mercador Odo: Poção 25 ouro; Afiar Arma (+2 ATK permanente) 50 ouro; Reforçar Armadura (+2 DEF permanente) 50 ouro. Repetível.
- A loja fica no painel de diálogo e os upgrades entram no save.

## 11. Quests, diálogos e eventos

- **Missão do Ancião**: aceitar → derrotar 8 criaturas → voltar e receber +100 XP e +60 ouro (conquista *Aliado do Ancião*).
- Diálogos com escolhas (aceitar missão, receber recompensa, comprar, fechar) exibidos em painel na parte inferior; pausam o jogo enquanto abertos.
- Avisos flutuantes (toasts) para XP, ouro, conquistas, nível, baús, santuários e erros (sem energia, bloqueada, sem ouro).
- Números de dano flutuantes (configuráveis) e anéis de efeito para cada tipo de habilidade.

## 12. Interface (UI/UX)

- **Menu principal**: arte de capa (`assets/ui/menu_bg.png`), título, Novo Jogo, Continuar (se houver save), Conquistas, Ranking, Opções, Créditos, Sair.
- **Seleção de herói**: grade com os 50 personagens (retrato 72 px, nome, classe) + painel lateral com retrato, atributos de nível 1 e as 8 habilidades com ícone, tipo, custo e nível de desbloqueio.
- **HUD**: painel do jogador (retrato, classe, nível, barras HP/SP/MP/XP), ouro, objetivos (missão, santuários, abates), 8 slots de habilidade (ícone, tecla, recarga, bloqueio "Nv X"), joystick virtual, botões ATACAR / POÇÃO / USAR e botão de pausa.
- **Pausa**: Continuar, Opções, Salvar Progresso, Salvar e Sair, Menu Principal.
- **Configurações**: sliders de música e efeitos, idioma PT/EN, tremor de tela, números de dano. Alterações aplicadas na hora e salvas em `user://settings.cfg`.
- **Tutorial** (primeira partida): lista de controles e objetivo; "Começar" fecha e não aparece de novo.
- **Game over** e **Vitória** com estatísticas e ações.
- **Conquistas**: 6 conquistas com estado; **Ranking local** (vitórias, melhor tempo, maior nível); **Créditos**.
- Acessibilidade: botões grandes (≥ 44 px), contraste alto (texto claro com contorno sobre painéis escuros), opção de desligar tremor de tela e números de dano, dois idiomas, áudio ajustável (0–100%).
- **Verificação visual**: em 18/12/2026 as telas foram renderizadas com Xvfb + Mesa llvmpipe e revisadas em 1280×720, 960×540 e retrato 720×1280; capturas em `store/screenshots/`. Ajustes feitos após a revisão: barras do HUD mais altas com texto legível; seleção de heróis sem transbordo (botões 262 px, painel 410 px, 8 habilidades visíveis); opções sem o painel de pausa ao fundo; HUD oculto em game over/vitória.
- **Verificação automática de layout** (`tools/verify_ui.sh`, Xvfb + llvmpipe): 1280×720 e 720×1280, PT e EN, 64 telas por execução (inclui os detalhes dos 50 heróis); mede tela em branco/texto ausente, overflow de viewport/área segura (4 px)/container, texto cortado ou truncado com a fonte real e sobreposição de textos. Resultado: 4 execuções, 256 telas, 21 188 nós, 0 violações; `--self-test` injeta 4 violações e todas são detectadas.

## 13. Controles

| Ação | Teclado | Mouse/Toque |
|---|---|---|
| Mover | W A S D ou setas | Joystick virtual (canto inferior esquerdo) |
| Atacar | Espaço | Botão ATACAR |
| Habilidades | Teclas 1–8 | Slots da barra de habilidades |
| Interagir / falar / baú | E | Botão USAR |
| Poção | Q | Botão POÇÃO |
| Pausa | Esc | Botão II |

## 14. Arte

- Tudo desenhado/gerado por `tools/gen_assets.py` (Pillow), exceto retratos e sprite sheets dos 50 heróis (fornecidos no repositório) e as fontes Cinzel/EB Garamond (SIL OFL).
- Paleta: ouro `#F7D473` (destaques), pedra/ferro escuro `#171411`, madeira `#3A2E1F`, verde-campo, azul-água, vermelho-vida, roxo-XP. Painéis escuros com borda dourada e cantos arredondados.
- Tileset 4×2 (256×128 px, 8 tiles de 64 px); sprites de inimigos (slime, lobo, esqueleto, chefe 256 px); objetos (árvore, rocha, baú, santuário, castelo, Ancião, Mercador 128 px); 400 ícones de habilidade 128×128; ícones de itens; arte de capa 1392×752.
- Animações: movimento por posição + virar sprite; efeitos por anéis expansivos (`FxRing`), flash de dano e números flutuantes. Animações quadro a quadro (idle/andar/atacar/morrer) **não** foram feitas — os retratos são estáticos (pendência registrada).

## 15. Áudio

- Trilhas (WAV gerados por síntese aditiva, em loop): `menu`, `field`, `boss` (muda perto do chefe e na vitória/derrota para).
- Efeitos: `ui`, `hit`, `hurt`, `coin`, `skill`, `step`, `levelup`, `victory`, `gameover`.
- Mixagem em dois buses (Music, SFX) com volumes ajustáveis em Opções e persistidos.

## 16. Conteúdo e persistência

- **Conquistas**: Primeiro Golpe, Veterano (nível 5), Matador de Sombras, Bolso Cheio (100 de ouro), Explorador (3 santuários), Aliado do Ancião.
- **Ranking local**: vitórias, melhor tempo de vitória, maior nível.
- **Arquivos**: `user://save.json` (autosave 20 s + manual), `user://settings.cfg`, `user://records.json`.

## 17. QA e performance

- Testes automatizados: `tests/data_test.mjs` (dados/arquivos), `tests/test_runner.tscn` (combate, save, mundo, missão, loja, chefe, morte), `tests/smoke_runner.tscn` (fluxo de UI: menu → seleção → jogo → pausa → opções → save → continuar → diálogos → game over → vitória) e `tools/verify_ui.sh` (layout real renderizado em 1280×720 e 720×1280, PT e EN).
- Performance por design: 1 TileMapLayer, ~26 inimigos, ~95 objetos estáticos, sem partículas pesadas; 400 ícones 128 px e retratos pequenos. O peso do pacote vem dos sprites originais dos 50 heróis.
- Resolução: viewport 1280×720, stretch `canvas_items` + aspect `expand`, orientação landscape (funciona de 16:9 a 20:9).

## 18. Publicação

- Presets de exportação em `export_presets.cfg`: Linux Desktop (x86_64), Windows Desktop (x86_64), Web (HTML5 sem threads) e Android (arm64-v8a, APK, pacote `com.handarmslucas.coroadeeldergard`), todos com PCK embutido.
- CI em `.github/workflows/build.yml`: importa, roda testes, exporta Linux/Windows/Web release e Android debug assinado, e publica artefatos.
- Loja: textos em `STORE.md`; privacidade em `PRIVACY.md`; licenças em `LICENSES.md`.

## 19. Decisões registradas

1. Nome escolhido: **Coroa de Eldergard**.
2. Interface em código GDScript (sem `.tscn` complexos) para reduzir erros de cena e facilitar revisão.
3. Cooldown e nível de desbloqueio comprimidos para sessão curta (ver §7).
4. Mapa fixo com seed determinística em vez de editor manual de fases: o "gerador" é `World._generate_map()`.
5. Água sem colisão e chefe acessível desde o início (jogador habilidoso pode tentar cedo; a dificuldade cresce com a distância do spawn).
6. Sem anúncios, compras ou analytics: jogo offline, com privacidade total.
7. A arte antiga `title_screen.png` ("The King of Castle NFT") foi removida e substituída por uma capa nova coerente com o jogo (`assets/ui/menu_bg.png`).
8. Retratos redimensionados para 72×72 em `assets/ui/portraits/` para os botões da seleção de herói.

## 20. Pendências conhecidas

- Animações quadro a quadro dos personagens e inimigos, parallax e partículas.
- Suporte a gamepad e remapeamento de controles.
- Testes em dispositivos Android reais e em telas muito pequenas (a renderização foi verificada em 1280×720, 960×540 e 720×1280 em Xvfb).
- Trailer em vídeo e capturas da luta contra o chefe para a loja (as demais capturas estão em `store/screenshots/`).
- Publicação em Google Play/Steam/itch.io (exige conta e chaves do desenvolvedor).
- Assinatura de release Android (keystore própria) e geração de AAB.
- Tamanho do pacote (~200–270 MB por build): os sprites originais dos 50 heróis dominam o peso; comprimir/reduzir assets é a próxima otimização.
