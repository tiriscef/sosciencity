"""Plans a production chain: which recipes, how many buildings and workers, and which raw inputs a target needs.

Reads 0snapshot/production-data.json (written by classes/production-data-export.lua, refresh it with
generate-snapshot.sh). The game logic it re-implements: the building performance of
classes/entities/manufactory.lua and classes/inhabitants/workforce.lua (worker fill times the happiness
multiplier, turned into a speed bonus), who can work (Workforce.get_employable_count) and the upkeep of
inhabitants (classes/consumption.lua, classes/inhabitants/housing-update.lua) and composting
(classes/entities/composter.lua). Diets come from food_happiness.py (domain/diet.lua). Keep it in sync when that
changes.

Model:
- Steady state, solved as a linear program: every available recipe runs at some rate (crafts per second).
  For every item, production - consumption + raw supply >= target (0 for everything that isn't a target),
  so a surplus is allowed and shown as a byproduct. The solver picks the recipe rates with the lowest cost
  for the chosen objective.
- Available: what the progression graph (classes/progression-graph.lua, the same model as the progression checks)
  says about the tier of --packs: the recipes that are unlocked and craftable there (ingredients obtainable, a
  working machine for the category, staffed by a reachable caste) and the machines that work. The tier is the
  one with exactly these packs, or else the one with the most packs that needs no others. Hidden recipes,
  recycling and handcrafting are left out. Recipes added with --add are always available.
- Raw inputs: items obtainable in the tier that come from the world (mined resources, hand-minable trees and
  plants, offshore pump fluids), even when a recipe makes them too; obtainable items that no candidate recipe
  produces (e.g. the products of script-driven buildings like humus, garbage or tree tapping); and items given
  with --raw. Obtainable means reachable at all, not in which amounts (no ore patches, no composter speed).
- Machine per recipe: the fastest working one, unless --machine prefers another. With --handcraft,
  handcrafting recipes (early game help) run on a pseudo machine "hand" (speed 1). Some have costs that only
  their control stage script charges (the calorie cost of sosciencity-emergency-ration and
  reproduce-asexually), which the planner doesn't see.
- Speed of buildings with a workforce: crafting speed * staffing * happiness multiplier. The happiness
  multiplier is 1 + (work coefficient - 1) * happiness weight, work coefficient = (0.1 * h)^0.7 for h >= 10,
  smootherstep(0.1 * h) below. Workers = buildings * workforce count * staffing (a building can run with a
  lower target worker count, so fractional workers are real).
- Expected product amount = independent_probability * (max - min of shared_probability)
  * (amount, or the mean of amount_min and amount_max) + extra_count_fraction.
- Upkeep (off with --no-upkeep): workers are inhabitants, and only healthy ones work (--healthy). Every
  building with a workforce needs a pseudo item worker:<caste> (or worker:<a/b> when several castes may work
  there, the cheapest caste fills it), which an upkeep pseudo recipe per caste supplies. Per inhabitant it eats
  its daily calories from its diet, each food weighted by density * serving size (Consumption.consume_food), drinks
  (the cheapest obtainable drinking water, or --water) and takes a share of a house (the obtainable one with
  the most room, or --house). Workers balance exactly, so there are no inhabitants beyond what the workplaces
  need, and drinking water also balances exactly. Garbage and food leftovers are reported, not used as supply:
  as supply the solver would keep people around for them. They stay raw inputs, and the raw inputs say how much
  the plan's inhabitants leave and how many more inhabitants like them the rest would take.
- Composting: one step per compostable item, in a full composting silo with --compost-types item types (it
  composts that many times faster, default 1): the item's compost value in humus, one mold for mold producers,
  and the necrofall circles an active silo spawns, mined and shared out over the items it composts. Humus,
  mold and necrofall come only from there; the other scripted items (garbage, food leftovers, eggs, medical
  reports, blood bags) are raw inputs.
- Diet: the caste picks its diet like the game (domain/diet.lua via food_happiness.py) from the offered foods:
  those given with --foods, or else the cheapest ones that make a complete diet (enough food groups for its
  minimum, all essential nutrition tags). Cheapest means the cost per kcal of each food in this plan without
  upkeep (dual values of a first solve). The food happiness of the diet is shown, it doesn't change
  --happiness.
- Not modelled: modules, beacons, productivity (also the mining productivity of some buildings), the
  recipe experience of constants/recipe-experience.lua, caste bonuses, power, building costs, spoilage,
  fluid temperatures, the health effect of the drinking water, population growth (eggs, hatching), the
  producers of eggs, medical reports and blood bags, tree tapping (its products are raw inputs), the
  player's time for mining necrofall circles.

Objectives (--objective, a name or weighted names like raw=1,workers=2): the weights are exchange rates, all
per minute. raw=1,workers=2 means one worker counts like 2 raw items per minute.
- raw: raw inputs per minute, fluids weighted 0.1 (10 fluid units ~ 1 item). Everything that buildings make
  without raw inputs (farms, groundwater pumps, animal husbandry) counts as free here.
- workers: number of workers (their upkeep is in the plan anyway, this is for them being people)
- byproducts: surplus per minute, fluids weighted 0.1. Disposal recipes (burning, landfill, composting) are
  part of the plan, so an easy to dispose of surplus costs only their buildings.
- machines: number of buildings, houses included
Every objective also gets a tiny share of the others so that ties resolve sensibly. Each pure objective has its
blind spot (raw counts whatever buildings make from free inputs as free, however many buildings it takes;
workers counts vanilla machines as free; machines ignores ore and people), so the default mixes them:
raw=1,workers=2,byproducts=0.05,machines=2, measured on the science chains against the ranking raw > workers >
byproducts > machines: raw stays minimal, the fewest workers, byproducts about halved without disposing of
everything, buildings in between. The weights apply per unit and one building moves dozens of items per minute,
so a byproduct weight that sounds small already outweighs buildings: byproducts=0.5 disposes of everything at
any number of buildings. The report shows all four metrics whatever the objective.

Usage, from the mod folder:
    python3 balancing-scripts/production_planner.py automation-science-pack=60
    python3 balancing-scripts/production_planner.py logistic-science-pack=1/s --packs automation,logistic
    python3 balancing-scripts/production_planner.py chemical-science-pack=60 --objective workers
    python3 balancing-scripts/production_planner.py sketch=30 --ban 'paper*' --raw dye --happiness 15
    python3 balancing-scripts/production_planner.py mosaic=20 --recipe some-alternative-recipe -v
Rates are per minute unless they end in /s or /h.

Trying changes without touching the mod (* marks changed recipes in the output):
    --add 'quick-sketch: paper + 0.5 dye -> sketch, 1s, atelier'   a new recipe, always available
    --set sketch.energy=3 --set sketch.in.dye=0 --set sketch.out.sketch=2
    --set-machine atelier.workers=6 --set-machine atelier.speed=1.5

Comparing: every --compare solves the base command plus its options and shows all scenarios side by side
(buildings, workers per caste, raw inputs, recipes that only some scenarios use):
    python3 balancing-scripts/production_planner.py automation-science-pack=60 \\
        --compare "--recipe dye" --compare "--objective workers" \\
        --compare "--add 'quick-sketch: paper + 0.5 dye -> sketch, 1s, atelier' --recipe quick-sketch"
"""
import argparse
import copy
import difflib
import fnmatch
import json
import math
import shlex
import sys
from pathlib import Path

