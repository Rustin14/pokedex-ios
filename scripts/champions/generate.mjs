// Generates PokedexiOS/Assets/champions.json, with everything a Pokémon Champions team can use.
//
// Usage: cd scripts/champions && npm ci --ignore-scripts && npm run generate
//
// - What is allowed, and the values that Champions changes, come from Pokémon Showdown (@pkmn/mods).
// - Texts, images and the ids of the forms come from the PokéAPI CSV files, at a fixed revision.
// - The names of the Pokémon and of their regional forms are those of pokedex.json.
//
// It gives the same result when repeated, and the file is only replaced if the result is valid.
// To update it, change the versions in package.json, POKEAPI_REVISION and REGULATION.
//
// See docs/adr/0002-datos-de-champions-en-un-json-propio.md

import { readFileSync, renameSync, writeFileSync } from 'node:fs';
import { Dex } from '@pkmn/dex';
import * as champions from '@pkmn/mods/champions';

const POKEAPI_REVISION = 'acf7a9d3a061c6865648e8dc6ce970ae664962fc';
const CSV = `https://raw.githubusercontent.com/PokeAPI/pokeapi/${POKEAPI_REVISION}/data/v2/csv`;
const SPRITES = 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites';
const ASSETS = new URL('../../PokedexiOS/Assets/', import.meta.url);
const STRINGS = new URL('../../PokedexiOS/', import.meta.url);

// Showdown doesn't have the dates.
const REGULATION = { id: 'M-D', start: '2026-12-02T02:00:00Z', end: '2027-03-03T01:59:00Z' };

const SPANISH = '7';
const ENGLISH = '9';
// Games whose texts are used, best first: Scarlet and Violet, Legends: Z-A, Legends: Arceus,
// Brilliant Diamond and Shining Pearl, Sword and Shield.
const TEXT_VERSIONS = ['25', '30', '24', '23', '20'];

// Our translations, because PokéAPI doesn't have these names in Spanish.
const PROVISIONAL_FORMS = {
  greninjabond: 'Greninja (Fuerte Afecto)',
  basculegionf: 'Basculegion (Hembra)',
  squawkabillyyellow: 'Squawkabilly (Plumaje Amarillo)',
  squawkabillywhite: 'Squawkabilly (Plumaje Blanco)',
};

// Our texts for the moves whose effect in Champions contradicts the one described by the other games.
const PROVISIONAL_MOVES = {
  freezedry: {
    english: 'The user rapidly cools the target. This move is super effective on Water types.',
    spanish: 'Enfría de golpe al objetivo. Es supereficaz contra los Pokémon de tipo Agua.',
  },
  makeitrain: {
    english: 'The user attacks by throwing out a mass of coins. This harshly lowers the user’s Sp. Atk stat.',
    spanish: 'Ataca lanzando una gran cantidad de monedas. Reduce mucho el Ataque Especial del usuario.',
  },
  milkdrink: {
    english: 'Restores the HP of the user or an ally by half of its max HP.',
    spanish: 'Restaura la mitad de los PS máximos del usuario o de un aliado.',
  },
  ragefist: {
    english: 'The more times the user has been hit by attacks, the greater the move’s power. The count is reset when the user leaves the battlefield.',
    spanish: 'Cuantos más golpes haya recibido el usuario, mayor será la potencia. La cuenta se reinicia cuando se retira del combate.',
  },
  toxicthread: {
    english: 'Shoots poisonous threads that poison the target and harshly lower its Speed stat.',
    spanish: 'Lanza hilos venenosos que envenenan al objetivo y reducen mucho su Velocidad.',
  },
};

const STATS = {
  hp: 'HP', atk: 'Attack', def: 'Defense', spa: 'Sp. Attack', spd: 'Sp. Defense', spe: 'Speed',
};

const problems = [];
const check = (condition, message) => condition || problems.push(message);
const toID = (text) => text.toLowerCase().replace(/[^a-z0-9]/g, '');
const clean = (text) => text.replace(/\u00ad\s*/g, '').replace(/\s+/g, ' ').trim();
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
const sorted = (list) => [...list].sort((a, b) => (a < b ? -1 : 1));

