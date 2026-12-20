// Teste de dados e arquivos do projeto (Node.js).
// Verifica os 50 personagens, as 400 habilidades, ícones, sprites, áudio, fontes e docs.
// Uso: node tests/data_test.mjs

import fs from 'node:fs';
import path from 'node:path';

const root = process.cwd();
const errors = [];
const ok = (cond, msg) => {
  if (!cond) errors.push(msg);
};
const exists = (rel) => fs.existsSync(path.join(root, rel));
const readJSON = (rel) => JSON.parse(fs.readFileSync(path.join(root, rel), 'utf8'));

const chars = readJSON('data/characters.json');
const habs = readJSON('data/habilidades.json');

// ---------------------------------------------------------------- personagens
ok(Array.isArray(chars), 'characters.json deve ser array');
ok(chars.length === 50, `esperado 50 personagens, obtido ${chars.length}`);
const ids = new Set();
const nomes = new Set();
const classes = new Set();
const cards = new Set();
let totalSkills = 0;

for (const c of chars) {
  ok(Number.isInteger(c.id) && c.id >= 1 && c.id <= 50, `id inválido: ${c.id}`);
  ok(!ids.has(c.id), `id repetido: ${c.id}`);
  ids.add(c.id);
  ok(typeof c.nome === 'string' && c.nome.length > 2, `nome inválido id ${c.id}`);
  ok(typeof c.classe === 'string' && c.classe.length > 2, `classe inválida id ${c.id}`);
  ok(typeof c.categoria === 'string' && c.categoria.length > 2, `categoria inválida id ${c.id}`);
  ok(!nomes.has(c.nome), `nome repetido: ${c.nome}`);
  ok(!classes.has(c.classe), `classe repetida: ${c.classe}`);
  nomes.add(c.nome);
  classes.add(c.classe);
  ok(!cards.has(c.profile_card), `card repetido: ${c.profile_card}`);
  cards.add(c.profile_card);
  for (const key of ['imagem', 'perfil', 'profile_card', 'sprite_sheet']) {
    ok(typeof c[key] === 'string' && c[key].startsWith('res://'), `${c.nome}: campo ${key} inválido`);
    ok(exists(c[key].replace('res://', '')), `${c.nome}: arquivo ausente ${c[key]}`);
  }
  ok(Array.isArray(c.habilidades), `${c.nome}: habilidades não é array`);
  ok(c.habilidades.length === 8, `${c.nome}: esperado 8 habilidades, obtido ${c.habilidades.length}`);
  for (const s of c.habilidades) {
    totalSkills++;
    ok(s.slot >= 1 && s.slot <= 8, `${c.nome}: slot inválido ${s.slot}`);
    ok(typeof s.nome === 'string' && s.nome.length > 1, `${c.nome}: habilidade sem nome`);
    ok(typeof s.tipo === 'string' && s.tipo.length > 1, `${c.nome}: habilidade sem tipo`);
    ok(s.custo >= 0 && s.custo <= 100, `${c.nome}: custo fora de faixa ${s.custo}`);
    ok(['SP', 'MP'].includes(s.custo_tipo), `${c.nome}: custo_tipo inválido ${s.custo_tipo}`);
    ok(s.poder_base >= 1, `${c.nome}: poder_base inválido`);
    ok(s.cooldown > 0, `${c.nome}: cooldown inválido`);
    ok([1, 5, 10, 15, 20, 25, 30, 40].includes(s.nivel_desbloqueio), `${c.nome}: nivel_desbloqueio inválido`);
    ok(s.escala && typeof s.escala === 'object' && Object.keys(s.escala).length >= 1, `${c.nome}: escala ausente`);
    ok(exists(`assets/icons/skills/${String(c.id).padStart(2, '0')}_${s.slot}.png`), `ícone ausente: ${c.id}_${s.slot}`);
  }
}
ok(totalSkills === 400, `esperado 400 habilidades, obtido ${totalSkills}`);
ok(ids.size === 50, `ids únicos: ${ids.size}`);
ok(nomes.size === 50, `nomes únicos: ${nomes.size}`);
ok(classes.size === 50, `classes únicas: ${classes.size}`);

// ---------------------------------------------------------------- habilidades.json
ok(Array.isArray(habs) && habs.length === 50, 'habilidades.json deve ter 50 classes');
const habClasses = new Set(habs.map((c) => c.classe));
for (const c of chars) ok(habClasses.has(c.classe), `classe ausente em habilidades.json: ${c.classe}`);
ok(habs.reduce((a, c) => a + c.habilidades.length, 0) === 400, 'habilidades.json deve ter 400 habilidades');

