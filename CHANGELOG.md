# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/).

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