import numpy as np
from scipy.optimize import linprog
from scipy.sparse import lil_matrix

import food_happiness

MOD = Path(__file__).resolve().parent.parent
DATA_FILE = MOD / "0snapshot" / "production-data.json"
FORMAT_VERSION = 3

EXCLUDED_CATEGORIES = {"recycling", "parameters"}
HAND = "hand"
HAND_CATEGORIES = {"sosciencity-handcrafting"}

FLUID_RAW_WEIGHT = 0.1
TIEBREAK = 1e-6
IMPORT_COST = 1e4
EPSILON = 1e-9
TICKS_PER_SECOND = 60
DRINKING_WATER = "drinking-water"  # pseudo item: any drinking water the inhabitants accept


def is_exact(item):
    """Items that balance exactly: workers (inhabitants only exist because workplaces need them, they are no
    factory for their own byproducts) and drinking water (inhabitants drink only what they need)."""
    return item.startswith("worker:") or item == DRINKING_WATER


def worker_item(castes):
    """Pseudo item for the workers of a building, 'ember' or 'clockwork/orchid' when several castes can work there."""
    return "worker:" + castes


def as_list(value):
    """Empty Lua tables come out of table_to_json as {}, so treat a dict as a list of its values."""
    if isinstance(value, dict):
        return list(value.values())
    return value or []


# ------------------------------------------------------------------------------------------------
# Data
# ------------------------------------------------------------------------------------------------


def expected_amount(product):
    if product.get("amount") is not None:
        amount = product["amount"]
    else:
        amount = (product["amount_min"] + product["amount_max"]) / 2
    probability = product.get("independent_probability", 1)
    shared = product.get("shared_probability")
    if shared:  # all products of the recipe share one roll, this one drops when it lands in [min, max)
        probability *= shared["max"] - shared["min"]
    return amount * probability + product.get("extra_count_fraction", 0)


def update_net(recipe):
    """Net amount per craft of every item the recipe touches (products - ingredients)."""
    net = {}
    for ingredient in recipe["ingredients"]:
        net[ingredient["name"]] = net.get(ingredient["name"], 0) - ingredient["amount"]
    for product in recipe["products"]:
        net[product["name"]] = net.get(product["name"], 0) + expected_amount(product)
    recipe["net"] = {item: amount for item, amount in net.items() if abs(amount) > EPSILON}


def load_raw(path):
    if not path.exists():
        sys.exit(f"{path} is missing. Generate it with: bash generate-snapshot.sh")
    raw = json.loads(path.read_text())
    if raw.get("format_version") != FORMAT_VERSION:
        sys.exit(f"{path} has format version {raw.get('format_version')}, this script reads {FORMAT_VERSION}. "
                 "Regenerate the snapshot or update the script.")
    return raw


class GameData:
    """The exported game data of one scenario. Modifications change it in place, so every scenario gets a copy."""

    def __init__(self, raw):
        raw = copy.deepcopy(raw)
        self.goods = raw["goods"]
        self.machines = raw["machines"]
        self.tiers = []
        for tier in as_list(raw["tiers"]):
            self.tiers.append({
                "packs": frozenset(as_list(tier["packs"])),
                "recipes": set(as_list(tier["recipes"])),
                "machines": set(as_list(tier["machines"])),
                "goods": set(as_list(tier["goods"])),
                "castes": set(as_list(tier["castes"])),
            })
        self.science_packs = sorted(set().union(*(tier["packs"] for tier in self.tiers)))
        self.world_items = {source["product"]["name"] for source in as_list(raw.get("world_sources"))}
        self.upkeep = raw["sosciencity"]["upkeep"]
        self.composting = raw["sosciencity"]["composting"]
        composted = ({self.composting["humus_item"], self.composting["mold_item"]}
                     | {product["name"] for product in as_list(self.composting["necrofall_products"])})
        # items that buildings insert by script and whose producers aren't modelled (garbage, eggs, ...): raw inputs
        self.scripted_items = {product["item"] for product in as_list(raw["sosciencity"]["scripted_products"])
                               if product["item"] not in composted}
        self.recipes = {}
        for name, recipe in raw["recipes"].items():
            recipe["categories"] = as_list(recipe["categories"])
            recipe["ingredients"] = as_list(recipe["ingredients"])
            recipe["products"] = as_list(recipe["products"])
            recipe["unlocked_by"] = as_list(recipe["unlocked_by"])
            update_net(recipe)
            self.recipes[name] = recipe
        for machine in self.machines.values():
            machine["crafting_categories"] = as_list(machine["crafting_categories"])

    def is_fluid(self, name):
        return self.goods.get(name, {}).get("type") == "fluid"

    def choose_tier(self, packs):
        """The tier with exactly these packs, or else the one with the most packs that needs no others."""
        fitting = [tier for tier in self.tiers if tier["packs"] <= packs]
        return max(fitting, key=lambda tier: len(tier["packs"]))

    def resolve_pack(self, name):
        for candidate in (name, f"{name}-science-pack"):
            if candidate in self.science_packs:
                return candidate
        sys.exit(f"Unknown science pack '{name}'. Known: {', '.join(self.science_packs)}")

    def check_item(self, name):
        if name not in self.goods:
            hint = difflib.get_close_matches(name, self.goods, n=3)
            sys.exit(f"Unknown item or fluid '{name}'." + (f" Did you mean: {', '.join(hint)}?" if hint else ""))

    def check_recipe(self, name):
        if name not in self.recipes:
            hint = difflib.get_close_matches(name, self.recipes, n=3)
            sys.exit(f"Unknown recipe '{name}'." + (f" Did you mean: {', '.join(hint)}?" if hint else ""))

    def check_machine(self, name):
        if name not in self.machines:
            hint = difflib.get_close_matches(name, self.machines, n=3)
            sys.exit(f"Unknown machine '{name}'." + (f" Did you mean: {', '.join(hint)}?" if hint else ""))


# ------------------------------------------------------------------------------------------------
# Modifications (--add, --set, --set-machine)
# ------------------------------------------------------------------------------------------------


def parse_amounts(text, data, what):
    """'2 paper + dye + 0.5 water' -> [{type, name, amount}, ...]. Unknown names become new items."""
    entries = []
    for term in text.split("+"):
        term = term.strip()
        if not term:
            continue
        amount_text, _, name = term.partition(" ")
        try:
            amount = float(amount_text)
            name = name.strip()
        except ValueError:
            amount, name = 1.0, term
        if not name:
            sys.exit(f"Can't read '{term}' in {what}")
        if name not in data.goods:
            print(f"Note: '{name}' doesn't exist in the game, treating it as a new item.")
            data.goods[name] = {"type": "item", "sosciencity": True, "hidden": False, "new": True}
        entries.append({"type": data.goods[name]["type"], "name": name, "amount": amount})
    return entries


