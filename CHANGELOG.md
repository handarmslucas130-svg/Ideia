# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/).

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
