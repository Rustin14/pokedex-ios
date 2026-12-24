#!/usr/bin/env python3
"""Completes PokedexiOS/Assets/pokedex.json with data from PokéAPI.

Usage: python3 scripts/update_pokedex.py

It makes a single GraphQL request, needs no dependencies and gives the same result when repeated.
The file is only replaced if the result is valid. After changing the data, increase
`PokemonImportService.currentVersion` so existing installations import it.

- Curated Pokémon (up to LAST_CURATED_ID) keep their data, including how they evolve. Only their
  statistics, Spanish texts, images and the Pokémon they evolve from and into are updated.
- The profile (measures, egg groups, abilities and gender) of those after LAST_CURATED_PROFILE_ID
  also comes from PokéAPI.
- Newer Pokémon are built from PokéAPI.
- Regional forms, and the number of each Pokémon in the Pokédex of each game, always come from
  PokéAPI. Forms go inside their Pokémon with the id that PokéAPI gives them, which is above 10000.

See docs/adr/0001-core-data-como-fuente-local-pokeapi-como-complemento.md
"""

import json
import os
import re
import sys
import urllib.request
from pathlib import Path

URL = "https://graphql.pokeapi.co/v1beta2"
POKEDEX = Path(__file__).resolve().parent.parent / "PokedexiOS/Assets/pokedex.json"
IMAGES = "https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon"

LAST_CURATED_ID = 898
LAST_CURATED_PROFILE_ID = 809
# PokéAPI includes the Hisui Pokémon in the generation of Galar.
HISUI_IDS = range(899, 906)
REGIONS = {9: "Paldea"}
FORM_REGIONS = {"alola": "Alola", "galar": "Galar", "hisui": "Hisui", "paldea": "Paldea"}
# PokéAPI doesn't have the Spanish names of the forms.
TAUROS_BREEDS = {
    10250: "variedad combatiente",
    10251: "variedad ardiente",
    10252: "variedad acuática",
}

STATS = {
    "HP": "hp",
    "Attack": "attack",
    "Defense": "defense",
    "Sp. Attack": "special-attack",
    "Sp. Defense": "special-defense",
    "Speed": "speed",
}
# Male and female percentages by the number of females in every eight Pokémon.
GENDERS = {
    -1: "Genderless", 0: "100:0", 1: "87.5:12.5", 2: "75:25", 4: "50:50", 6: "25:75", 7: "12.5:87.5", 8: "0:100",
}

# Totem and battle-only forms, like Zen Mode, aren't regional forms. The Pokédex of each island is part of
# the Alola one.
QUERY = """
{
  species: pokemonspecies(order_by: {id: asc}) {
    id
    generation_id
    gender_rate
    evolves_from_species_id
    names: pokemonspeciesnames(where: {language: {name: {_in: ["en", "es", "fr", "ja", "zh-hans"]}}}) {
      name genus language { name }
    }
    texts: pokemonspeciesflavortexts(where: {language: {name: {_in: ["en", "es"]}}}) {
      flavor_text version_id language { name }
    }
    eggs: pokemonegggroups(order_by: {egg_group_id: asc}) {
      egggroup { egggroupnames(where: {language: {name: {_eq: "en"}}}) { name } }
    }
    evolutions: pokemonevolutions(order_by: {id: asc}) {
      min_level
      item { itemnames(where: {language: {name: {_eq: "en"}}}) { name } }
    }
    dex_numbers: pokemondexnumbers(
      where: {pokedex: {is_main_series: {_eq: true}, name: {_nregex: "^national$|-(melemele|akala|ulaula|poni)$"}}}
      order_by: {pokedex_id: asc}
    ) {
      pokedex_number
      pokedex { name }
    }
    forms: pokemons(
      where: {
        is_default: {_eq: false}
        name: {_regex: "-(alola|galar|hisui|paldea)(-standard|-[a-z]+-breed)?$", _nregex: "-totem-"}
      }
      order_by: {id: asc}
    ) {
      id
      name
      ...details
      pokemonforms { pokemonformnames(where: {language: {name: {_eq: "en"}}}) { pokemon_name } }
    }
    pokemons(where: {is_default: {_eq: true}}) { ...details }
  }
}

fragment details on pokemon {
  height
  weight
  pokemonstats { base_stat stat { name } }
  pokemontypes(order_by: {slot: asc}) { type { name } }
  pokemonabilities(order_by: {slot: asc}) {
    is_hidden
    ability { abilitynames(where: {language: {name: {_eq: "en"}}}) { name } }
  }
}
"""