def add_recipe(data, text):
    """NAME: INGREDIENTS -> PRODUCTS, TIMEs, CATEGORY or MACHINE"""
    usage = "Use --add 'NAME: 2 paper + dye -> 2 sketch, 3s, atelier' (a crafting category or a machine)."
    name, sep, rest = text.partition(":")
    name = name.strip()
    if not sep or not name or "->" not in rest:
        sys.exit(f"Can't read recipe definition '{text}'. {usage}")
    formula, *options = rest.split(",")
    ingredients_text, _, products_text = formula.partition("->")

    energy, categories, machine = None, [], None
    for option in (o.strip() for o in options):
        if option.endswith("s") and option[:-1].replace(".", "", 1).isdigit():
            energy = float(option[:-1])
        elif option in data.machines:
            machine = option
            categories = [c for c in data.machines[option]["crafting_categories"] if c not in EXCLUDED_CATEGORIES]
        elif any(option in m["crafting_categories"] for m in data.machines.values()) or option in HAND_CATEGORIES:
            categories = [option]
        else:
            sys.exit(f"'{option}' in recipe '{name}' is neither a time (3s), a machine nor a crafting category.")
    if energy is None or not categories:
        sys.exit(f"Recipe '{name}' needs a time and a category or machine. {usage}")

    recipe = {
        "categories": categories,
        "energy": energy,
        "ingredients": parse_amounts(ingredients_text, data, f"recipe '{name}'"),
        "products": parse_amounts(products_text, data, f"recipe '{name}'"),
        "hidden": False,
        "enabled": True,
        "unlocked_by": [],
        "hypothetical": True,
        "machine": machine,
    }
    if not recipe["products"]:
        sys.exit(f"Recipe '{name}' has no products.")
    recipe["main_product"] = recipe["products"][0]["name"]
    update_net(recipe)
    if name in data.recipes:
        print(f"Note: --add replaces the existing recipe '{name}'.")
    data.recipes[name] = recipe


def parse_assignment(text, flag):
    target, sep, value = text.partition("=")
    name, dot, field = target.partition(".")
    if not sep or not dot:
        sys.exit(f"Can't read '{text}', {flag} needs the form NAME.FIELD=VALUE")
    return name.strip(), field.strip(), value.strip()


def set_recipe_field(data, text):
    """RECIPE.energy=N, RECIPE.in.ITEM=N, RECIPE.out.ITEM=N (0 removes the item)"""
    name, field, value = parse_assignment(text, "--set")
    data.check_recipe(name)
    recipe = data.recipes[name]
    amount = float(value)
    if field in ("energy", "time"):
        recipe["energy"] = amount
    elif field.startswith(("in.", "out.")):
        side, _, item = field.partition(".")
        key = "ingredients" if side == "in" else "products"
        entries = [e for e in recipe[key] if e["name"] != item]
        if amount > 0:
            if item not in data.goods:
                print(f"Note: '{item}' doesn't exist in the game, treating it as a new item.")
                data.goods[item] = {"type": "item", "sosciencity": True, "hidden": False, "new": True}
            entries.append({"type": data.goods[item]["type"], "name": item, "amount": amount})
        recipe[key] = entries
    else:
        sys.exit(f"Unknown recipe field '{field}' in '{text}'. Use energy, in.ITEM or out.ITEM.")
    recipe["modified"] = True
    update_net(recipe)


def set_machine_field(data, text):
    """MACHINE.speed=N, MACHINE.workers=N, MACHINE.castes=a/b, MACHINE.happiness_weight=N"""
    name, field, value = parse_assignment(text, "--set-machine")
    data.check_machine(name)
    machine = data.machines[name]
    if field in ("speed", "crafting_speed"):
        machine["crafting_speed"] = float(value)
    elif field in ("workers", "castes", "happiness_weight"):
        workforce = machine.get("workforce") or {"count": 0, "castes": ["?"], "happiness_weight": 1}
        if field == "workers":
            workforce["count"] = float(value)
        elif field == "castes":
            workforce["castes"] = value.split("/")
        else:
            workforce["happiness_weight"] = float(value)
        machine["workforce"] = workforce if workforce["count"] > 0 else None
    else:
        sys.exit(f"Unknown machine field '{field}' in '{text}'. Use speed, workers, castes or happiness_weight.")


# ------------------------------------------------------------------------------------------------
# Building performance (manufactory.lua, workforce.lua)
# ------------------------------------------------------------------------------------------------


def smootherstep(x):
    x = min(max(x, 0), 1)
    return x * x * x * (x * (6 * x - 15) + 10)


def work_coefficient(happiness):
    if happiness < 10:
        return smootherstep(0.1 * happiness)
    return (0.1 * happiness) ** 0.7


def performance(machine, staffing, happiness):
    workforce = machine.get("workforce")
    if not workforce:
        return 1
    weight = workforce.get("happiness_weight") or 0
    return staffing * (1 + (work_coefficient(happiness) - 1) * weight)


# ------------------------------------------------------------------------------------------------
# Problem setup
# ------------------------------------------------------------------------------------------------


class Settings:
    def __init__(self, args, data):
        self.packs = ({data.resolve_pack(p.strip()) for p in args.packs.split(",") if p.strip()}
                      if args.packs else set(data.science_packs))
        self.tier = data.choose_tier(self.packs)
        self.staffing = args.staffing
        self.happiness = args.happiness
        self.preferred_machines = []
        for name in args.machine:
            data.check_machine(name)
            self.preferred_machines.append(name)
        self.bans = args.ban
        self.pins = args.recipe
        for name in self.pins:
            data.check_recipe(name)
        self.raw = set(args.raw)
        for name in self.raw:
            data.check_item(name)
        self.include_hidden = args.include_hidden
        self.handcraft = args.handcraft
        self.objective = parse_objective(args.objective)

        self.upkeep = not args.no_upkeep
        if not 0 < args.healthy <= 1:
            sys.exit("--healthy needs a share between 0 (exclusive) and 1")
        self.healthy = args.healthy
        self.offered_foods = {}
        for text in args.foods:
            caste, sep, names = text.partition("=")
            if not sep or caste not in data.upkeep["castes"]:
                sys.exit(f"Can't read --foods '{text}', use CASTE=food,food with a caste of "
                         f"{', '.join(sorted(data.upkeep['castes']))}")
            foods = [name.strip() for name in names.split(",") if name.strip()]
            for name in foods:
                if name not in data.upkeep["foods"]:
                    hint = difflib.get_close_matches(name, data.upkeep["foods"], n=3)
                    sys.exit(f"'{name}' isn't a food." + (f" Did you mean: {', '.join(hint)}?" if hint else ""))
            self.offered_foods[caste] = foods
        self.water = args.water
        if self.water and self.water not in data.upkeep["drinking_waters"]:
            sys.exit(f"'{self.water}' isn't a drinking water. Known: {', '.join(sorted(data.upkeep['drinking_waters']))}")
        if args.compost_types < 1:
            sys.exit("--compost-types needs at least 1")
        self.compost_types = args.compost_types
        self.preferred_houses = []
        for name in args.house:
            if name not in data.upkeep["houses"]:
                hint = difflib.get_close_matches(name, data.upkeep["houses"], n=3)
                sys.exit(f"Unknown house '{name}'." + (f" Did you mean: {', '.join(hint)}?" if hint else ""))
            self.preferred_houses.append(name)


