# Página da loja e publicação

## Nome
- PT: **Coroa de Eldergard**
- EN: **Crown of Eldergard**

## Descrição curta (PT, até 80 caracteres)
RPG 2D medieval: 50 heróis, 400 habilidades e um chefe. Offline.

## Descrição longa (PT)
O Cavaleiro das Sombras tomou os santuários e o castelo de Eldergard. Escolha um entre 50 heróis — de Guerreiro e Assassino a Arquimago, Necromante e Soberano — e recupere a coroa.

- **50 personagens jogáveis**, cada um com classe, atributos e retrato próprios.
- **400 habilidades** (8 por herói): dano, ultimate em área, cura, escudo, avanço, buff, controle e invocação.
- **Mundo aberto 2D** com lago, bosque, santuários, baús e o pátio do castelo.
- **Progressão** por níveis, missão do Ancião, loja do Mercador e melhorias permanentes.
- **Chefe** Cavaleiro das Sombras com 900 de vida e trilha própria.
- **Português e Inglês**, teclado, toque (joystick virtual) e **gamepad** (analógico + botões), 100% offline, sem anúncios nem compras.
- **Animações quadro a quadro** (idle/andar/atacar/morrer) para os 50 heróis e os 4 inimigos, além de **parallax** de 3 camadas no cenário.

## Short description (EN)
Medieval 2D action RPG: 50 heroes, 400 skills and a boss. Offline.

## Long description (EN)
The Shadow Knight has taken the shrines and the castle of Eldergard. Pick one of 50 heroes — from Warrior and Assassin to Archmage, Necromancer and Sovereign — and take back the crown.

- 50 playable characters, each with its own class, stats and portrait.
- 400 skills (8 per hero): damage, area ultimate, heal, shield, dash, buff, control and summon.
- Open 2D world with lake, forest, shrines, chests and the castle courtyard.
- Progression through levels, the Elder's quest, the Merchant's shop and permanent upgrades.
- Boss: the Shadow Knight with 900 HP and its own soundtrack.
- Portuguese and English, keyboard, touch (virtual joystick) and gamepad (analog stick + buttons), fully offline, no ads, no purchases.
- Frame-by-frame animations (idle/walk/attack/death) for all 50 heroes and 4 enemies, plus a 3-layer parallax background.

## Ficha técnica
- Gênero: RPG de ação 2D
- Classificação indicativa sugerida: 10 anos (violência fantástica leve, sem sangue)
- Idiomas: Português (Brasil), Inglês
- Modo: um jogador, offline
- Preço sugerido: gratuito (ou US$ 1,99)
- Pacote Android: `com.handarmslucas.coroadeeldergard`
- Versão: 1.0 (code 1)

## Screenshots reais (1280×720, capturados do jogo em execução)

Gerados por `tests/screenshot_runner.tscn` com display virtual Xvfb + Mesa llvmpipe (ver `tools/capture_screenshots.sh`). Arquivos em `store/screenshots/`.

| # | Arquivo | Tela |
|---|---|---|
| 1 | `store/screenshots/01_menu.png` | Menu principal com a capa e o título |
| 2 | `store/screenshots/02_char_select.png` | Seleção dos 50 heróis (Guerreiro) |
| 3 | `store/screenshots/02b_char_select_mage.png` | Seleção de herói mágico (Hidromante) |
| 4 | `store/screenshots/03_tutorial.png` | Tutorial / como jogar |
| 5 | `store/screenshots/04_gameplay.png` | Gameplay: HUD, joystick, 8 habilidades, inimigos e dano |
| 6 | `store/screenshots/04b_gameplay_skill2.png` | Gameplay: segunda habilidade e efeitos |
| 7 | `store/screenshots/05_pause.png` | Pausa |
| 8 | `store/screenshots/06_settings.png` | Opções (áudio, idioma, acessibilidade) |
| 9 | `store/screenshots/07_dialogue_elder.png` | Diálogo com o Ancião Varen |
| 10 | `store/screenshots/07b_dialogue_merchant.png` | Loja do Mercador Odo |
| 11 | `store/screenshots/08_game_over.png` | Game over |
| 12 | `store/screenshots/09_victory.png` | Vitória |
| 13 | `store/screenshots/10_achievements.png` | Conquistas |
| 14 | `store/screenshots/11_ranking.png` | Ranking local |
| 15 | `store/screenshots/12_credits.png` | Créditos |
| 16 | `store/screenshots/13_boss_fight.png` | Luta contra o chefe Cavaleiro das Sombras |

### Galeria

