// Writes Modules/MacroListData.lua from saved copies of the class macro pages
// of Classic WoW Forever (https://classicwowforever.com/macros/, CC BY 4.0:
// credit, a link and the licence are in the data file's header and on the
// Macro List window). Save each page as <class>.html in one folder, then:
//   node Tools/GenerateMacroList.mjs <folder>
// Nothing is fetched here, and only known slash commands get through.
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const folder = process.argv[2];
if (!folder) throw new Error('usage: node Tools/GenerateMacroList.mjs <folder of saved pages>');
const CLASSES = ['druid', 'hunter', 'mage', 'paladin', 'priest', 'rogue', 'shaman', 'warlock', 'warrior'];
const COMMANDS = new Set(`#showtooltip #show /cast /use /castsequence /startattack /stopattack /stopcasting /stopmacro
  /cancelform /cancelaura /dismount /petattack /petpassive /petfollow /petstay /petdefensive /petaggressive
  /petautocaston /petautocastoff /targetenemy /targetlasttarget /targetlastenemy /target /cleartarget /assist
  /focus /clearfocus /equip /equipslot /equipset /tm /party`.split(/\s+/));
const ENTITIES = { amp: '&', lt: '<', gt: '>', quot: '"', apos: "'", nbsp: ' ' };
const unescape = text => text.replace(/&#x([0-9a-f]+);/gi, (_, n) => String.fromCodePoint(parseInt(n, 16)))
  .replace(/&#(\d+);/g, (_, n) => String.fromCodePoint(Number(n))).replace(/&(\w+);/g, (all, name) => ENTITIES[name] ?? all);
const plain = text => unescape(text.replace(/<[^>]+>/g, '')).replace(/[‘’]/g, "'").replace(/[“”]/g, '"').replace(/[–—]/g, '-');
const line = text => plain(text).replace(/\s+/g, ' ').trim();
const one = (text, pattern) => text.match(pattern)?.[1] ?? '';

const out = [];
let total = 0;
const left = [];
for (const name of CLASSES) {
  const page = readFileSync(join(folder, `${name}.html`), 'utf8').replace(/<script[\s\S]*?<\/script>/g, '');
  const rows = [];
  for (const section of page.match(/<section id="[^"]+" class="mb-panel"[\s\S]*?<\/section>/g) ?? []) {
    const title = line(one(section, /<h2>([\s\S]*?)<\/h2>/));
    for (const card of section.match(/<article class="mc"[\s\S]*?<\/article>/g) ?? []) {
      const macro = {
        name: line(one(card, /<h3>([\s\S]*?)<\/h3>/)),
        about: line(one(card, /<\/h3><p>([\s\S]*?)<\/p>/)),
        needs: line(one(card, /class="mc-needs">([\s\S]*?)<\/p>/)).replace(/^Needs\s+/, ''),
        icon: one(card, /icons\/([^"]+)\.jpg/),
        code: plain(one(card, /<code>([\s\S]*?)<\/code>/)).trim(),
      };
      const bad = macro.code.split('\n').map(l => l.trim().split(/\s/)[0].toLowerCase()).filter(c => c && !COMMANDS.has(c));
      if (bad.length || !macro.name || macro.code.length > 255) { left.push(`${name}: ${macro.name} (${bad.join(' ') || 'too long'})`); continue; }
      const text = [title, macro.name, macro.icon, macro.about, macro.needs];
      if ([...text, macro.code].some(t => /[^\x20-\x7e\n]|\]=\]/.test(t)) || text.some(t => t.includes('\t'))) throw new Error(`${name}: ${macro.name}: odd characters`);
      rows.push(`@${text.join('\t')}\n${macro.code}`);
      total += 1;
    }
  }
  if (!rows.length) throw new Error(`${name}: no macros read`);
  out.push(`D.${name.toUpperCase()} = [=[\n${rows.join('\n')}\n]=]`);
}
writeFileSync(new URL('../Modules/MacroListData.lua', import.meta.url), `local _, EraUI = ...
-- The Macro List's macros (Modules/MacroList.lua), one text per class.
-- Written by Tools/GenerateMacroList.mjs, never by hand.
--
-- Macros by Classic WoW Forever, https://classicwowforever.com/macros/,
-- licensed under CC BY 4.0, https://creativecommons.org/licenses/by/4.0/.
-- Adapted: a few are left out and punctuation is plain. These macros stay
-- under that licence; the rest of EraUI does not.
--
-- A line starting @ is a macro: section, name, icon, what it does and what it
-- needs, split by tabs. The lines under it are the macro itself.
local D = {}
EraUI.MacroListData = D

${out.join('\n\n')}
`);
console.log(`${total} macros; left out ${left.length}:\n${left.join('\n')}`);