OBJECTIVES = {"raw", "workers", "byproducts", "machines"}
DEFAULT_OBJECTIVE = "raw=1,workers=2,byproducts=0.05,machines=2"


def parse_objective(text):
    names = OBJECTIVES
    weights = {}
    for part in text.split(","):
        name, _, weight = part.partition("=")
        name = name.strip()
        if name not in names:
            sys.exit(f"Unknown objective '{name}'. Use {', '.join(sorted(names))} or weighted names like workers=1,raw=0.1")
        weights[name] = float(weight) if weight else 1.0
    return weights


def available_recipe_names(data, settings):
    """The tier's usable recipes according to the progression graph, plus the ones added with --add."""
    return settings.tier["recipes"] | {name for name, recipe in data.recipes.items() if recipe.get("hypothetical")}


def choose_machine(data, settings, recipe_name, recipe, machines):
    if recipe.get("machine"):  # added with --add for a specific machine
        return recipe["machine"]
    candidates = [name for name in machines
                  if set(recipe["categories"]) & set(data.machines[name]["crafting_categories"])
                  and data.machines[name].get("fixed_recipe") in (None, recipe_name)]
    if not candidates:
        if settings.handcraft and set(recipe["categories"]) & HAND_CATEGORIES:
            return HAND
        return None
    for preferred in settings.preferred_machines:
        if preferred in candidates:
            return preferred

    def speed(name):
        machine = data.machines[name]
        return machine["crafting_speed"] * performance(machine, settings.staffing, settings.happiness)

    return max(sorted(candidates), key=speed)


class Candidate:
    """A recipe that the solver may use, with its machine and the cost of one craft per second."""

    def __init__(self, data, settings, name, machine_name, with_upkeep):
        recipe = data.recipes[name]
        self.name = name
        self.recipe = recipe
        self.machine = machine_name
        if machine_name == HAND:
            speed, workforce = 1, None
        else:
            machine = data.machines[machine_name]
            speed = machine["crafting_speed"] * performance(machine, settings.staffing, settings.happiness)
            workforce = machine.get("workforce")
        self.machines_per_rate = recipe["energy"] / speed if speed > 0 else math.inf
        self.workers_per_machine = workforce["count"] * settings.staffing if workforce else 0
        self.castes = "/".join(as_list(workforce["castes"])) if workforce else None
        self.net = recipe["net"]
        self.pseudo = False
        if with_upkeep and self.workers_per_machine:
            self.net = dict(self.net)
            self.net[worker_item(self.castes)] = -self.machines_per_rate * self.workers_per_machine


class PseudoCandidate:
    """A step that isn't a recipe: the upkeep of a caste (rate = inhabitants), drinking a water, a caste filling
    the workplaces of a building that several castes can work in."""

    def __init__(self, name, net, machine="-", machines_per_rate=0, byproducts=None):
        self.name = name
        self.recipe = {"net": net}
        self.net = net
        # left behind, only reported: as supply they would compete with the raw supply of the same scripted items,
        # and the solver would keep people around for their garbage
        self.byproducts = byproducts or {}
        self.machine = machine
        self.machines_per_rate = machines_per_rate
        self.workers_per_machine = 0
        self.castes = None
        self.pseudo = True


class CasteUpkeep:
    """What one inhabitant of a caste needs, for the report."""

    def __init__(self, caste, diet, diet_source, food_happiness_result, items_per_second, house, capacity):
        self.diet_source = diet_source
        self.caste = caste
        self.diet = diet
        self.food_happiness = food_happiness_result
        self.items_per_second = items_per_second  # food item -> eaten per inhabitant per second
        self.house = house
        self.capacity = capacity


def choose_house(data, settings, caste):
    """The house for the caste: a preferred one that takes it, else the one with the most room, among the houses
    whose item is obtainable in the tier."""
    goods = settings.tier["goods"]
    houses = {name: house for name, house in data.upkeep["houses"].items()
              if caste in house["capacity"] and any(item in goods for item in as_list(house["items"]))}
    for preferred in settings.preferred_houses:
        if preferred in houses:
            return preferred, houses[preferred]["capacity"][caste]
    if not houses:
        return None, None
    name = max(sorted(houses), key=lambda n: houses[n]["capacity"][caste])
    return name, houses[name]["capacity"][caste]


def is_complete_diet(foods, caste, diet):
    """Enough food groups for the caste's minimum and every essential nutrition tag covered."""
    covered = set().union(*(foods[name]["tags"] for name in diet)) if diet else set()
    return (len({foods[name]["group"] for name in diet}) >= caste["min_count"]
            and all(tag in covered for tag in caste["essential"]))


def cheapest_complete_offer(foods, caste, obtainable, food_costs, calories):
    """The foods to offer: the cheapest per kcal first, until the caste's diet from them is complete.
    Without a complete diet, all of them."""
    ranked = sorted((name for name in obtainable if name in food_costs),
                    key=lambda name: (food_costs[name] / calories[name], name))
    offered = []
    for name in ranked:
        offered.append(name)
        diet, _, _ = food_happiness.build_diet(foods, caste, food_happiness.by_appeal(foods, offered))
        if is_complete_diet(foods, caste, diet):
            return offered
    return ranked