![Menu principal](store/screenshots/01_menu.png)
![Seleção de heróis](store/screenshots/02_char_select.png)
![Gameplay com HUD](store/screenshots/04_gameplay.png)
![Pausa](store/screenshots/05_pause.png)
![Opções](store/screenshots/06_settings.png)
![Game over](store/screenshots/08_game_over.png)
![Vitória](store/screenshots/09_victory.png)
![Chefe em combate](store/screenshots/13_boss_fight.png)

### Outras resoluções (mesmos fluxos, capturados com `--resolution`)

- Janela menor 960×540: `store/screenshots/small/` (`02_char_select.png`, `04_gameplay.png`, `06_settings.png`).
- Celular em retrato 720×1280: `store/screenshots/mobile/` (`01_menu.png`, `02_char_select.png`, `04_gameplay.png`, `05_pause.png`, `06_settings.png`, `08_game_over.png`, `09_victory.png`).

### Arte de loja

- Ícone 512×512: `store/icon_512.png`
- Banner / feature graphic 1024×500: `store/banner_1024x500.png`

### Verificação automática das capturas

`tools/verify_ui.sh` roda o jogo de verdade sob Xvfb + Mesa llvmpipe em **1280×720 e 720×1280**, em **PT e EN**, e mede cada Control de cada tela (64 telas por execução, incluindo os detalhes dos 50 heróis): tela em branco/uniforme, texto esperado ausente, Control fora do viewport/área segura/container, texto cortado ou truncado (medido com a fonte real) e sobreposição de textos. Sai com erro e imprime nó + medida quando algo falha.

- Resultado atual: **4 execuções, 256 telas, 21 188 nós, 0 violações**.
- `tools/verify_ui.sh --self-test`: injeta 4 violações (overflow, truncado, sobreposição, tela em branco) e confirma que todas são detectadas (4/4).
- As capturas em `store/screenshots/` são geradas por `tools/capture_screenshots.sh` a partir do estado aprovado pela verificação.
- Funciona em checkout limpo: quando não existe `.godot/`, o script roda `godot --headless --import` antes (cache de classes e assets).

> Ainda pendente: trailer em vídeo (roteiro abaixo).

## Roteiro do trailer (30 s)
1. (0–5 s) Capa e título; menu principal.
2. (5–12 s) Grade dos 50 heróis e escolha de um; painel de habilidades.
3. (12–20 s) Exploração, ataque básico, 2–3 habilidades diferentes (ultimate em área, cura, invocação).
4. (20–25 s) Diálogo com o Ancião, compra na loja, baú/santuário.
5. (25–30 s) Chefe com música própria, golpe final e tela "A COROA É SUA!".

## Como publicar

### 1. GitHub (builds automáticos)
O workflow `.github/workflows/build.yml` roda a cada push na `main`: importa o projeto, roda os testes, exporta Linux release, Windows release, Web release e Android debug assinado. Baixe os artefatos `linux-build`, `windows-build`, `web-build` e `android-build` na aba Actions.

### 2. PC (Linux/Windows) e Web
```bash
godot --headless --path . --export-release "Linux Desktop" builds/linux/CoroaDeEldergard.x86_64
godot --headless --path . --export-release "Windows Desktop" builds/windows/CoroaDeEldergard.exe
godot --headless --path . --export-release "Web" builds/web/index.html
```
Cada executável é um arquivo único com o PCK embutido. O build Web não usa threads (não exige cabeçalhos COOP/COEP): publique a pasta `builds/web/` em qualquer hospedagem estática (itch.io, GitHub Pages, Netlify).

### 3. Android (Google Play)
1. Gere uma keystore de release e guarde-a com segurança:
   `keytool -genkeypair -v -keystore release.keystore -alias eldergard -keyalg RSA -keysize 2048 -validity 10000`
2. No editor (Projeto → Exportar → Android), configure `release.keystore`, usuário e senha, e exporte um **AAB** (ou APK assinado).
3. Alternativa por linha de comando (APK release):
   ```bash
   godot --headless --path . --export-release "Android" builds/android/CoroaDeEldergard.apk
   ```
4. No Google Play Console: crie o app, envie o AAB, preencha a ficha com os textos acima, classificação de conteúdo, política de privacidade (`PRIVACY.md` publicado em URL pública, ex.: GitHub Pages), ícone `store/icon_512.png` e banner `store/banner_1024x500.png`, e envie as capturas de `store/screenshots/`.

### 4. itch.io
Compacte o build Linux como ZIP e envie como projeto HTML5/Linux; use os mesmos textos e a capa.

### 5. Atualizações
Suba `version/code` e `version/name` em `export_presets.cfg`, registre em `CHANGELOG.md` e faça push na `main`.