def fetch_species():
    request = urllib.request.Request(
        URL,
        data=json.dumps({"query": QUERY}).encode(),
        headers={"Content-Type": "application/json", "User-Agent": "pokedex-data-script"},
    )
    with urllib.request.urlopen(request, timeout=120) as response:
        result = json.load(response)
    if "errors" in result:
        raise ValueError(f"PokéAPI rejected the query: {result['errors']}")
    return {species["id"]: species for species in result["data"]["species"]}


def clean(text):
    """Removes the line breaks of the games, which can follow a hyphen or split a word."""
    text = re.sub("\u00ad\\s*", "", text)
    text = re.sub(r"(?<=\w)-\s+", "-", text)
    return re.sub(r"\s+", " ", text).strip()


def names(species, field="name"):
    return {name["language"]["name"]: name[field].strip() for name in species["names"]}


def texts(species, language):
    """Descriptions by game version."""
    return {
        text["version_id"]: clean(text["flavor_text"])
        for text in species["texts"]
        if text["language"]["name"] == language
    }


def spanish_description(species, english_description):
    """Uses the same game as the English description or, if there is none, the latest one."""
    english, spanish = texts(species, "en"), texts(species, "es")
    versions = [v for v, text in english.items() if v in spanish and text == clean(english_description)]
    return spanish[max(versions or spanish)]


def english_name(item, field):
    return item[field][0]["name"]


def base_stats(pokemon):
    values = {stat["stat"]["name"]: stat["base_stat"] for stat in pokemon["pokemonstats"]}
    return {key: values[name] for key, name in STATS.items()}


def types(pokemon):
    return [slot["type"]["name"].capitalize() for slot in pokemon["pokemontypes"]]


def images(pokemon_id):
    return {
        "sprite": f"{IMAGES}/{pokemon_id}.png",
        "thumbnail": f"{IMAGES}/{pokemon_id}.png",
        "hires": f"{IMAGES}/other/official-artwork/{pokemon_id}.png",
    }


def region(species):
    if species["id"] in HISUI_IDS:
        return "Hisui"
    if species["generation_id"] not in REGIONS:
        raise ValueError(f"Add the region of generation {species['generation_id']} to REGIONS")
    return REGIONS[species["generation_id"]]


def evolution_method(species):
    for evolution in species["evolutions"]:
        if evolution["min_level"]:
            return f"Level {evolution['min_level']}"
    for evolution in species["evolutions"]:
        if evolution["item"]:
            return f"use {english_name(evolution['item'], 'itemnames')}"
    return "Special"


def measure(value, unit):
    """PokéAPI uses decimetres and hectograms."""
    return f"{value / 10:g} {unit}"


def abilities(pokemon):
    return [
        [english_name(slot["ability"], "abilitynames"), str(slot["is_hidden"]).lower()]
        for slot in pokemon["pokemonabilities"]
    ]


def profile(species):
    pokemon = species["pokemons"][0]
    return {
        "height": measure(pokemon["height"], "m"),
        "weight": measure(pokemon["weight"], "kg"),
        "egg": [english_name(egg["egggroup"], "egggroupnames") for egg in species["eggs"]],
        "ability": abilities(pokemon),
        "gender": GENDERS[species["gender_rate"]],
    }


def regional_form(form, species):
    region = next(name for key, name in FORM_REGIONS.items() if f"-{key}" in form["name"])
    spanish = f"{names(species)['es']} de {region}"
    if form["name"].endswith("-breed"):
        spanish += f" ({TAUROS_BREEDS[form['id']]})"
    return {
        "id": form["id"],
        "region": region,
        "name": {
            # Darmanitan is "Standard Galarian Darmanitan".
            "english": form["pokemonforms"][0]["pokemonformnames"][0]["pokemon_name"].removeprefix("Standard "),
            "spanish": spanish,
        },
        "type": types(form),
        "base": base_stats(form),
        "height": measure(form["height"], "m"),
        "weight": measure(form["weight"], "kg"),
        "ability": abilities(form),
        "image": images(form["id"]),
    }


def forms_and_numbers(species):
    return {
        "forms": [regional_form(form, species) for form in species["forms"]],
        "pokedexNumbers": {entry["pokedex"]["name"]: entry["pokedex_number"] for entry in species["dex_numbers"]},
    }


def update_curated(pokemon, species):
    previous = species["evolves_from_species_id"]

    return {
        "id": pokemon["id"],
        "name": {**pokemon["name"], "spanish": names(species)["es"]},
        "type": pokemon["type"],
        "base": base_stats(species["pokemons"][0]),
        "species": pokemon["species"],
        "speciesSpanish": names(species, "genus")["es"],
        "description": pokemon["description"],
        "descriptionSpanish": spanish_description(species, pokemon["description"]),
        "evolution": {"prev": [str(previous), pokemon["evolution"]["prev"][1]]} if previous else {},
        "profile": pokemon["profile"] if pokemon["id"] <= LAST_CURATED_PROFILE_ID else profile(species),
        "image": images(pokemon["id"]),
        "region": pokemon["region"],
        **forms_and_numbers(species),
    }