def build_upkeep(data, settings, candidates, food_costs):
    """The upkeep pseudo candidates of every caste reachable in the tier (housing-update.lua, consumption.lua):
    one inhabitant gives `healthy` workers (only healthy ones work, Workforce.get_employable_count) and eats its
    calories from its diet, each food weighted by density * serving size (Consumption.consume_food), drinks, leaves
    garbage and food leftovers (reported, not part of the balance) and takes a share of a house."""
    upkeep = data.upkeep
    foods = food_happiness.parse_foods()
    castes = food_happiness.parse_castes()
    pseudo = []
    report = {}

    for caste in sorted(settings.tier["castes"]):
        needs = upkeep["castes"].get(caste)
        if not needs or caste not in castes:
            continue
        if caste in settings.offered_foods:
            offered, source = settings.offered_foods[caste], "the foods given with --foods"
        else:
            obtainable = [name for name in foods if name in upkeep["foods"] and name in settings.tier["goods"]]
            calories = {name: upkeep["foods"][name]["calories"] for name in obtainable}
            offered = cheapest_complete_offer(foods, castes[caste], obtainable, food_costs, calories)
            source = "the cheapest foods that make a complete diet"
        available = food_happiness.by_appeal(foods, [name for name in offered if name in foods])
        diet, _, _ = food_happiness.build_diet(foods, castes[caste], available)
        happiness = food_happiness.happiness(foods, castes[caste], available)

        net = {worker_item(caste): settings.healthy}
        byproducts = {upkeep["garbage_item"]: needs["garbage_per_tick"] * TICKS_PER_SECOND}
        items_per_second = {}
        if diet:
            calories_per_second = needs["calories_per_tick"] * TICKS_PER_SECOND
            total_weight = sum(upkeep["foods"][name]["consumption_weight"] for name in diet)
            for name in diet:
                food = upkeep["foods"][name]
                eaten = calories_per_second * food["consumption_weight"] / total_weight / food["calories"]
                items_per_second[name] = eaten
                net[name] = -eaten
            byproducts[upkeep["food_leftovers_item"]] = upkeep["food_leftovers_chance"] * sum(items_per_second.values())
        net[DRINKING_WATER] = -needs["water_per_tick"] * TICKS_PER_SECOND

        house, capacity = choose_house(data, settings, caste)
        pseudo.append(PseudoCandidate(f"upkeep:{caste}", net, house or "-", 1 / capacity if capacity else 0,
                                      byproducts))
        report[caste] = CasteUpkeep(caste, diet, source, happiness, items_per_second, house, capacity)

    for water in sorted(upkeep["drinking_waters"]):
        if water == settings.water or (not settings.water and water in settings.tier["goods"]):
            pseudo.append(PseudoCandidate(f"drink:{water}", {water: -1, DRINKING_WATER: 1}))

    groups = {c.castes for c in candidates if c.castes and "/" in c.castes}
    for group in sorted(groups):
        for caste in group.split("/"):
            if caste in report:
                pseudo.append(PseudoCandidate(f"assign:{caste}:{group}", {worker_item(caste): -1, worker_item(group): 1}))

    return pseudo, report


def build_composting(data, settings):
    """One step per compostable item obtainable in the tier (composter.lua): a composter consumes
    (item count) * (item type count) * coefficient items per tick, so a full one with --compost-types types of
    items of this stack size gives the throughput. Each item gives its compost value in humus, mold producers
    one mold, and the composter spawns necrofall circles while it works, whose mined products are shared out
    over the items it composts."""
    composting = data.composting
    goods = settings.tier["goods"]
    composters = [name for name in sorted(composting["composters"]) if name in goods]
    if not composters:
        return []
    composter = composters[0]
    slots = composting["composters"][composter]["inventory_size"]
    circles_per_second = composting["necrofall_per_tick"] * TICKS_PER_SECOND

    steps = []
    for item, value in sorted(composting["compost_values"].items()):
        if item not in goods or item in settings.raw:
            continue
        stack = data.goods[item].get("stack_size") or 1
        items_per_second = slots * stack * settings.compost_types * composting["coefficient"] * TICKS_PER_SECOND
        net = {item: -1}
        net[composting["humus_item"]] = net.get(composting["humus_item"], 0) + value
        if item in as_list(composting["mold_producers"]):
            net[composting["mold_item"]] = net.get(composting["mold_item"], 0) + 1
        for product in as_list(composting["necrofall_products"]):
            share = expected_amount(product) * circles_per_second / items_per_second
            net[product["name"]] = net.get(product["name"], 0) + share
        step = PseudoCandidate(f"compost:{item}", {k: v for k, v in net.items() if abs(v) > EPSILON},
                               composter, 1 / items_per_second)
        step.pseudo = False  # a real building, shown like a recipe
        steps.append(step)
    return steps


def build_candidates(data, settings, targets, with_upkeep=True, food_costs=None):
    available = available_recipe_names(data, settings)
    machines = {name for name in settings.tier["machines"] if not data.machines[name]["hidden"]}

    pinned_products = {}
    for name in settings.pins:
        if name not in available:
            print(f"Note: pinned recipe {name} isn't available with these packs, using it anyway.")
            available.add(name)
        recipe = data.recipes[name]
        main = recipe.get("main_product")
        for item in [main] if main else [item for item, amount in recipe["net"].items() if amount > 0]:
            pinned_products[item] = name

    candidates = []
    skipped_no_machine = []
    for name in sorted(available):
        recipe = data.recipes[name]
        if name not in settings.pins:
            if recipe["hidden"] and not settings.include_hidden:
                continue
            if set(recipe["categories"]) & EXCLUDED_CATEGORIES:
                continue
            if any(fnmatch.fnmatchcase(name, pattern) for pattern in settings.bans):
                continue
            main = recipe.get("main_product")
            if main in settings.raw:
                continue
            if any(amount > 0 and item in pinned_products for item, amount in recipe["net"].items()):
                continue
        if not recipe["net"]:
            continue
        machine = choose_machine(data, settings, name, recipe, machines)
        if machine is None:
            skipped_no_machine.append(name)
            continue
        candidates.append(Candidate(data, settings, name, machine, with_upkeep))
    candidates += build_composting(data, settings)

    upkeep = {}
    if with_upkeep:
        pseudo, upkeep = build_upkeep(data, settings, candidates, food_costs or {})
        candidates += pseudo
    return candidates, upkeep


# ------------------------------------------------------------------------------------------------
# Solver
# ------------------------------------------------------------------------------------------------


class Solution:
    def __init__(self):
        self.rates = {}  # candidate -> crafts per second
        self.supply = {}  # raw item -> per second
        self.imports = {}  # item without a route -> per second
        self.surplus = {}  # item -> per second, beyond the target
        self.item_costs = {}  # item -> what one more unit per second would cost in this plan (dual value)