// ---------------------------------------------------------------- assets
const required = [
  'assets/tiles/tileset.png',
  'assets/sprites/enemies/slime.png',
  'assets/sprites/enemies/wolf.png',
  'assets/sprites/enemies/skeleton.png',
  'assets/sprites/enemies/boss.png',
  'assets/sprites/objects/tree.png',
  'assets/sprites/objects/rock.png',
  'assets/sprites/objects/chest.png',
  'assets/sprites/objects/shrine.png',
  'assets/sprites/objects/castle.png',
  'assets/sprites/objects/npc_elder.png',
  'assets/sprites/objects/npc_merchant.png',
  'assets/icons/items/potion.png',
  'assets/icons/items/coin.png',
  'assets/icons/items/crystal.png',
  'assets/audio/music/menu.wav',
  'assets/audio/music/field.wav',
  'assets/audio/music/boss.wav',
  'assets/audio/sfx/ui.wav',
  'assets/audio/sfx/hit.wav',
  'assets/audio/sfx/hurt.wav',
  'assets/audio/sfx/coin.wav',
  'assets/audio/sfx/skill.wav',
  'assets/audio/sfx/step.wav',
  'assets/audio/sfx/levelup.wav',
  'assets/audio/sfx/victory.wav',
  'assets/audio/sfx/gameover.wav',
  'assets/fonts/Cinzel.ttf',
  'assets/fonts/EBGaramond.ttf',
  'icon.svg',
];
for (const f of required) ok(exists(f), `arquivo obrigatório ausente: ${f}`);

// ---------------------------------------------------------------- projeto e docs
ok(exists('project.godot'), 'project.godot ausente');
const proj = fs.readFileSync(path.join(root, 'project.godot'), 'utf8');
ok(proj.includes('Coroa de Eldergard'), 'nome do jogo ausente em project.godot');
ok(proj.includes('run/main_scene="res://scenes/main.tscn"'), 'main_scene incorreta');
ok(proj.includes('gl_compatibility'), 'renderer GL Compatibility ausente');
ok(proj.includes('landscape'), 'orientação landscape ausente');
ok(exists('export_presets.cfg'), 'export_presets.cfg ausente');
const exp = fs.readFileSync(path.join(root, 'export_presets.cfg'), 'utf8');
ok(exp.includes('name="Linux Desktop"'), 'preset Linux Desktop ausente');
ok(exp.includes('name="Android"'), 'preset Android ausente');
ok(exp.includes('name="Windows Desktop"'), 'preset Windows Desktop ausente');
ok(exp.includes('name="Web"'), 'preset Web ausente');
ok(exists('.github/workflows/build.yml'), 'workflow ausente');
ok(exists('GDD.md'), 'GDD.md ausente');
ok(exists('README.md'), 'README.md ausente');
ok(exists('CHECKLIST.md'), 'CHECKLIST.md ausente');
ok(exists('PRIVACY.md'), 'PRIVACY.md ausente');
ok(exists('CHANGELOG.md'), 'CHANGELOG.md ausente');
ok(exists('scenes/main.tscn'), 'scenes/main.tscn ausente');