function parseCSV(text) {
  const rows = [[]];
  // A field, with or without quotes, and what follows it.
  for (const [, quoted, plain, end] of text.matchAll(/(?:"((?:[^"]|"")*)"|([^",\r\n]*))(,|\r?\n|$)/g)) {
    rows.at(-1).push(quoted === undefined ? plain : quoted.replaceAll('""', '"'));
    if (end !== ',') rows.push([]);
  }
  const [header, ...body] = rows;
  return body
    .filter((row) => row.length === header.length)
    .map((row) => Object.fromEntries(header.map((key, index) => [key, row[index]])));
}

async function table(name) {
  const response = await fetch(`${CSV}/${name}.csv`, { headers: { 'User-Agent': 'pokedex-data-script' } });
  if (!response.ok) throw new Error(`${name}.csv: ${response.status}`);
  return parseCSV(await response.text());
}

/** PokéAPI identifiers and texts of the items or the moves, by their Showdown id. */
async function pokeAPITexts(kind) {
  const [rows, names, texts] = await Promise.all([table(`${kind}s`), table(`${kind}_names`), table(`${kind}_flavor_text`)]);
  const byID = new Map(rows.map((row) => [row.id, { identifier: row.identifier, names: {}, texts: {} }]));
  for (const row of names) byID.get(row[`${kind}_id`]).names[row.local_language_id] = clean(row.name);
  for (const row of texts) {
    if (row.language_id !== SPANISH && row.language_id !== ENGLISH) continue;
    (byID.get(row[`${kind}_id`]).texts[row.version_group_id] ??= {})[row.language_id] = clean(row.flavor_text);
  }
  const result = new Map();
  for (const entry of byID.values()) {
    for (const key of [entry.names[ENGLISH] ?? entry.identifier, entry.identifier].map(toID)) {
      if (!result.has(key)) result.set(key, entry);
    }
  }
  return result;
}

/** The name and the description of an item or a move. Both languages describe the same game. */
function texts(entry, { id, name }) {
  const version = TEXT_VERSIONS.find((version) => entry?.texts[version]?.[SPANISH] && entry.texts[version][ENGLISH]);
  check(version, `${name} has no description`);
  check(entry?.names[SPANISH], `${name} has no Spanish name`);
  check(toID(entry?.names[ENGLISH] ?? '') === id, `${name} has another name in PokéAPI`);
  return {
    name: { english: entry?.names[ENGLISH], spanish: entry?.names[SPANISH] },
    description: { english: entry?.texts[version]?.[ENGLISH], spanish: entry?.texts[version]?.[SPANISH] },
  };
}

const [itemTexts, moveTexts, forms, formNames, pokemonRows] = await Promise.all([
  pokeAPITexts('item'), pokeAPITexts('move'), table('pokemon_forms'), table('pokemon_form_names'), table('pokemon'),
]);
const pokedex = JSON.parse(readFileSync(new URL('pokedex.json', ASSETS), 'utf8'));
const abilityNames = new Map(
  [...readFileSync(new URL('en.lproj/Abilities.strings', STRINGS), 'utf8').matchAll(/^"(.+?)" = /gm)]
    .map(([, name]) => [toID(name), name]),
);

const dex = Dex.mod('champions', champions);
const isAllowed = (entry) => entry.exists && !entry.isNonstandard;
const species = dex.species.all().filter((entry) => isAllowed(entry) && entry.tier !== 'Illegal');
const provisional = [];

// MARK: Pokémon

const pokedexByNumber = new Map(pokedex.map((pokemon) => [pokemon.id, pokemon]));
const formByID = new Map(forms.map((form) => [toID(form.identifier), form]));
const namesByForm = new Map();
for (const row of formNames) {
  if (!namesByForm.has(row.pokemon_form_id)) namesByForm.set(row.pokemon_form_id, {});
  namesByForm.get(row.pokemon_form_id)[row.local_language_id] = row;
}
const defaults = new Set(pokemonRows.filter((row) => row.is_default === '1').map((row) => row.id));