def solve(data, settings, candidates, targets):
    items = set(targets) | set(settings.raw)
    for candidate in candidates:
        items.update(candidate.net)
    produced = {item for c in candidates for item, amount in c.net.items() if amount > 0}
    obtainable = settings.tier["goods"]
    raw_items = sorted(item for item in items if item in settings.raw
                       or (item in obtainable and (item not in produced or item in data.world_items
                                                   or item in data.scripted_items)))
    items = sorted(items)
    index = {item: i for i, item in enumerate(items)}

    def attempt(with_imports):
        columns = len(candidates) + len(raw_items) + (len(items) if with_imports else 0)
        # A_ub x <= b_ub with A = -(net production), b = -target
        a = lil_matrix((len(items), columns))
        cost = np.zeros(columns)
        # all weights per minute: raw and byproducts per item/min (fluids FLUID_RAW_WEIGHT), workers and machines
        # per worker and building; every objective also gets a tiny share so that ties resolve sensibly
        w = settings.objective
        w_raw, w_workers, w_byproducts, w_machines = (w.get(name, 0) + TIEBREAK
                                                      for name in ("raw", "workers", "byproducts", "machines"))
        weight = {item: (FLUID_RAW_WEIGHT if data.is_fluid(item) else 1) * 60 for item in items}

        for j, candidate in enumerate(candidates):
            surplus = 0
            for item, amount in candidate.net.items():
                a[index[item], j] = -amount
                if not is_exact(item):
                    # the surplus of an item is production - consumption - target, so the sum of all surpluses
                    # is the sum of every column's net amounts, plus a constant
                    surplus += amount * weight[item]
            machines = candidate.machines_per_rate
            workers = machines * candidate.workers_per_machine
            cost[j] = w_machines * machines + w_workers * workers + w_byproducts * surplus
        offset = len(candidates)
        for k, item in enumerate(raw_items):
            a[index[item], offset + k] = -1
            cost[offset + k] = (w_raw + w_byproducts) * weight[item]
        if with_imports:
            offset += len(raw_items)
            for k, item in enumerate(items):
                a[index[item], offset + k] = -1
                cost[offset + k] = IMPORT_COST
        b = np.array([-targets.get(item, 0) for item in items])
        a = a.tocsr()
        exact = [is_exact(item) for item in items]
        ub_rows = [i for i in range(len(items)) if not exact[i]]
        eq_rows = [i for i in range(len(items)) if exact[i]]
        return linprog(cost, A_ub=a[ub_rows], b_ub=b[ub_rows],
                       A_eq=a[eq_rows] if eq_rows else None, b_eq=b[eq_rows] if eq_rows else None,
                       bounds=(0, None), method="highs"), ub_rows, eq_rows

    result, ub_rows, eq_rows = attempt(False)
    with_imports = False
    if result.status == 2:  # infeasible
        result, ub_rows, eq_rows = attempt(True)
        with_imports = True
    if result.status != 0:
        sys.exit(f"The solver failed: {result.message}")

    solution = Solution()
    x = result.x
    # the constraints are -(net) <= -target, so a higher target lowers b: the cost per unit is minus the dual
    for row, marginal in zip(ub_rows, result.ineqlin.marginals):
        solution.item_costs[items[row]] = -marginal
    if eq_rows:
        for row, marginal in zip(eq_rows, result.eqlin.marginals):
            solution.item_costs[items[row]] = -marginal
    for j, candidate in enumerate(candidates):
        if x[j] > EPSILON:
            solution.rates[candidate] = x[j]
    offset = len(candidates)
    for k, item in enumerate(raw_items):
        if x[offset + k] > EPSILON:
            solution.supply[item] = x[offset + k]
    if with_imports:
        offset += len(raw_items)
        for k, item in enumerate(items):
            if x[offset + k] > EPSILON:
                solution.imports[item] = x[offset + k]

    balance = {}
    for candidate, rate in solution.rates.items():
        for item, amount in candidate.net.items():
            balance[item] = balance.get(item, 0) + amount * rate
    for item, amount in list(solution.supply.items()) + list(solution.imports.items()):
        balance[item] = balance.get(item, 0) + amount
    for item, amount in balance.items():
        extra = amount - targets.get(item, 0)
        if extra > 1e-6:
            solution.surplus[item] = extra
    return solution


# ------------------------------------------------------------------------------------------------
# Output
# ------------------------------------------------------------------------------------------------


def per_minute(rate):
    return rate * 60


def fmt(value):
    if 0 < value < 0.005:
        return "<0.01"
    if value >= 100:
        return f"{value:.0f}"
    if value >= 10:
        return f"{value:.1f}"
    return f"{value:.2f}"


def print_table(rows, headers, align):
    widths = [max(len(str(x)) for x in col) for col in zip(headers, *rows)]
    def line(cells):
        return "  ".join(str(c).rjust(w) if a == "r" else str(c).ljust(w) for c, w, a in zip(cells, widths, align))
    print("  " + line(headers))
    for row in rows:
        print("  " + line(row))


def recipe_label(candidate):
    recipe = candidate.recipe
    return candidate.name + ("*" if recipe.get("hypothetical") or recipe.get("modified") else "")


def totals(solution):
    """Buildings (houses included) per machine, workers per caste group and inhabitants per caste."""
    by_machine = {}
    by_caste = {}
    inhabitants = {}
    for candidate, rate in solution.rates.items():
        machines = rate * candidate.machines_per_rate
        if candidate.machine != "-":
            by_machine[candidate.machine] = by_machine.get(candidate.machine, 0) + machines
        if candidate.castes:
            by_caste[candidate.castes] = by_caste.get(candidate.castes, 0) + machines * candidate.workers_per_machine
        if candidate.name.startswith("upkeep:"):
            inhabitants[candidate.name[len("upkeep:"):]] = rate
    return by_machine, by_caste, inhabitants


def left_behind(solution):
    """What the plan's inhabitants leave behind per second, and how many inhabitants there are."""
    left = {}
    inhabitants = 0
    for candidate, rate in solution.rates.items():
        if candidate.name.startswith("upkeep:"):
            inhabitants += rate
        for item, amount in getattr(candidate, "byproducts", {}).items():
            left[item] = left.get(item, 0) + amount * rate
    return left, inhabitants


def metrics(scenario):
    """The four objective metrics of a solved scenario, per minute where it's a rate."""
    solution, data = scenario.solution, scenario.data
    by_machine, by_caste, _ = totals(solution)
    def split(rates):
        items = sum(per_minute(r) for k, r in rates.items() if not data.is_fluid(k))
        fluids = sum(per_minute(r) for k, r in rates.items() if data.is_fluid(k))
        return items, fluids
    raw_items, raw_fluids = split(solution.supply)
    byproduct_items, byproduct_fluids = split({k: r for k, r in solution.surplus.items() if not is_exact(k)})
    return {"raw items": raw_items, "raw fluids": raw_fluids, "workers": sum(by_caste.values()),
            "byproduct items": byproduct_items, "byproduct fluids": byproduct_fluids,
            "buildings": sum(by_machine.values())}


def report_upkeep(scenario):
    settings, solution, upkeep = scenario.settings, scenario.solution, scenario.upkeep
    rates = {c.name: rate for c, rate in solution.rates.items() if c.pseudo}
    print(f"\nUpkeep (healthy share {settings.healthy:g})")
    shown = False
    for caste, info in sorted(upkeep.items()):
        inhabitants = rates.get(f"upkeep:{caste}", 0)
        if inhabitants < EPSILON:
            continue
        shown = True
        house = (f"{fmt(inhabitants / info.capacity)} {info.house} ({info.capacity} each)" if info.house
                 else "no house obtainable in this tier")
        print(f"  {caste}: {fmt(inhabitants)} inhabitants for {fmt(inhabitants * settings.healthy)} workers, {house}")
        if info.diet:
            total, _, missing = info.food_happiness
            print(f"    diet from {info.diet_source}: {', '.join(info.diet)}; food happiness {total:.1f}"
                  + (f", missing essential nutrition: {', '.join(missing)}" if missing else ""))
            print("    eats /min: " + ", ".join(f"{name} {fmt(per_minute(amount * inhabitants))}"
                                              for name, amount in sorted(info.items_per_second.items())))
        else:
            print("    eats nothing obtainable in this tier")
    waters = {name[len("drink:"):]: rate for name, rate in rates.items() if name.startswith("drink:") and rate > EPSILON}
    left, _ = left_behind(solution)
    if left:
        print("  left behind /min (not counted as supply): " + ", ".join(
            f"{item} {fmt(per_minute(amount))}" for item, amount in sorted(left.items())))
    if waters:
        print("  drinking water /min: " + ", ".join(
            f"{name} {fmt(per_minute(rate))} (healthiness {scenario.data.upkeep['drinking_waters'][name]['healthiness']:g})"
            for name, rate in sorted(waters.items())))
    if not shown:
        print("  no workers needed")


