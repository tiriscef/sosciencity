---------------------------------------------------------------------------------------------------
-- << class for recipes >>
--- @class RecipePrototype
Tirislib.Recipe = {}

-- this makes an object of this class call the class methods (if it has no own method)
-- lua is weird
Tirislib.Recipe.__index = Tirislib.Recipe

--- Class for arrays of recipes. Setter-functions can be called on them.
--- @class RecipePrototypeArray
Tirislib.RecipeArray = {}
Tirislib.RecipeArray.__index = Tirislib.PrototypeArray.__index

-- << getter functions >>

--- Gets the RecipePrototype of the given name. If no such Recipe exists, a dummy object will be returned instead.
--- @param name string
--- @return RecipePrototype prototype
--- @return boolean found
function Tirislib.Recipe.get_by_name(name)
    local ret, found = Tirislib.Prototype.get("recipe", name, Tirislib.Recipe)
    return ret, found
end

--- Creates the RecipePrototype metatable for the given prototype.
--- @param prototype table
--- @return RecipePrototype
function Tirislib.Recipe.get_from_prototype(prototype)
    setmetatable(prototype, Tirislib.Recipe)
    return prototype
end

--- Unified function for the get_by_name and for the get_from_prototype functions.
--- @param name string|table
--- @return RecipePrototype prototype
--- @return boolean? found
function Tirislib.Recipe.get(name)
    if type(name) == "string" then
        return Tirislib.Recipe.get_by_name(name)
    else
        return Tirislib.Recipe.get_from_prototype(name)
    end
end

--- Creates an iterator over all RecipePrototypes.
--- @return function
--- @return string
--- @return RecipePrototype
function Tirislib.Recipe.iterate()
    local index, value

    local function _next()
        index, value = next(data.raw["recipe"] or {}, index)

        if index then
            setmetatable(value, Tirislib.Recipe)
            return index, value
        end
    end

    return _next, index, value
end

