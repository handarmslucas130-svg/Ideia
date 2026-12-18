# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/).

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