def report(scenario, verbose):
    data, settings, targets, solution = scenario.data, scenario.settings, scenario.targets, scenario.solution
    print("Targets: " + ", ".join(f"{item} {fmt(per_minute(rate))}/min" for item, rate in targets.items()))
    tier_packs = sorted(settings.tier["packs"])
    print(f"Tier: {', '.join(tier_packs) or 'no science packs'}"
          + ("" if set(tier_packs) == settings.packs else f" (no tier needs exactly {', '.join(sorted(settings.packs))})"))
    print(f"Staffing {settings.staffing:g}, happiness {settings.happiness:g}, objective "
          + ",".join(f"{k}={v:g}" for k, v in settings.objective.items()))
    for modification in scenario.modifications:
        print(f"Modified: {modification}")

    if solution.imports:
        print("\nNO ROUTE FOUND, imported to make the problem solvable (per minute):")
        for item, rate in sorted(solution.imports.items(), key=lambda kv: -kv[1]):
            print(f"  {item}: {fmt(per_minute(rate))}")

    rows = []
    for candidate, rate in sorted(solution.rates.items(), key=lambda kv: (kv[0].machine, kv[0].name)):
        if candidate.pseudo:
            continue
        machines = rate * candidate.machines_per_rate
        workers = machines * candidate.workers_per_machine
        rows.append([recipe_label(candidate), candidate.machine, fmt(machines), str(math.ceil(machines - 1e-6)),
                     f"{fmt(workers)} {candidate.castes}" if candidate.castes else "",
                     fmt(per_minute(rate))])
    print("\nRecipes" + (" (* = added or changed)" if scenario.modifications else ""))
    print_table(rows, ["recipe", "machine", "count", "built", "workers", "crafts/min"], "llrrll")

    by_machine, by_caste, _ = totals(solution)
    print("\nBuildings: " + ", ".join(f"{name} {fmt(count)}" for name, count in
                                      sorted(by_machine.items(), key=lambda kv: -kv[1])))
    print("Workers:   " + (", ".join(f"{caste} {fmt(count)}" for caste, count in
                                     sorted(by_caste.items(), key=lambda kv: -kv[1])) or "none"))
    m = metrics(scenario)
    print(f"Totals:    raw {fmt(m['raw items'])} items/min + {fmt(m['raw fluids'])} fluid/min, "
          f"workers {fmt(m['workers'])}, byproducts {fmt(m['byproduct items'])} items/min + "
          f"{fmt(m['byproduct fluids'])} fluid/min, buildings {fmt(m['buildings'])}")
    if settings.upkeep:
        report_upkeep(scenario)

    left, inhabitants = left_behind(solution)
    print("\nRaw inputs (per minute)")
    for item, rate in sorted(solution.supply.items(), key=lambda kv: -kv[1]):
        note = " (fluid)" if data.is_fluid(item) else ""
        if item in left and inhabitants > EPSILON:
            per_inhabitant = left[item] / inhabitants
            rest = rate - left[item]
            if rest < EPSILON:
                note = " (the plan's inhabitants leave enough)"
            else:
                note = (f" ({fmt(per_minute(left[item]))} left by the plan's inhabitants, the rest is what "
                        f"about {fmt(rest / per_inhabitant)} more inhabitants like them leave)")
        print(f"  {item}: {fmt(per_minute(rate))}{note}")
    if solution.surplus:
        print("\nByproducts / surplus (per minute)")
        for item, rate in sorted(solution.surplus.items(), key=lambda kv: -kv[1]):
            print(f"  {item}: {fmt(per_minute(rate))}")

    if verbose:
        flows = {}
        for candidate, rate in solution.rates.items():
            for item, amount in candidate.net.items():
                produced, consumed = flows.get(item, (0, 0))
                if amount > 0:
                    produced += amount * rate
                else:
                    consumed -= amount * rate
                flows[item] = (produced, consumed)
        print("\nItem flows (per minute): produced / consumed")
        for item in sorted(flows):
            produced, consumed = flows[item]
            print(f"  {item}: {fmt(per_minute(produced))} / {fmt(per_minute(consumed))}")


def report_comparison(scenarios):
    names = [chr(ord("A") + i) for i in range(len(scenarios))]
    for name, scenario in zip(names, scenarios):
        print(f"{name}: {scenario.label}")
    print("Targets: " + ", ".join(f"{item} {fmt(per_minute(rate))}/min"
                                  for item, rate in scenarios[0].targets.items()))

    summaries = [totals(scenario.solution) for scenario in scenarios]
    rows = []

    def section(title, values_per_scenario, formatter=fmt):
        keys = sorted({key for values in values_per_scenario for key in values},
                      key=lambda k: -max(values.get(k, 0) for values in values_per_scenario))
        total = [sum(values.values()) for values in values_per_scenario]
        rows.append([title] + [formatter(t) if values else "-" for t, values in zip(total, values_per_scenario)])
        for key in keys:
            rows.append(["  " + key] + [formatter(values[key]) if key in values else "-"
                                        for values in values_per_scenario])

    section("Buildings", [s[0] for s in summaries])
    section("Workers", [s[1] for s in summaries])
    if any(s[2] for s in summaries):
        section("Inhabitants", [s[2] for s in summaries])
    for title, fluid in (("Raw items /min", False), ("Raw fluids /min", True)):
        values = [{k: per_minute(v) for k, v in sc.solution.supply.items() if sc.data.is_fluid(k) == fluid}
                  for sc in scenarios]
        if any(values):
            section(title, values)
    for title, fluid in (("Byproducts items /min", False), ("Byproducts fluids /min", True)):
        values = [{k: per_minute(v) for k, v in sc.solution.surplus.items()
                   if sc.data.is_fluid(k) == fluid and not is_exact(k)} for sc in scenarios]
        if any(values):
            rows.append([title] + [fmt(sum(v.values())) if v else "-" for v in values])
    if any(sc.solution.imports for sc in scenarios):
        section("NO ROUTE /min", [{k: per_minute(v) for k, v in sc.solution.imports.items()} for sc in scenarios])

    used = [{recipe_label(c): rate for c, rate in sc.solution.rates.items() if not c.pseudo} for sc in scenarios]
    differing = {name for recipes in used for name in recipes} - set.intersection(*(set(u) for u in used))
    if differing:
        rows.append(["Recipes not in all (crafts/min)"] + [""] * len(scenarios))
        for name in sorted(differing):
            rows.append(["  " + name] + [fmt(per_minute(u[name])) if name in u else "-" for u in used])

    print()
    print_table(rows, [""] + names, "l" + "r" * len(scenarios))