--- Returns an RecipePrototypeArray with all RecipePrototypes.
--- @return RecipePrototypeArray prototypes
function Tirislib.Recipe.all()
    local array = {}
    setmetatable(array, Tirislib.RecipeArray)

    for _, recipe in Tirislib.Recipe.iterate() do
        array[#array + 1] = recipe
    end

    return array
end

-- << creation >>

local function add_basic_structure(prototype)
    prototype.type = prototype.type or "recipe"
    prototype.ingredients = prototype.ingredients or {}
    prototype.results = prototype.results or {}
end

--- Creates an RecipePrototype from the given prototype table.
--- @param prototype table
--- @return RecipePrototype prototype
function Tirislib.Recipe.create(prototype)
    add_basic_structure(prototype)

    Tirislib.Prototype.create(prototype)
    return Tirislib.Recipe.get(prototype)
end

--- Copies the given RecipePrototype and adds the copy to data.raw. If the given recipe couldn't be found, a dummy object will be returned.
--- @param name string|table
--- @param new_name string
--- @return RecipePrototype prototype
--- @return boolean found
function Tirislib.Recipe.copy(name, new_name)
    local recipe, found = Tirislib.Recipe.get(name)

    if found then
        local new = Tirislib.Tables.recursive_copy(recipe)
        new.name = new_name
        return Tirislib.Recipe.create(new), true
    else
        return recipe --[[the dummy object]], false
    end
end

-- << manipulation >>

--- Iterator over the recipe's ingredients. Makes sure the ingredients table is set. 
--- @return function
--- @return table
function Tirislib.Recipe:iterate_ingredients()
    self.ingredients = self.ingredients or {}
    return next, self.ingredients
end

--- Iterator over the recipe's results. Makes sure the results table is set. 
--- @return function
--- @return table
function Tirislib.Recipe:iterate_results()
    self.results = self.results or {}
    return next, self.results
end

--- Default values for some possible keys.
local default_values = {
    energy_required = 0.5,
    emissions_multiplier = 1,
    requester_paste_multiplier = 30,
    overload_multiplier = 0,
    enabled = true,
    hidden = false,
    hide_from_stats = false,
    hide_from_player_crafting = false,
    allow_decomposition = true,
    allow_as_intermediate = true,
    allow_intermediates = true,
    always_show_made_in = false
}

--- Sets the given field to the given value.
--- @param key string
--- @param value any
--- @return RecipePrototype itself
function Tirislib.Recipe:set_field(key, value)
    self[key] = value

    return self
end

--- Sets all of the given fields.
--- @param fields table
--- @return RecipePrototype itself
function Tirislib.Recipe:set_fields(fields)
    if fields then
        for key, value in pairs(fields) do
            Tirislib.Recipe.set_field(self, key, value)
        end
    end

    return self
end

--- Returns the content of the given field.
--- - If the field isn't set, the default value will be returned.
--- @param field string
--- @return any value of the field
function Tirislib.Recipe:get_field(field)
    return self[field] ~= nil and self[field] or default_values[field]
end

--- Returns the item or fluid prototype whose icon the game uses for this recipe: the main_product,
--- or the single result when main_product isn't set. An empty main_product means the recipe has none.
--- @return BasePrototype?
function Tirislib.Recipe:get_main_product()
    local main_product = self.main_product
    if main_product == "" then
        return nil
    end

    local entry
    if main_product then
        for _, result in Tirislib.Recipe.iterate_results(self) do
            if result.name == main_product then
                entry = result
                break
            end
        end
    elseif self.results and #self.results == 1 then
        entry = self.results[1]
    end

    if not entry then
        return nil
    end
    local product, found = (entry.type == "fluid" and Tirislib.Fluid or Tirislib.Item).get_by_name(entry.name)
    return found and product or nil
end

--- Returns the name the game shows for this recipe: its own, else the one of its main product if that has the
--- recipe's name, else the recipe-name key. The game doesn't take the name of a main product with another name.
--- @return locale
function Tirislib.Recipe:get_localised_name()
    if self.localised_name then
        return self.localised_name
    end
    local product = Tirislib.Recipe.get_main_product(self)
    if product and product.name == self.name then
        return product:get_localised_name()
    end
    return {"recipe-name." .. self.name}
end

--- Returns the recipe's own description, else the recipe-description key.<br>
--- Never the main product's: the game shows that one below the recipe's anyway. The default key often doesn't
--- exist, and the game then drops the whole description, including anything combined with it. Wrap combinations
--- in a "?" fallback.
--- @return locale
function Tirislib.Recipe:get_localised_description()
    return self.localised_description or {"recipe-description." .. self.name}
end

--- Copies the icon of the item with the given name to this RecipePrototype.
--- @param item_name string
--- @return RecipePrototype itself
function Tirislib.Recipe:copy_icon_from_item(item_name)
    if not item_name then
        item_name = self.name
    end

    local item, found = Tirislib.Item.get_by_name(item_name)

    if found then
        self.icon = item.icon
        self.icons = item.icons
        self.icon_size = item.icon_size
    end

    return self
end

--- Returns the name of the result of this recipe. If there is more than one result, then the first one will be returned.
--- @return string
function Tirislib.Recipe:get_first_result()
    for _, current_result in Tirislib.Recipe.iterate_results(self) do
        return current_result.name
    end
end

--- Returns the ProductPrototype for the specified result, if that recipe contains it.
--- @param name string
--- @param _type string
--- @return RecipeEntryPrototype?
function Tirislib.Recipe:get_result(name, _type)
    for _, result in Tirislib.Recipe.iterate_results(self) do
        if result.name == name and result.type == _type then
            return result
        end
    end
end

--- Adds the given result to the recipe.
--- @param result RecipeEntryPrototype?
--- @return RecipePrototype itself
function Tirislib.Recipe:add_result(result, suppress_merge)
    if not result then
        return self
    end

    if not suppress_merge then
        for _, current_result in Tirislib.Recipe.iterate_results(self) do
            if Tirislib.RecipeEntry.can_be_merged(current_result, result) then
                Tirislib.RecipeEntry.merge(current_result, result)
                return self
            end
        end
    end

    table.insert(self.results, Tirislib.Tables.copy(result))
    return self
end

--- Adds the given results to the recipe.
--- @param results table of RecipeEntryPrototypes
--- @param suppress_merge boolean? if the result should be merged with a similar other result prototype
--- @return RecipePrototype itself
function Tirislib.Recipe:add_result_range(results, suppress_merge)
    if not results then
        return self
    end

    for _, entry in pairs(results) do
        Tirislib.Recipe.add_result(self, entry, suppress_merge)
    end

    return self
end

--- Adds a newly constructed RecipeEntryPrototype to the recipe.
--- @param result string
--- @param amount number
--- @param _type string?
--- @return RecipePrototype itself
function Tirislib.Recipe:add_new_result(result, amount, _type, suppress_merge)
    Tirislib.Recipe.add_result(
        self,
        Tirislib.RecipeEntry.create_product_prototype(result, amount, _type),
        suppress_merge
    )

    return self
end

--- Returns the name of the ingredient of this recipe. If there is more than one ingredient, then the first one will be returned.
--- @return string
function Tirislib.Recipe:get_first_ingredient()
    for _, current_ingredient in Tirislib.Recipe.iterate_ingredients(self) do
        return current_ingredient.name
    end
end

--- Returns the IngredientPrototype for the specified ingredient, if that recipe contains it.
--- @param name string
--- @param _type string
--- @return RecipeEntryPrototype?
function Tirislib.Recipe:get_ingredient(name, _type)
    for _, ingredient in Tirislib.Recipe.iterate_ingredients(self) do
        if ingredient.name == name and ingredient.type == _type then
            return ingredient
        end
    end
end

--- Adds the given ingredient to the recipe.
--- @param ingredient RecipeEntryPrototype?
--- @return RecipePrototype itself
function Tirislib.Recipe:add_ingredient(ingredient)
    if not ingredient then
        return self
    end

    -- check if the recipe already has an entry for this ingredient
    for _, current_ingredient in Tirislib.Recipe.iterate_ingredients(self) do
        if Tirislib.RecipeEntry.can_be_merged(current_ingredient, ingredient) then
            Tirislib.RecipeEntry.merge(current_ingredient, ingredient)
            return self
        end
    end

    -- create a copy to avoid reference bugs
    table.insert(self.ingredients, Tirislib.Tables.copy(ingredient))
    return self
end

--- Adds the given ingredients to the recipe.
--- @param ingredients table? of RecipeEntryPrototypes
--- @return RecipePrototype itself
function Tirislib.Recipe:add_ingredient_range(ingredients)
    if not ingredients then
        return self
    end

    for _, entry in pairs(ingredients) do
        Tirislib.Recipe.add_ingredient(self, entry)
    end

    return self
end

--- Adds a newly constructed RecipeEntryPrototype to the recipe.
--- @param ingredient string
--- @param amount number
--- @param _type string?
--- @return RecipePrototype itself
function Tirislib.Recipe:add_new_ingredient(ingredient, amount, _type)
    Tirislib.Recipe.add_ingredient(self, {type = _type or "item", name = ingredient, amount = amount})

    return self
end

--- Removes the ingredient with the given name and type.
--- @param name string
--- @param _type string? defaults to 'item'
--- @return RecipePrototype itself
function Tirislib.Recipe:remove_ingredient(name, _type)
    _type = _type or "item"

    for index = #self.ingredients, 1, -1 do
        local ingredient = self.ingredients[index]
        if ingredient.name == name and ingredient.type == _type then
            table.remove(self.ingredients, index)
        end
    end

    return self
end

--- Removes the results with the given name and type.
--- @param name string
--- @param _type string? defaults to 'item'
--- @return RecipePrototype itself
function Tirislib.Recipe:remove_result(name, _type)
    _type = _type or "item"

    for index = #self.results, 1, -1 do
        local result = self.results[index]
        if result.name == name and result.type == _type then
            table.remove(self.results, index)
        end
    end

    return self
end

--- Replaces the specified ingredient.
--- @param name string
--- @param replacement_name string
--- @param _type string? defaults to 'item'
--- @param replacement_type string? defaults to 'item'
--- @param amount_fn function? defaults to identity
--- @return RecipePrototype itself
function Tirislib.Recipe:replace_ingredient(name, replacement_name, _type, replacement_type, amount_fn)
    _type = _type or "item"
    replacement_type = replacement_type or "item"

    for _, ingredient in Tirislib.Recipe.iterate_ingredients(self) do
        if ingredient.name == name and ingredient.type == _type then
            ingredient.name = replacement_name
            ingredient.type = replacement_type
            if amount_fn then
                Tirislib.RecipeEntry.transform_amount(ingredient, amount_fn)
            end
        end
    end

    return self
end

--- Replaces the specified ingredient.
--- @param result_name string
--- @param replacement_name string
--- @param result_type string? defaults to 'item'
--- @param replacement_type string? defaults to 'item'
--- @param amount_fn function? defaults to identity
--- @return RecipePrototype itself
function Tirislib.Recipe:replace_result(result_name, replacement_name, result_type, replacement_type, amount_fn)
    result_type = result_type or "item"
    replacement_type = replacement_type or "item"

    for _, result in Tirislib.Recipe.iterate_results(self) do
        if result.name == result_name and result.type == result_type then
            result.name = replacement_name
            result.type = replacement_type
            if amount_fn then
                Tirislib.RecipeEntry.transform_amount(result, amount_fn)
            end
        end
    end

    return self
end

--- Adds a catalyst to the recipe. That means an ingredient that is also an output.
--- @param name string
--- @param _type string
--- @param amount integer
--- @param retrieval number probability
--- @return RecipePrototype itself
function Tirislib.Recipe:add_catalyst(name, _type, amount, retrieval)
    _type = _type or "item"

    retrieval = retrieval or 1
    amount = amount or 1

    Tirislib.Recipe.add_ingredient(
        self,
        {
            type = _type,
            name = name,
            amount = amount,
            ignored_by_stats = amount
        }
    )
    Tirislib.Recipe.add_result(
        self,
        {
            type = _type,
            name = name,
            amount = amount,
            ignored_by_stats = amount,
            ignored_by_productivity = amount,
            independent_probability = retrieval
        }
    )

    return self
end

--- Removes all ingredients.
--- @return RecipePrototype itself
function Tirislib.Recipe:clear_ingredients()
    self.ingredients = {}
    return self
end

--- Removes all results.
--- @return RecipePrototype itself
function Tirislib.Recipe:clear_results()
    self.results = {}
    return self
end

--- Adds an unlock effect for this recipe to the given technology.
--- @param technology_name string
--- @return RecipePrototype itself
function Tirislib.Recipe:add_unlock(technology_name)
    if not technology_name then
        return self
    end

    local tech, found = Tirislib.Technology.get_by_name(technology_name)

    if found then
        Tirislib.Recipe.set_field(self, "enabled", false)
        tech:add_unlock(self.name)
    else
        Tirislib.Prototype.postpone(Tirislib.Recipe.add_unlock, self, technology_name)
    end

    return self
end

--- Requests of add_unlock_with_item and add_unlock_with_recipe that aren't resolved yet.
--- Array of {recipe = name, item = name, type = type} or {recipe = name, with_recipe = name}.
Tirislib.Recipe.pending_derived_unlocks = {}

--- Unlocks this recipe together with the given item: by the technologies that unlock the recipes producing it,
--- or right from the start if one of those recipes is available from the start.
--- Resolved by Tirislib.Recipe.resolve_derived_unlocks at the end of the data stage, when all unlocks are known.
--- Until then the recipe is disabled, so an item without any producing recipe leaves it locked instead of
--- silently available.
--- @param item_name string
--- @param _type string? "item" (default) or "fluid"
--- @return RecipePrototype itself
function Tirislib.Recipe:add_unlock_with_item(item_name, _type)
    Tirislib.Recipe.set_field(self, "enabled", false)

    local pending = Tirislib.Recipe.pending_derived_unlocks
    pending[#pending + 1] = {recipe = self.name, item = item_name, type = _type or "item"}

    return self
end

--- Unlocks this recipe together with the given recipe: by the same technologies (the earliest of them),
--- or right from the start if that recipe is available from the start.
--- Resolved like add_unlock_with_item; until then the recipe is disabled.
--- @param recipe_name string
--- @return RecipePrototype itself
function Tirislib.Recipe:add_unlock_with_recipe(recipe_name)
    Tirislib.Recipe.set_field(self, "enabled", false)

    local pending = Tirislib.Recipe.pending_derived_unlocks
    pending[#pending + 1] = {recipe = self.name, with_recipe = recipe_name}

    return self
end

--- Returns the recipes whose unlocks the given request copies.
--- @param request table entry of pending_derived_unlocks
--- @return table[] recipe prototypes
local function get_unlock_sources(request)
    if request.with_recipe then
        local source = data.raw["recipe"][request.with_recipe]
        return source and source.name ~= request.recipe and {source} or {}
    end

    local sources = {}
    for _, source in pairs(data.raw["recipe"]) do
        if source.name ~= request.recipe and not source.hidden
            and Tirislib.Recipe.has_result(source, request.item, request.type) then
            sources[#sources + 1] = source
        end
    end
    return sources
end

--- Returns a set of all technologies that are (direct or indirect) prerequisites of the given one.
--- @param technology_name string
--- @param cache table technology name -> ancestor set, shared between calls
--- @return table<string, boolean>
local function get_ancestors(technology_name, cache)
    local cached = cache[technology_name]
    if cached then
        return cached
    end

    local ancestors = {}
    cache[technology_name] = ancestors -- guards against cycles

    local technology = data.raw["technology"][technology_name]
    for _, prerequisite in pairs(technology and technology.prerequisites or {}) do
        ancestors[prerequisite] = true
        for ancestor in pairs(get_ancestors(prerequisite, cache)) do
            ancestors[ancestor] = true
        end
    end

    return ancestors
end

--- Removes the technologies that have another technology of the set among their prerequisites,
--- because the earlier one already unlocks the recipe.
--- @param technologies table<string, boolean>
--- @param cache table
--- @return table<string, boolean>
local function remove_later_technologies(technologies, cache)
    local earliest = {}

    for technology_name in pairs(technologies) do
        local ancestors = get_ancestors(technology_name, cache)
        local has_earlier = false
        for other in pairs(technologies) do
            if other ~= technology_name and ancestors[other] then
                has_earlier = true
                break
            end
        end
        if not has_earlier then
            earliest[technology_name] = true
        end
    end

    return earliest
end

--- Resolves the requests of add_unlock_with_item and add_unlock_with_recipe. A request waits while one of its
--- source recipes is waiting itself, so chains resolve in order. Requests without any source recipe stay pending;
--- the next data stage tries them again, see describe_unresolved_derived_unlocks.
function Tirislib.Recipe.resolve_derived_unlocks()
    local pending = Tirislib.Recipe.pending_derived_unlocks
    if #pending == 0 then
        return
    end

    -- recipe name -> technology names that unlock it
    local unlocked_by = {}
    for _, technology in pairs(data.raw["technology"] or {}) do
        for _, effect in pairs(technology.effects or {}) do
            if effect.type == "unlock-recipe" then
                local technologies = unlocked_by[effect.recipe] or {}
                technologies[#technologies + 1] = technology.name
                unlocked_by[effect.recipe] = technologies
            end
        end
    end

    local ancestor_cache = {}
    local progress = true

    while progress do
        progress = false

        local waiting = {}
        for _, request in pairs(pending) do
            waiting[request.recipe] = true
        end

        local still_pending = {}
        for _, request in pairs(pending) do
            local recipe = data.raw["recipe"][request.recipe]
            local sources = get_unlock_sources(request)
            local blocked = false
            for _, source in pairs(sources) do
                if waiting[source.name] then
                    blocked = true
                end
            end

            if not recipe then
                progress = true -- the recipe got removed, nothing to unlock
            elseif blocked or #sources == 0 then
                still_pending[#still_pending + 1] = request
            else
                local available_at_start = false
                local technologies = {}

                for _, source in pairs(sources) do
                    if source.enabled ~= false then
                        available_at_start = true
                    end
                    for _, technology_name in pairs(unlocked_by[source.name] or {}) do
                        technologies[technology_name] = true
                    end
                end

                if available_at_start then
                    recipe.enabled = true
                else
                    for technology_name in pairs(remove_later_technologies(technologies, ancestor_cache)) do
                        Tirislib.Technology.get_by_name(technology_name):add_unlock(request.recipe)
                        local technologies_of_recipe = unlocked_by[request.recipe] or {}
                        technologies_of_recipe[#technologies_of_recipe + 1] = technology_name
                        unlocked_by[request.recipe] = technologies_of_recipe
                    end
                end
                progress = true
            end
        end

        pending = still_pending
    end

    Tirislib.Recipe.pending_derived_unlocks = pending
end

--- Returns a readable description of every derived unlock request that couldn't be resolved,
--- e.g. "lumber-from-cherry-wood with cherry-wood" or "x with recipe y". After the last data stage these are
--- items that no visible recipe produces (mined or scripted items, or typos) and recipes that don't exist.
--- @return string[]
function Tirislib.Recipe.describe_unresolved_derived_unlocks()
    local descriptions = {}
    for _, request in pairs(Tirislib.Recipe.pending_derived_unlocks) do
        descriptions[#descriptions + 1] =
            request.recipe .. " with " .. (request.with_recipe and ("recipe " .. request.with_recipe) or request.item)
    end
    return descriptions
end

--- Transforms all ingredient entries with the given function.
--- @param fn function
--- @return RecipePrototype itself
function Tirislib.Recipe:transform_ingredient_entries(fn)
    for _, entry in Tirislib.Recipe.iterate_ingredients(self) do
        fn(entry)
    end

    return self
end

--- Transforms all result entries with the given function.
--- @param fn function
--- @return RecipePrototype itself
function Tirislib.Recipe:transform_result_entries(fn)
    for _, entry in Tirislib.Recipe.iterate_results(self) do
        fn(entry)
    end

    return self
end

--- Sets the fluidbox index for every fluid ingredient consecutively.
--- @return RecipePrototype itself
function Tirislib.Recipe:index_fluid_ingredients()
    local index = 1
    for _, entry in Tirislib.Recipe.iterate_ingredients(self) do
        if entry.type == "fluid" then
            entry.fluidbox_index = index
            index = index + 1
        end
    end

    return self
end

--- Sets the fluidbox index for every fluid result consecutively.
--- @return RecipePrototype itself
function Tirislib.Recipe:index_fluid_results()
    local index = 1
    for _, entry in Tirislib.Recipe.iterate_results(self) do
        if entry.type == "fluid" then
            entry.fluidbox_index = index
            index = index + 1
        end
    end

    return self
end


-- << analyze >>

--- Checks if the recipe has the result with the given name and type.
--- @param name string
--- @param _type string? defaults to 'item'
--- @return boolean
function Tirislib.Recipe:has_result(name, _type)
    _type = _type or "item"

    for _, entry in Tirislib.Recipe.iterate_results(self) do
        if entry.type == _type and entry.name == name then
            return true
        end
    end
    return false
end

--- Returns the average yield of the result with the given name and type.
--- @param name string
--- @param _type string? defaults to 'item'
--- @return RecipePrototype itself
function Tirislib.Recipe:get_result_count(name, _type)
    _type = _type or "item"

    local amount = 0
    for _, result in Tirislib.Recipe.iterate_results(self) do
        if result.name == name and result.type == _type then
            amount = amount + Tirislib.RecipeEntry.get_average_yield(result)
        end
    end
    return amount
end

--- Checks if the recipe belongs to the given crafting category.
--- @param category_name string
--- @return boolean
function Tirislib.Recipe:has_category(category_name)
    local categories = self.categories

    return categories ~= nil and Tirislib.Tables.contains(categories, category_name)
end

--- Checks if the recipe has the ingredient with the given name and type.
--- @param name string
--- @param _type string? defaults to 'item'
--- @return boolean
function Tirislib.Recipe:has_ingredient(name, _type)
    _type = _type or "item"

    for _, entry in Tirislib.Recipe.iterate_ingredients(self) do
        if entry.type == _type and entry.name == name then
            return true
        end
    end
    return false
end

--- Returns the count of the ingredient with the given name and type.
--- @param name string
--- @param _type string?
--- @return RecipePrototype itself
function Tirislib.Recipe:get_ingredient_count(name, _type)
    _type = _type or "item"

    for _, ingredient in Tirislib.Recipe.iterate_ingredients(self) do
        if ingredient.name == name and ingredient.type == _type then
            return ingredient.amount
        end
    end

    return 0
end

-- << high level >>

--- Makes sure the recipe's main_product is set explicitly.
local function try_fix_main_product_pains(recipe, product)
    if not recipe.icon and not recipe.icons then
        recipe.main_product = recipe.main_product or product or Tirislib.Recipe.get_first_result(recipe)
    end
end

--- Adds the given ingredient to the recipe, if it contains the given result.
--- @param name string
--- @param _type string
--- @param pairing_name string
--- @param pairing_type string
--- @param amount_fn function? defaults to identity
--- @return RecipePrototype itself
function Tirislib.Recipe:pair_result_with_ingredient(name, _type, pairing_name, pairing_type, amount_fn)
    local result_amount = Tirislib.Recipe.get_result_count(self, name, _type)
    if result_amount == 0 then
        return self
    end

    local amount = amount_fn and amount_fn(result_amount) or result_amount
    Tirislib.Recipe.add_ingredient(
        self,
        {
            type = pairing_type,
            name = pairing_name,
            amount = math.ceil(amount)
        }
    )

    return self
end

--- Adds the given result to the recipe, if it contains the given result.
--- @param name string
--- @param _type string
--- @param pairing_name string
--- @param pairing_type string
--- @param amount_fn function? defaults to identity
--- @param probability number?
--- @return RecipePrototype itself
function Tirislib.Recipe:pair_result_with_result(name, _type, pairing_name, pairing_type, amount_fn, probability)
    local result_amount = Tirislib.Recipe.get_result_count(self, name, _type)
    if result_amount == 0 then
        return self
    end

    local amount = amount_fn and amount_fn(result_amount) or result_amount
    Tirislib.Recipe.add_result(
        self,
        {
            type = pairing_type,
            name = pairing_name,
            amount = math.ceil(amount),
            independent_probability = probability
        }
    )

    try_fix_main_product_pains(self, name)

    return self
end

--- Adds the given result to the recipe, if it contains the given ingredient.
--- @param name string
--- @param _type string
--- @param pairing_name string
--- @param pairing_type string
--- @param amount_fn function? defaults to identity
--- @param probability number?
--- @return RecipePrototype itself
function Tirislib.Recipe:pair_ingredient_with_result(name, _type, pairing_name, pairing_type, amount_fn, probability)
    local ingredient_amount = Tirislib.Recipe.get_ingredient_count(self, name, _type)
    if ingredient_amount == 0 then
        return self
    end

    local amount = amount_fn and amount_fn(ingredient_amount) or ingredient_amount
    Tirislib.Recipe.add_result(
        self,
        {
            type = pairing_type,
            name = pairing_name,
            amount = math.ceil(amount),
            independent_probability = probability
        }
    )

    try_fix_main_product_pains(self, pairing_name)

    return self
end

--- Adds the given ingredient to the recipe, if it contains the given ingredient.
--- @param name string
--- @param _type string
--- @param pairing_name string
--- @param pairing_type string
--- @param amount_fn function? defaults to identity
--- @return RecipePrototype itself
function Tirislib.Recipe:pair_ingredient_with_ingredient(name, _type, pairing_name, pairing_type, amount_fn)
    local ingredient_amount = Tirislib.Recipe.get_ingredient_count(self, name, _type)
    if ingredient_amount == 0 then
        return self
    end

    local amount = amount_fn and amount_fn(ingredient_amount) or ingredient_amount
    Tirislib.Recipe.add_ingredient(
        self,
        {
            type = pairing_type,
            name = pairing_name,
            amount = math.ceil(amount)
        }
    )

    return self
end

-- << meta stuff >>
local meta = {
    __index = Tirislib.BasePrototype
}

function meta:__call(name)
    return Tirislib.Recipe.get(name)
end

setmetatable(Tirislib.Recipe, meta)