/** Showdown shortens some names: "-F" is "-female" in PokéAPI, "-Bond" is "-battle-bond"… */
function pokeAPIForm({ id }) {
  const other = id
    .replace(/^(tauros)(paldea)(combat|blaze|aqua)$/, '$1$2$3breed')
    .replace(/^(meowstic|indeedee|basculegion)f(mega)?$/, '$1female$2')
    .replace(/^meowsticmmega$/, 'meowsticmalemega')
    .replace(/^greninjabond$/, 'greninjabattlebond')
    .replace(/^(squawkabilly)(yellow|white)$/, '$1$2plumage');
  return formByID.get(other);
}

function names(entry) {
  const pokemon = pokedexByNumber.get(entry.num);
  if (!entry.forme) return { english: pokemon.name.english, spanish: pokemon.name.spanish };
  const form = pokeAPIForm(entry);
  const regional = pokemon.forms.find(({ id }) => String(id) === form?.pokemon_id);
  if (regional) return regional.name;

  const { [ENGLISH]: english, [SPANISH]: spanish } = namesByForm.get(form?.id) ?? {};
  let spanishName;
  if (spanish?.form_name) {
    // "Rotom Lavado" and "Mega-Venusaur" are already whole names, but "Hembra" isn't.
    spanishName = spanish.form_name.includes(pokemon.name.spanish)
      ? spanish.form_name
      : `${pokemon.name.spanish} (${spanish.form_name})`;
  } else {
    const [, letter] = entry.forme.match(/Mega(?:-([XYZ]))?$/) ?? [];
    spanishName = PROVISIONAL_FORMS[entry.id]
      ?? (entry.forme.includes('Mega') ? `Mega-${pokemon.name.spanish}${letter ? ` ${letter}` : ''}` : undefined);
    provisional.push(`pokemon.${entry.id}.name`);
  }
  // Only the first of the three forms of Tatsugiri is kept, so its name doesn't need the form.
  const englishName = entry.id === 'tatsugiricurlymega' ? 'Mega Tatsugiri' : english?.pokemon_name;
  return { english: englishName, spanish: spanishName };
}

function battleData(entry) {
  const form = entry.forme ? pokeAPIForm(entry) : undefined;
  check(!entry.forme || (form && !defaults.has(form.pokemon_id)), `${entry.name} has no form in PokéAPI`);
  const image = form?.pokemon_id ?? entry.num;
  const { 0: first, 1: second, H: hidden, S: special } = entry.abilities;
  // Battle Bond is listed in Greninja, but only its other form has it.
  check(!special || species.some((other) => other.baseSpecies === entry.name && other.abilities[0] === special),
    `${special} of ${entry.name} is missing`);
  const ability = (name) => {
    check(abilityNames.has(toID(name)), `${name} is not in Abilities.strings`);
    return abilityNames.get(toID(name));
  };
  return {
    id: entry.id,
    showdownName: entry.name,
    ...(form && { formID: Number(form.pokemon_id) }),
    name: names(entry),
    type: entry.types,
    base: Object.fromEntries(Object.entries(STATS).map(([key, name]) => [name, entry.baseStats[key]])),
    abilities: [first, second].filter(Boolean).map(ability),
    ...(hidden && { hiddenAbility: ability(hidden) }),
    image: {
      sprite: `${SPRITES}/pokemon/${image}.png`,
      thumbnail: `${SPRITES}/pokemon/${image}.png`,
      hires: `${SPRITES}/pokemon/other/official-artwork/${image}.png`,
    },
  };
}

const baseOf = (entry) => dex.species.get(entry.baseSpecies);
const ownMoves = (entry) => Object.keys(champions.Learnsets[entry.id]?.learnset ?? {});
/** As in Showdown, a form without its own moves learns those of its Pokémon. */
const movesOf = (entry) => sorted(ownMoves(entry).length || !entry.forme ? ownMoves(entry) : ownMoves(baseOf(entry)));
/** A form that only changes the look of its Pokémon. */
const isCosmetic = (entry) => entry.forme !== '' && isAllowed(baseOf(entry))
  && ['types', 'baseStats', 'abilities'].every((key) => same(entry[key], baseOf(entry)[key]))
  && same(movesOf(entry), movesOf(baseOf(entry)));

