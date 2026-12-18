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
  for (const key of ['imagem', 'perfil', 'sprite_sheet']) {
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

// ---------------------------------------------------------------- resultado
if (errors.length === 0) {
  console.log(`DATA TEST OK — 50 personagens, ${totalSkills} habilidades, 400 ícones e assets completos.`);
  process.exit(0);
} else {
  console.error('DATA TEST FALHOU:');
  for (const e of errors) console.error(' - ' + e);
  process.exit(1);
}