// ---------------------------------------------------------------- capturas reais e arte de loja
const pngSize = (rel) => {
  const b = fs.readFileSync(path.join(root, rel));
  return { w: b.readUInt32BE(16), h: b.readUInt32BE(20) };
};
const desktopShots = [
  '01_menu', '02_char_select', '02b_char_select_mage', '03_tutorial', '04_gameplay',
  '04b_gameplay_skill2', '05_pause', '06_settings', '07_dialogue_elder',
  '07b_dialogue_merchant', '08_game_over', '09_victory', '10_achievements',
  '11_ranking', '12_credits',
];
for (const name of desktopShots) {
  const rel = `store/screenshots/${name}.png`;
  ok(exists(rel), `captura ausente: ${rel}`);
  if (exists(rel)) {
    const s = pngSize(rel);
    ok(s.w === 1280 && s.h === 720, `${rel}: esperado 1280x720, obtido ${s.w}x${s.h}`);
  }
}
for (const name of ['01_menu', '02_char_select', '04_gameplay', '05_pause', '06_settings', '08_game_over', '09_victory']) {
  const rel = `store/screenshots/mobile/${name}.png`;
  ok(exists(rel), `captura mobile ausente: ${rel}`);
  if (exists(rel)) {
    const s = pngSize(rel);
    ok(s.w === 720 && s.h === 1280, `${rel}: esperado 720x1280, obtido ${s.w}x${s.h}`);
  }
}
for (const name of ['02_char_select', '04_gameplay', '06_settings']) {
  const rel = `store/screenshots/small/${name}.png`;
  ok(exists(rel), `captura 960x540 ausente: ${rel}`);
  if (exists(rel)) {
    const s = pngSize(rel);
    ok(s.w === 960 && s.h === 540, `${rel}: esperado 960x540, obtido ${s.w}x${s.h}`);
  }
}
ok(exists('store/icon_512.png'), 'icone de loja ausente');
ok(exists('store/banner_1024x500.png'), 'banner de loja ausente');
ok(exists('tests/screenshot_runner.gd') && exists('tests/screenshot_runner.tscn'), 'runner de capturas ausente');
ok(exists('tools/capture_screenshots.sh'), 'script de captura ausente');
const storeMd = fs.readFileSync(path.join(root, 'STORE.md'), 'utf8');
for (const name of ['01_menu', '02_char_select', '04_gameplay', '05_pause', '06_settings', '08_game_over', '09_victory']) {
  ok(storeMd.includes(`store/screenshots/${name}.png`), `STORE.md nao referencia ${name}.png`);
}
ok(exists('tests/ui_verify_runner.gd') && exists('tests/ui_verify_runner.tscn'), 'runner de verificacao de layout ausente');
ok(exists('tools/verify_ui.sh'), 'script tools/verify_ui.sh ausente');
// ---------------------------------------------------------------- recursos novos (gamepad, animacoes, parallax, chefe, performance)
ok(exists('scripts/autoload/input_setup.gd'), 'autoload de input (gamepad) ausente');
ok(exists('scripts/game/sprite_anim.gd'), 'SpriteAnim ausente');
for (const f of ['assets/parallax/far_haze.png', 'assets/parallax/mid_shade.png', 'assets/parallax/near_mist.png']) {
  ok(exists(f), `camada de parallax ausente: ${f}`);
}
for (let i = 1; i <= 50; i++) {
  ok(exists(`assets/animations/heroes/hero_${String(i).padStart(2, '0')}.png`), `folha de animacao ausente: hero_${i}`);
}
// ---------------------------------------------------------------- reconstrucao visual
const MONSTER_KINDS = {
  slime: [96, 9], wolf: [96, 9], skeleton: [96, 9], goblin: [96, 9], orc: [96, 9],
  zombie: [96, 9], spider: [96, 9], wraith: [96, 9], corrupted_knight: [96, 9],
  troll: [160, 9], golem: [160, 9], demon: [160, 9], ice_elemental: [160, 9],
  fire_elemental: [160, 9], dragon: [160, 15], boss: [160, 15],
};
const crypto = await import('node:crypto');
const miniHashes = new Set();
let miniOk = 0;
for (let i = 1; i <= 50; i++) {
  const id = String(i).padStart(2, '0');
  const rel = `assets/characters/miniatures/char_${id}.png`;
  ok(exists(rel), `miniatura ausente: ${rel}`);
  if (!exists(rel)) continue;
  const buf = fs.readFileSync(path.join(root, rel));
  const sig = buf.subarray(0, 8).toString('hex');
  ok(sig === '89504e470d0a1a0a', `${rel}: PNG invalido`);
  ok(buf.toString('ascii', 12, 16) === 'IHDR', `${rel}: IHDR ausente`);
  const w = buf.readUInt32BE(16);
  const h = buf.readUInt32BE(20);
  ok(w === 1024 && h === 1024, `${rel}: esperado 1024x1024, obtido ${w}x${h}`);
  ok(buf[25] === 6, `${rel}: canal alfa ausente (tipo de cor ${buf[25]})`);
  const hash = crypto.createHash('sha256').update(buf).digest('hex');
  ok(!miniHashes.has(hash), `miniatura duplicada: ${rel}`);
  miniHashes.add(hash);
  for (const size of [256, 96]) {
    const u = `assets/characters/miniatures/ui/char_${id}_${size}.png`;
    ok(exists(u), `miniatura UI ausente: ${u}`);
    if (exists(u)) {
      const s = pngSize(u);
      ok(s.w === size && s.h === size, `${u}: esperado ${size}x${size}, obtido ${s.w}x${s.h}`);
    }
  }
  miniOk++;
}
ok(miniOk === 50, `miniaturas validas: ${miniOk}/50`);
ok(miniHashes.size === 50, `miniaturas unicas: ${miniHashes.size}/50`);
for (let i = 1; i <= 50; i++) {
  const id = String(i).padStart(2, '0');
  const rel = `assets/animations/heroes/hero_${id}.png`;
  if (exists(rel)) {
    const s = pngSize(rel);
    ok(s.w === 576 && s.h === 1248, `${rel}: esperado 576x1248 (6x13 de 96), obtido ${s.w}x${s.h}`);
  }
}
for (const [name, dims] of Object.entries(MONSTER_KINDS)) {
  const rel = `assets/animations/enemies/${name}.png`;
  ok(exists(rel), `folha de monstro ausente: ${name}`);
  if (exists(rel)) {
    const s = pngSize(rel);
    ok(s.w === dims[0] * 6 && s.h === dims[0] * dims[1], `${rel}: esperado ${dims[0] * 6}x${dims[0] * dims[1]}, obtido ${s.w}x${s.h}`);
  }
  const still = `assets/sprites/enemies/${name}.png`;
  ok(exists(still), `still de monstro ausente: ${name}`);
  if (exists(still)) {
    const s = pngSize(still);
    ok(s.w === 1024 && s.h === 1024, `${still}: esperado 1024x1024, obtido ${s.w}x${s.h}`);
  }
}
const ELEMENTS = ['steel', 'fire', 'ice', 'lightning', 'earth', 'wind', 'water', 'dark', 'light', 'nature', 'arcane', 'void'];
for (const el of ELEMENTS) {
  const rel = `assets/audio/sfx/vfx_${el}.wav`;
  ok(exists(rel), `SFX de VFX ausente: ${rel}`);
  if (exists(rel)) {
    const b = fs.readFileSync(path.join(root, rel));
    ok(b.length > 1000 && b.toString('ascii', 0, 4) === 'RIFF', `SFX invalido: ${rel}`);
  }
}
for (const f of ['scripts/effects/vfx_library.gd', 'scripts/effects/skill_vfx.gd', 'tools/visual/build_visual_assets.py']) {
  ok(exists(f), `arquivo da reconstrucao visual ausente: ${f}`);
}
ok(exists('data/visual_manifest.json'), 'manifesto visual ausente');
if (exists('data/visual_manifest.json')) {
  const m = readJSON('data/visual_manifest.json');
  ok(m.chars && Object.keys(m.chars).length === 50, `manifesto: chars=${m.chars && Object.keys(m.chars).length}`);
  ok(m.monsters && Object.keys(m.monsters).length === 16, `manifesto: monsters=${m.monsters && Object.keys(m.monsters).length}`);
  ok(m.sfx && Object.keys(m.sfx).length === 12, `manifesto: sfx=${m.sfx && Object.keys(m.sfx).length}`);
  ok(m.hero_cell === 96 && m.miniature_size === 1024, `manifesto: hero_cell/miniature_size invalidos`);
  ok(Array.isArray(m.hero_rows) && m.hero_rows.length === 13, `manifesto: hero_rows=${m.hero_rows && m.hero_rows.length}`);
  ok(Array.isArray(m.boss_rows) && m.boss_rows.length === 15, `manifesto: boss_rows=${m.boss_rows && m.boss_rows.length}`);
  ok(Array.isArray(m.monster_rows) && m.monster_rows.length === 9, `manifesto: monster_rows=${m.monster_rows && m.monster_rows.length}`);
  ok(Array.isArray(m.elements) && m.elements.length === 12, `manifesto: elements=${m.elements && m.elements.length}`);
}
ok(exists('tests/visual_runner.gd') && exists('tests/visual_runner.tscn'), 'runner visual ausente');
ok(exists('tests/feature_runner.gd') && exists('tests/feature_runner.tscn'), 'runner de recursos ausente');
ok(exists('tests/perf_runner.gd') && exists('tests/perf_runner.tscn'), 'runner de performance ausente');
ok(exists('tools/measure_perf.sh'), 'script de medicao de performance ausente');
ok(exists('store/screenshots/13_boss_fight.png'), 'captura do chefe ausente');
if (exists('store/screenshots/13_boss_fight.png')) {
  const s = pngSize('store/screenshots/13_boss_fight.png');
  ok(s.w === 1280 && s.h === 720, `13_boss_fight.png: esperado 1280x720, obtido ${s.w}x${s.h}`);
}
ok(storeMd.includes('store/screenshots/13_boss_fight.png'), 'STORE.md nao referencia 13_boss_fight.png');
ok(fs.readFileSync(path.join(root, 'tools/verify_ui.sh'), 'utf8').includes('--import'), 'verify_ui.sh nao importa o projeto em checkout limpo');
ok(storeMd.includes('verify_ui.sh'), 'STORE.md nao menciona a verificacao automatica de layout');
ok(fs.readFileSync(path.join(root, 'CHECKLIST.md'), 'utf8').includes('verify_ui.sh'), 'CHECKLIST.md nao menciona verify_ui.sh');
ok(fs.readFileSync(path.join(root, 'CHANGELOG.md'), 'utf8').includes('verify_ui.sh'), 'CHANGELOG.md nao menciona verify_ui.sh');

// ---------------------------------------------------------------- resultado
if (errors.length === 0) {
  console.log(`DATA TEST OK — 50 personagens, ${totalSkills} habilidades, 400 ícones e assets completos.`);
  process.exit(0);
} else {
  console.error('DATA TEST FALHOU:');
  for (const e of errors) console.error(' - ' + e);
  process.exit(1);
}
