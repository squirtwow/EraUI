// Forever's trainer prices, by class and spell ID, into Tools/ForeverTrainerPrices.json.
// Forever reworked every class's training costs at launch (same price for every spell
// of a level, 206-207 gold from 1 to 60), and they're server-side, so no client table
// has them. These come from What's Training? by Sveng, MIT licence (its notice ships
// as LICENSE-TrainerPrices.txt). Prices only: no code is taken.
//   node Tools/ImportForeverTrainerPrices.mjs "<AddOns>/WhatsTraining/Classes/Camelot"
import {readFile,writeFile} from 'node:fs/promises';
import {join,dirname} from 'node:path';
import {fileURLToPath} from 'node:url';
import assert from 'node:assert/strict';
const root=dirname(dirname(fileURLToPath(import.meta.url)));
const from=process.argv[2];assert(from,'Pass the folder holding the class price files');
const classes={};
for(const name of ['WARRIOR','PALADIN','HUNTER','ROGUE','PRIEST','SHAMAN','MAGE','WARLOCK','DRUID']){
 const text=await readFile(join(from,name[0]+name.slice(1).toLowerCase()+'.lua'),'utf8');
 const prices={};
 for(const m of text.matchAll(/\bid\s*=\s*(\d+)\s*,\s*cost\s*=\s*(\d+)/g)){
  const id=m[1],cost=+m[2];
  assert(prices[id]===undefined||prices[id]===cost,`${name} ${id}: two prices`);
  prices[id]=cost;
 }
 assert(Object.keys(prices).length>80,`${name}: too few prices`);
 classes[name]=prices;
}
await writeFile(join(root,'Tools/ForeverTrainerPrices.json'),JSON.stringify({
 source:"What's Training? by Sveng (Classes/Camelot), MIT licence: see LICENSE-TrainerPrices.txt",
 note:'Copper, before reputation discounts. Read on 28 Dec 2026; class totals match Blizzard\'s 206-207 gold.',
 classes},null,1)+'\n');
console.log(Object.fromEntries(Object.entries(classes).map(([k,v])=>[k,Object.keys(v).length])));