const chosen = species.filter((entry) => !entry.battleOnly);
const cosmetic = chosen.filter(isCosmetic);
const pokemon = chosen.filter((entry) => !cosmetic.includes(entry)).map((entry) => {
  const cosmeticForms = cosmetic.filter((form) => form.baseSpecies === entry.name).map((form) => form.name);
  const megas = species
    .filter((mega) => mega.requiredItem && mega.battleOnly === entry.name)
    .map((mega) => ({ ...battleData(mega), item: toID(mega.requiredItem) }));
  return {
    number: entry.num,
    ...battleData(entry),
    moves: movesOf(entry),
    ...(megas.length && { megas }),
    ...(cosmeticForms.length && { cosmeticForms }),
  };
});

// MARK: Items and moves

const megaStones = new Set(pokemon.flatMap((entry) => entry.megas ?? []).map((mega) => mega.item));
const items = sorted(dex.items.all().filter(isAllowed).map((item) => item.id)).map((id) => {
  const item = dex.items.get(id);
  const entry = itemTexts.get(id);
  return { id, ...texts(entry, item), isMegaStone: megaStones.has(id), image: `${SPRITES}/items/${entry?.identifier}.png` };
});

const moves = sorted(new Set(pokemon.flatMap((entry) => entry.moves))).map((id) => {
  const move = dex.moves.get(id);
  check(isAllowed(move), `${move.name} is not allowed`);
  const text = texts(moveTexts.get(id), move);
  if (PROVISIONAL_MOVES[id]) {
    text.description = PROVISIONAL_MOVES[id];
    provisional.push(`moves.${id}.description`);
  }
  // Champions has its own PP: none goes above 20, and they are already raised to the maximum.
  const pp = Math.min(move.pp, 20);
  return {
    id,
    ...text,
    type: move.type,
    category: move.category,
    ...(move.basePower && { power: move.basePower }),
    ...(move.accuracy !== true && { accuracy: move.accuracy }),
    pp: move.noPPBoosts ? pp : (pp / 5 + 1) * 4,
    priority: move.priority,
    target: move.target,
  };
});

// MARK: Validation

const ids = new Set([...pokemon, ...items, ...moves].map((entry) => entry.id));
check(ids.size === pokemon.length + items.length + moves.length, 'There are repeated ids');
for (const entry of pokemon) {
  check(entry.moves.length, `${entry.showdownName} has no moves`);
  for (const mega of entry.megas ?? []) check(ids.has(mega.item), `${mega.showdownName} has no stone`);
}
for (const entry of [...pokemon, ...pokemon.flatMap((entry) => entry.megas ?? []), ...items, ...moves]) {
  check(entry.name.english && entry.name.spanish, `${entry.id} has no name`);
}
for (const move of moves) check(Number.isInteger(move.pp), `${move.id} has a wrong number of PP`);
for (const item of dex.items.all().filter((item) => isAllowed(item) && item.megaStone)) {
  check(megaStones.has(item.id), `${item.name} is not used by any Pokémon`);
}
if (problems.length) {
  console.error(problems.join('\n'));
  process.exit(1);
}

// MARK: Result

const result = {
  // The Spanish texts that aren't official. For the screens and the tests they are like the others.
  provisionalSpanish: sorted(provisional),
  regulations: [{ ...REGULATION, pokemon: pokemon.map((entry) => entry.id), items: items.map((item) => item.id) }],
  pokemon,
  items,
  moves,
};
// One line per entry: smaller than indenting it, and changes can still be reviewed.
const lines = Object.entries(result).map(
  ([key, list]) => `${JSON.stringify(key)}: [\n${list.map((entry) => JSON.stringify(entry)).join(',\n')}\n]`,
);
const file = new URL('champions.json', ASSETS);
const temporary = new URL('champions.json.tmp', ASSETS);
writeFileSync(temporary, `{\n${lines.join(',\n')}\n}\n`);
renameSync(temporary, file);

const megas = pokemon.flatMap((entry) => entry.megas ?? []);
console.log({
  species: new Set(pokemon.map((entry) => entry.number)).size,
  pokemon: pokemon.length,
  forms: pokemon.filter((entry) => entry.formID).map((entry) => entry.showdownName).join(', '),
  megas: megas.length,
  items: items.length,
  megaStones: megaStones.size,
  moves: moves.length,
  cosmeticForms: cosmetic.length,
  provisional: provisional.length,
});
