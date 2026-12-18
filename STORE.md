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
- **Português e Inglês**, teclado e toque (joystick virtual), 100% offline, sem anúncios nem compras.

## Short description (EN)
Medieval 2D action RPG: 50 heroes, 400 skills and a boss. Offline.

## Long description (EN)
The Shadow Knight has taken the shrines and the castle of Eldergard. Pick one of 50 heroes — from Warrior and Assassin to Archmage, Necromancer and Sovereign — and take back the crown.

- 50 playable characters, each with its own class, stats and portrait.
- 400 skills (8 per hero): damage, area ultimate, heal, shield, dash, buff, control and summon.
- Open 2D world with lake, forest, shrines, chests and the castle courtyard.
- Progression through levels, the Elder's quest, the Merchant's shop and permanent upgrades.
- Boss: the Shadow Knight with 900 HP and its own soundtrack.
- Portuguese and English, keyboard and touch (virtual joystick), fully offline, no ads, no purchases.

## Ficha técnica
- Gênero: RPG de ação 2D
- Classificação indicativa sugerida: 10 anos (violência fantástica leve, sem sangue)
- Idiomas: Português (Brasil), Inglês
- Modo: um jogador, offline
- Preço sugerido: gratuito (ou US$ 1,99)
- Pacote Android: `com.handarmslucas.coroadeeldergard`
- Versão: 1.0 (code 1)

## Screenshots (pendente de captura com renderização)
1. Menu principal com a capa e o título.
2. Seleção de herói com os 50 personagens e o painel de habilidades.
3. Gameplay: HUD, joystick, barra de 8 habilidades, inimigos e números de dano.
4. Santuário ou baú sendo descoberto com efeito e aviso.
5. Diálogo com o Ancião Varen / loja do Mercador Odo.
6. Luta contra o Cavaleiro das Sombras com a música de chefe.
7. Tela de vitória com estatísticas.
8. Configurações (áudio, idioma, acessibilidade).
Tamanho recomendado: 1280×720 ou 1920×1080 (16:9), PNG.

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
4. No Google Play Console: crie o app, envie o AAB, preencha a ficha com os textos acima, classificação de conteúdo, política de privacidade (`PRIVACY.md` publicado em URL pública, ex.: GitHub Pages), ícone 512×512 e banner 1024×500 (podem ser gerados a partir de `assets/ui/menu_bg.png`).

### 4. itch.io
Compacte o build Linux como ZIP e envie como projeto HTML5/Linux; use os mesmos textos e a capa.

### 5. Atualizações
Suba `version/code` e `version/name` em `export_presets.cfg`, registre em `CHANGELOG.md` e faça push na `main`.