# ------------------------------------------------------------------------------------------------
# Main
# ------------------------------------------------------------------------------------------------


def parse_target(text, data):
    item, sep, rate_text = text.partition("=")
    if not sep:
        sys.exit(f"Target '{text}' needs the form ITEM=RATE, e.g. automation-science-pack=60")
    item = item.strip()
    data.check_item(item)
    divisor = 60
    for suffix, d in (("/s", 1), ("/min", 60), ("/h", 3600)):
        if rate_text.endswith(suffix):
            rate_text, divisor = rate_text[: -len(suffix)], d
            break
    try:
        rate = float(rate_text)
    except ValueError:
        sys.exit(f"Can't read the rate in '{text}'")
    return item, rate / divisor


def build_parser():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("targets", nargs="+", metavar="ITEM=RATE", help="what to make, per minute unless /s or /h")
    parser.add_argument("--packs", help="available science packs, comma-separated (automation,logistic,...); default all")
    parser.add_argument("--objective", default=DEFAULT_OBJECTIVE,
                        help=f"raw, workers, byproducts, machines or weighted per minute like raw=1,workers=2 "
                             f"(default {DEFAULT_OBJECTIVE})")
    parser.add_argument("--recipe", action="append", default=[], metavar="RECIPE",
                        help="make this recipe the only source of its main product (bans every other recipe that "
                             "produces it, byproducts included)")
    parser.add_argument("--ban", action="append", default=[], metavar="PATTERN",
                        help="never use these recipes, shell-style patterns like 'kitchen-*'")
    parser.add_argument("--raw", action="append", default=[], metavar="ITEM",
                        help="treat this item as a raw input instead of making it")
    parser.add_argument("--machine", action="append", default=[], metavar="MACHINE",
                        help="prefer this machine wherever it can craft a recipe")
    parser.add_argument("--staffing", type=float, default=1.0, help="worker fill of staffed buildings (default 1)")
    parser.add_argument("--happiness", type=float, default=10.0,
                        help="worker happiness; 10 = multiplier 1 (default)")
    parser.add_argument("--handcraft", action="store_true", help="also use handcrafting recipes")
    parser.add_argument("--include-hidden", action="store_true", help="also use hidden recipes")
    parser.add_argument("--add", action="append", default=[], metavar="DEFINITION",
                        help="add a hypothetical recipe, always available: "
                             "'NAME: 2 paper + dye -> 2 sketch, 3s, atelier' (time, then a machine or crafting "
                             "category); unknown names become new items; an existing name gets replaced")
    parser.add_argument("--set", action="append", default=[], metavar="RECIPE.FIELD=VALUE",
                        help="change a recipe: RECIPE.energy=3, RECIPE.in.ITEM=2, RECIPE.out.ITEM=2 (0 removes)")
    parser.add_argument("--set-machine", action="append", default=[], metavar="MACHINE.FIELD=VALUE",
                        help="change a machine: MACHINE.speed=1.5, MACHINE.workers=6, MACHINE.castes=ember/orchid, "
                             "MACHINE.happiness_weight=0.5")
    parser.add_argument("--compare", action="append", default=[], metavar="OPTIONS",
                        help="also solve with these extra options (quoted, e.g. \"--recipe dye\") and show all "
                             "scenarios side by side; repeat for more variants")
    parser.add_argument("--no-upkeep", action="store_true",
                        help="leave out what the workers need (food, drinking water, houses) and leave behind")
    parser.add_argument("--healthy", type=float, default=1.0,
                        help="share of inhabitants that are healthy and can work (default 1)")
    parser.add_argument("--foods", action="append", default=[], metavar="CASTE=FOOD,FOOD",
                        help="the foods offered to a caste; it picks its diet from them (default: every food "
                             "obtainable in the tier)")
    parser.add_argument("--water", metavar="WATER", help="the drinking water (default: the cheapest obtainable one)")
    parser.add_argument("--compost-types", type=int, default=1, metavar="N",
                        help="item types that share a composter; it composts N times faster with N types (default 1)")
    parser.add_argument("--house", action="append", default=[], metavar="HOUSE",
                        help="prefer this house for every caste it takes (default: the one with the most room)")
    parser.add_argument("--data", type=Path, default=DATA_FILE, help="path of production-data.json")
    parser.add_argument("-v", "--verbose", action="store_true", help="show produced and consumed amounts per item")
    return parser


class Scenario:
    def __init__(self, label, data, settings, targets, solution, modifications, upkeep):
        self.upkeep = upkeep
        self.label = label
        self.data = data
        self.settings = settings
        self.targets = targets
        self.solution = solution
        self.modifications = modifications


def run_scenario(args, raw, label):
    data = GameData(raw)
    for text in args.add:
        add_recipe(data, text)
    for text in args.set:
        set_recipe_field(data, text)
    for text in args.set_machine:
        set_machine_field(data, text)
    modifications = ([f"--add {t}" for t in args.add] + [f"--set {t}" for t in args.set]
                     + [f"--set-machine {t}" for t in args.set_machine])

    targets = {}
    for text in args.targets:
        item, rate = parse_target(text, data)
        targets[item] = targets.get(item, 0) + rate
    settings = Settings(args, data)
    food_costs = None
    if settings.upkeep and set(settings.tier["castes"]) - set(settings.offered_foods):
        # first pass without upkeep, for what each food would cost in this plan
        first, _ = build_candidates(data, settings, targets, with_upkeep=False)
        food_costs = solve(data, settings, first, targets).item_costs
    candidates, upkeep = build_candidates(data, settings, targets, settings.upkeep, food_costs)
    solution = solve(data, settings, candidates, targets)
    return Scenario(label, data, settings, targets, solution, modifications, upkeep)


def without_compare(argv):
    """The command line minus its --compare options, the base that every variant extends."""
    base = []
    skip = False
    for arg in argv:
        if skip:
            skip = False
        elif arg == "--compare":
            skip = True
        elif not arg.startswith("--compare="):
            base.append(arg)
    return base


def join_compare_values(argv):
    """'--compare X' as '--compare=X': argparse takes a value like '--no-upkeep' for an option otherwise."""
    joined = []
    index = 0
    while index < len(argv):
        if argv[index] == "--compare" and index + 1 < len(argv):
            joined.append("--compare=" + argv[index + 1])
            index += 2
        else:
            joined.append(argv[index])
            index += 1
    return joined


def main():
    parser = build_parser()
    argv = join_compare_values(sys.argv[1:])
    args = parser.parse_args(argv)
    raw = load_raw(args.data)

    if not args.compare:
        report(run_scenario(args, raw, "base"), args.verbose)
        return

    base = without_compare(argv)
    scenarios = [run_scenario(parser.parse_args(base), raw, "base")]
    for options in args.compare:
        variant = parser.parse_args(base + shlex.split(options))
        if variant.data != args.data:
            sys.exit("--data can't change within a comparison")
        scenarios.append(run_scenario(variant, raw, options))
    report_comparison(scenarios)


if __name__ == "__main__":
    main()