def build_new(species):
    pokemon = species["pokemons"][0]
    name, genus = names(species), names(species, "genus")
    english, spanish = texts(species, "en"), texts(species, "es")
    version = max(english.keys() & spanish.keys())
    previous = species["evolves_from_species_id"]

    return {
        "id": species["id"],
        "name": {
            "english": name["en"],
            "japanese": name["ja"],
            "chinese": name["zh-hans"],
            "french": name["fr"],
            "spanish": name["es"],
        },
        "type": types(pokemon),
        "base": base_stats(species["pokemons"][0]),
        "species": genus["en"],
        "speciesSpanish": genus["es"],
        "description": english[version],
        "descriptionSpanish": spanish[version],
        "evolution": {"prev": [str(previous), evolution_method(species)]} if previous else {},
        "profile": profile(species),
        "image": images(species["id"]),
        "region": region(species),
        **forms_and_numbers(species),
    }


def update_pokedex(current, species_by_id):
    curated = {pokemon["id"]: pokemon for pokemon in current if pokemon["id"] <= LAST_CURATED_ID}
    pokedex = {
        pokemon_id: update_curated(curated[pokemon_id], species) if pokemon_id in curated else build_new(species)
        for pokemon_id, species in species_by_id.items()
    }

    following = {}
    for pokemon_id, pokemon in pokedex.items():
        if "prev" in pokemon["evolution"]:
            previous, method = pokemon["evolution"]["prev"]
            following.setdefault(int(previous), []).append([str(pokemon_id), method])
    for pokemon_id, steps in following.items():
        pokedex[pokemon_id]["evolution"] = {"next": steps, **pokedex[pokemon_id]["evolution"]}

    return list(pokedex.values())


def validate(pokedex, current):
    ids = [pokemon["id"] for pokemon in pokedex]
    if ids != list(range(1, len(ids) + 1)) or len(ids) < max(len(current), LAST_CURATED_ID):
        raise ValueError("There are missing, repeated or unordered Pokémon")

    for pokemon in pokedex:
        required = [
            pokemon["species"], pokemon["speciesSpanish"], pokemon["description"], pokemon["descriptionSpanish"],
            *pokemon["evolution"].get("prev", []),
        ]
        if not all(required) or not pokemon["profile"]["egg"]:
            raise ValueError(f"Pokémon {pokemon['id']} has missing data")
        validate_details(pokemon, pokemon["profile"])
        for form in pokemon["forms"]:
            validate_details(form, form)

    form_ids = [form["id"] for pokemon in pokedex for form in pokemon["forms"]]
    current_forms = [form for pokemon in current for form in pokemon.get("forms", [])]
    if len(set(form_ids)) != len(form_ids) or len(form_ids) < len(current_forms) or min(form_ids) <= len(ids):
        raise ValueError("There are missing or repeated regional forms")

    numbers = {}
    for pokemon in pokedex:
        for name, number in pokemon["pokedexNumbers"].items():
            numbers.setdefault(name, []).append(number)
    for name, values in numbers.items():
        # The Unova ones start at 0.
        if sorted(values) != list(range(min(values), min(values) + len(values))) or min(values) > 1:
            raise ValueError(f"The Pokédex {name} has missing or repeated numbers")


def validate_details(pokemon, profile):
    required = [
        *pokemon["name"].values(), pokemon["region"], *pokemon["image"].values(), *pokemon["type"],
        *(name for name, _ in profile["ability"]),
    ]
    if not all(required) or not pokemon["type"] or not profile["ability"]:
        raise ValueError(f"Pokémon {pokemon['id']} has missing data")
    if not all(float(profile[key].split()[0]) > 0 for key in ("height", "weight")):
        raise ValueError(f"Pokémon {pokemon['id']} has invalid measures")
    if not all(1 <= value <= 255 for value in pokemon["base"].values()):
        raise ValueError(f"Pokémon {pokemon['id']} has invalid statistics")


def main():
    current = json.loads(POKEDEX.read_text(encoding="utf-8"))
    pokedex = update_pokedex(current, fetch_species())
    validate(pokedex, current)

    temporary = POKEDEX.with_suffix(".tmp")
    temporary.write_text(json.dumps(pokedex, ensure_ascii=False, indent=2), encoding="utf-8")
    os.replace(temporary, POKEDEX)
    print(f"{len(pokedex)} Pokémon saved, {len(pokedex) - len(current)} new")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, IndexError) as error:
        sys.exit(f"The file was not changed: {error!r}")
