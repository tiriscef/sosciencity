local DiseasedCause = require("enums.diseased-cause")
local DomainEvent = require("enums.domain-event")
local EK = require("enums.entry-key")
local InformationType = require("enums.information-type")
local RecoveryCause = require("enums.recovery-cause")
local WarningType = require("enums.warning-type")

local Castes = require("constants.castes")
local Speakers = require("constants.speakers")
local Time = require("constants.time")

local DomainEvents = require("domain.domain-events")
local Register = require("classes.register")
local Scheduler = require("classes.scheduler")

--- Static class for all the functions that tell the player something through various means.
--- Flying texts, speaker messages, reports, warnings, informations, notifications.
local Communication = {}

--[[
    Data this class stores in storage
    --------------------------------
    storage.past_banter: array of recent lines said (up to 8)

    storage.past_banter_index: int

    storage.(tiriscef): bool (if they are enabled)

    storage.(tiriscef)_banter: bool (if they are allowed to banter)

    storage.reports: table
        [name]: table

    storage.current_reports: table
        [name]: table

    storage.report_ticks: table
        [name]: tick of creation

    storage.information_params: table
        [InformationType]: table of params

    storage.information_ticks: table
        [InformationType]: tick

    storage.warning_params: table
        [WarningType]: table of params

    storage.warning_ticks: table
        [WarningType]: tick

    storage.alert_entries: table
        [WarningType]: table
            [unit_number]: tick of the last warning

    storage.notifications: table
        [unit_number]: table of subscribed players
]]
-- local often used globals for smallish performance gains

local storage

--local logs
local reports
local current_reports
local report_ticks
local reported_event_counts

local information_params
local information_ticks
local warning_params
local warning_ticks
local alert_entries

local notifications
local temporary_texts

local castes = Castes.values

local Table = Tirislib.Tables

local speakers
local allowed_speakers
--- speakers that are allowed to banter, subset of speakers
local banter_speakers

local random = math.random
local pick_random_subtable_weighted_by_key = Table.pick_random_subtable_weighted_by_key
local plan_event_in = Scheduler.plan_event_in
local get_subtbl = Table.get_subtbl
local sum = Table.sum

---------------------------------------------------------------------------------------------------
-- << lua state lifecycle stuff >>

local function generate_speakers_list()
    allowed_speakers = {}
    banter_speakers = {}
    speakers = {}

    if storage.tiriscef then
        allowed_speakers[#allowed_speakers + 1] = "tiriscef."
        speakers["tiriscef."] = Speakers["tiriscef."]
        if storage.tiriscef_banter then
            banter_speakers["tiriscef."] = Speakers["tiriscef."]
        end
    end
end

local try_get = Register.try_get

local function set_locals()
    --logs = storage.logs
    reports = storage.reports
    current_reports = storage.current_reports
    report_ticks = storage.report_ticks
    reported_event_counts = storage.reported_event_counts

    information_ticks = storage.information_ticks
    information_params = storage.information_params
    warning_ticks = storage.warning_ticks
    warning_params = storage.warning_params
    alert_entries = storage.alert_entries

    notifications = storage.notifications
    temporary_texts = storage.temporary_texts

    generate_speakers_list()
end

function Communication.init()
    storage = _ENV.storage

    storage.reports = {
        ["immigration"] = {},
        ["loss"] = {},
        ["death"] = {},
        ["diseases"] = {},
        ["disease-cause"] = {},
        ["disease-recovery"] = {},
        ["disease-death"] = {}
    }
    storage.current_reports = {}
    storage.report_ticks = {
        census = game.tick,
        healthcare = game.tick
    }
    storage.reported_event_counts = {
        census = 0,
        healthcare = 0
    }

    storage.past_banter = {}
    storage.past_banter_index = 1

    storage.information_ticks = {}
    for _, information_type in pairs(InformationType) do
        storage.information_ticks[information_type] = -Time.nauvis_month
    end
    storage.information_params = {}

    storage.warning_ticks = {}
    for _, warning_type in pairs(WarningType) do
        storage.warning_ticks[warning_type] = -Time.nauvis_month
    end
    storage.warning_params = {}
    storage.alert_entries = {}

    storage.notifications = {}
    storage.temporary_texts = {}

    set_locals()
end

function Communication.load()
    storage = _ENV.storage
    set_locals()
end

--- Adds storage tables that older saves don't have yet.
function Communication.migrate()
    storage = _ENV.storage
    storage.alert_entries = storage.alert_entries or {}
    set_locals()
end

function Communication.settings_update()
    storage = _ENV.storage
    generate_speakers_list()
end

---------------------------------------------------------------------------------------------------
-- << flying texts >>

--- Creates a temporary static text at the entry's entity's position, replacing any existing one for that entry.
--- @param entry Entry
--- @param text locale
function Communication.create_temporary_text(entry, text)
    local unit_number = entry[EK.unit_number]
    local existing = temporary_texts[unit_number]
    if existing and existing.valid then
        existing.destroy()
    end

    local entity = entry[EK.entity]
    temporary_texts[unit_number] = rendering.draw_text {
        text = text,
        surface = entity.surface,
        target = {entity = entity, offset = {0, -1.5}},
        color = {1, 1, 1, 1},
        use_rich_text = true,
        time_to_live = 5 * Time.second,
        alignment = "center"
    }
end

local create_temporary_text = Communication.create_temporary_text

--- Creates an upward-flying text at the entry's entity's position, visible to all connected players.
--- @param entry Entry
--- @param text locale
function Communication.create_flying_text(entry, text)
    local entity = entry[EK.entity]
    local position = entity.position

    for _, player in pairs(game.connected_players) do
        player.create_local_flying_text {
            text = text,
            position = position,
            surface = entity.surface,
            time_to_live = 3 * Time.second
        }
    end
end

---------------------------------------------------------------------------------------------------
-- << speakers >>

local function pick_speaker(line)
    return pick_random_subtable_weighted_by_key(speakers, line)
end

--- Lets the given speaker say the given line. This means an output that mimics that of a speaking player will be produced to the chat.
--- @param speaker string Name of the speaker
--- @param line string Name of the line to say
local function say(speaker, line, ...)
    game.print {"", {speaker .. "prefix"}, {speaker .. line, ...}}

    local delay = Speakers[speaker].lines_with_followup[line]
    if delay then
        plan_event_in("say", delay, speaker, line .. "f")
    end
end
Scheduler.set_event("say", say)
Communication.say = say

--- Says a random variant of the given line by the given speaker. If no speaker is given, a random one will be picked.
--- @param line string Name of the line to say
--- @param speaker string|nil Name of the speaker
local function say_random_variant(line, speaker, ...)
    if not speaker then
        -- the line may have been planned before the narrator got disabled in the settings
        if #allowed_speakers == 0 then
            return
        end
        speaker = pick_speaker(line)
    end

    local variant = random(speakers[speaker][line])

    say(speaker, line .. variant, ...)
end
Scheduler.set_event("say_random_variant", say_random_variant)
Communication.say_random_variant = say_random_variant

--- Lets the given speaker say the given line, but only to the given player.
--- @param player LuaPlayer
--- @param speaker string
--- @param line string
local function tell(player, speaker, line, ...)
    player.print {"", {speaker .. "prefix"}, {speaker .. line, ...}}

    local delay = Speakers[speaker].lines_with_followup[line]
    if delay then
        plan_event_in("tell", delay, player, speaker, line .. "f")
    end
end
Scheduler.set_event("tell", tell)

function Communication.say_welcome(player)
    for _, speaker in pairs(allowed_speakers) do
        tell(player, speaker, "welcome")
    end
end

function Communication.useless_banter()
    if next(banter_speakers) == nil then
        return
    end

    -- pick a random speaker and line until we found a line that wasn't used recently
    local speaker_name, speaker, line, line_index
    repeat
        speaker_name, speaker = pick_random_subtable_weighted_by_key(banter_speakers, "b")
        line = random(speaker.b)
        line_index = line + speaker.index
    until not Table.contains(storage.past_banter, line_index)

    -- log the chosen banter
    local index = storage.past_banter_index
    storage.past_banter[index] = line_index
    storage.past_banter_index = (index < 8) and (index + 1) or 1

    say(speaker_name, "b" .. line)
end

local useless_banter = Communication.useless_banter

---------------------------------------------------------------------------------------------------
-- << events >>
-- interface functions to inform this class of things going on

function Communication.caste_allowed_in(entry, caste_id)
    local caste = castes[caste_id]

    create_temporary_text(
        entry,
        {
            "sosciencity.set-caste",
            "[img=technology/" .. caste.name .. "-caste]",
            caste.localised_name
        }
    )
end

function Communication.caste_not_allowed_in(entry, caste_id)
    local caste = castes[caste_id]

    create_temporary_text(
        entry,
        {
            "sosciencity.set-caste-denied",
            "[img=technology/" .. caste.name .. "-caste]",
            caste.localised_name
        }
    )
end

function Communication.player_got_run_over()
    if #allowed_speakers == 0 then
        return
    end

    plan_event_in("say_random_variant", Time.second, "roadkill")
end

--[[
    Reports:
        immigration <- census
            [cause]: count

        emigration <- census
            [cause]: count

        death <- census
            [cause]: count

        diseases <- healthcare
            [disease_id]: count

        disease-cause <- healthcare
            [cause]: count

        disease-recovery <- healthcare
            [true]: naturally recovered diseases
                [disease_id]: count
            [false]: treated diseases
                [disease_id]: count

        disease-death <- healthcare
            [disease_id]: count
]]
--[[
    XXX
    The following report interface functions feature rather ugly code dublications. But I don't have a good idea how to simplify this code at the moment.
]]
function Communication.report_loss(count, cause)
    local current_report = get_subtbl(reports, "loss")
    current_report[cause] = (current_report[cause] or 0) + count

    reported_event_counts.census = reported_event_counts.census + 1
end

function Communication.report_immigration(count, cause)
    local current_report = get_subtbl(reports, "immigration")
    current_report[cause] = (current_report[cause] or 0) + count

    reported_event_counts.census = reported_event_counts.census + 1
end

function Communication.report_death(count, cause)
    local current_report = get_subtbl(reports, "death")
    current_report[cause] = (current_report[cause] or 0) + count

    reported_event_counts.census = reported_event_counts.census + 1
end

--- Counts people that fell sick for the healthcare report. Listens to the `diseased` domain event.
local function report_diseased(disease_id, count, cause)
    if cause == DiseasedCause.debug then
        return
    end

    local current_disease_report = get_subtbl(reports, "diseases")
    current_disease_report[disease_id] = (current_disease_report[disease_id] or 0) + count

    local current_disease_cause_report = get_subtbl(reports, "disease-cause")
    current_disease_cause_report[cause] = (current_disease_cause_report[cause] or 0) + count

    reported_event_counts.healthcare = reported_event_counts.healthcare + 1
end

DomainEvents.subscribe(DomainEvent.diseased, report_diseased)

--- Counts recovered people for the healthcare report: natural recoveries under true, treatments under false.
--- Listens to the `recovered` domain event.
local function report_recovered(disease_id, count, cause)
    if cause == RecoveryCause.debug then
        return
    end

    local current_report = get_subtbl(reports, "disease-recovery")
    current_report = get_subtbl(current_report, cause == RecoveryCause.natural)

    current_report[disease_id] = (current_report[disease_id] or 0) + count

    reported_event_counts.healthcare = reported_event_counts.healthcare + 1
end

DomainEvents.subscribe(DomainEvent.recovered, report_recovered)

--- Counts dead inhabitants for the census report, and deaths from a disease for the healthcare report.
--- Listens to the `died` domain event.
local function report_died(count, cause, disease_id)
    Communication.report_death(count, cause)

    if disease_id then
        local current_report = get_subtbl(reports, "disease-death")
        current_report[disease_id] = (current_report[disease_id] or 0) + count

        reported_event_counts.healthcare = reported_event_counts.healthcare + 1
    end
end

DomainEvents.subscribe(DomainEvent.died, report_died)

local function publish_reports(...)
    for _, name in pairs {...} do
        current_reports[name] = reports[name]
        reports[name] = nil
    end
end

local function census_report()
    local speaker = pick_speaker("census-immigration")

    local loss = sum(get_subtbl(reports, "loss"))
    local death = sum(get_subtbl(reports, "death"))
    local pure_loss = loss - death

    say_random_variant("report-begin", speaker, {"report-name.census"})

    say_random_variant("census-immigration", speaker, sum(get_subtbl(reports, "immigration")))
    say_random_variant("census-loss", speaker, loss, death, pure_loss)

    say_random_variant("report-end", speaker)

    publish_reports("immigration", "loss", "death")
end

local function healthcare_report()
    local speaker = pick_speaker("healthcare")

    local diseases = sum(get_subtbl(reports, "diseases"))
    local recovery = get_subtbl(reports, "disease-recovery")
    local natural_recovered = sum(get_subtbl(recovery, true))
    local treated = sum(get_subtbl(recovery, false))
    local recoveries = natural_recovered + treated

    say_random_variant("report-begin", speaker, {"report-name.healthcare"})

    say_random_variant("healthcare", speaker, diseases, sum(get_subtbl(reports, "disease-death")))
    say_random_variant("healthcare-recovery", speaker, natural_recovered, treated, recoveries)

    local infections = get_subtbl(reports, "disease-cause")[DiseasedCause.infection] or 0
    if diseases > 10 and infections >= 0.5 * diseases then
        say_random_variant("healthcare-infection-warning", speaker)
    end

    say_random_variant("report-end", speaker)

    publish_reports("diseases", "disease-cause", "disease-recovery", "disease-death")
end

local report_lookup = {
    census = census_report,
    healthcare = healthcare_report
}

--- Looks for a type of report that makes sense to publish at the moment.
local function look_for_report(current_tick)
    for report_name, last_report_tick in pairs(report_ticks) do
        if current_tick - last_report_tick >= (30 * Time.minute) and reported_event_counts[report_name] > 50 then
            report_lookup[report_name]()
            report_ticks[report_name] = current_tick
            reported_event_counts[report_name] = 0
            return true
        end
    end

    return false
end

---------------------------------------------------------------------------------------------------
-- << warnings >>

local speaker_warnings = {
    [WarningType.insufficient_maintenance] = true,
    [WarningType.homelessness] = true,
    [WarningType.badly_insufficient_maintenance] = true,
    [WarningType.on_strike] = true
}

-- Custom alerts aren't grouped by the engine: every alert gets its own line in the alert tooltip.
-- So warnings only record the entry, and every alert_refresh_interval one alert per warning type
-- and surface is raised, with the number of affected entries in its message.

local alert_definitions = {
    [WarningType.no_food] = {signal = {type = "virtual", name = "alert-no-food"}, message = "alert.no-food"},
    [WarningType.no_water] = {signal = {type = "virtual", name = "alert-no-water"}, message = "alert.no-water"},
    [WarningType.garbage] = {signal = {type = "virtual", name = "alert-garbage"}, message = "alert.garbage"},
    [WarningType.food_distress] = {
        signal = {type = "virtual", name = "alert-food-distress"},
        message = "alert.food-distress"
    },
    [WarningType.insufficient_workers] = {
        signal = {type = "virtual", name = "alert-not-enough-workers"},
        message = "alert.not-enough-workers"
    }
}

local alert_refresh_interval = 2 * Time.second
--- The alert points to another of the affected entities after this time, so clicking it shows different ones.
local alert_rotation_interval = 10 * Time.second

--- Remembers that the entry has the problem behind the given alert.
local function record_alert(warning_type, entry)
    local entries = get_subtbl(alert_entries, warning_type)
    entries[entry[EK.unit_number]] = game.tick
end

--- Returns the entry if it still has the problem: it got the warning in its latest update.
--- Every warning with an alert is raised in each update while the problem lasts.
--- @return Entry?
local function get_entry_with_current_alert(unit_number, warning_tick)
    local entry = try_get(unit_number)
    if entry and entry[EK.last_update] <= warning_tick and entry[EK.entity].valid then
        return entry
    end
end

--- Groups the entries that still have the problem by surface and forgets the others.
--- @return table [surface_index]: array of entries
local function collect_current_alert_entries(entries)
    local by_surface = {}
    for unit_number, warning_tick in pairs(entries) do
        local entry = get_entry_with_current_alert(unit_number, warning_tick)
        if entry then
            local list = get_subtbl(by_surface, entry[EK.entity].surface.index)
            list[#list + 1] = entry
        else
            entries[unit_number] = nil
        end
    end
    return by_surface
end

--- Replaces the alerts of the last refresh with one alert per warning type and surface.
local function refresh_alerts(current_tick)
    local rotation = math.floor(current_tick / alert_rotation_interval)
    local players = game.connected_players

    for warning_type, definition in pairs(alert_definitions) do
        local signal = definition.signal
        for _, player in pairs(players) do
            player.remove_alert {type = defines.alert_type.custom, icon = signal}
        end

        local entries = alert_entries[warning_type]
        if entries then
            for _, list in pairs(collect_current_alert_entries(entries)) do
                local count = #list
                local target = list[rotation % count + 1][EK.entity]
                local message = {definition.message, count}
                for _, player in pairs(players) do
                    player.add_custom_alert(target, signal, message, true)
                end
            end
        end
    end
end

local warn_fns = {
    [WarningType.insufficient_maintenance] = function()
        say_random_variant("warning-insufficient-maintenance")
    end,
    [WarningType.homelessness] = function(caste_id)
        local caste = castes[caste_id]
        say_random_variant("warning-homelessness", nil, caste.localised_name_short, caste.localised_name)
    end,
    [WarningType.on_strike] = function(caste_id)
        local caste = castes[caste_id]
        say_random_variant("warning-on-strike", nil, caste.localised_name_short, caste.localised_name)
    end,
    [WarningType.badly_insufficient_maintenance] = function()
        say_random_variant("warning-badly-insufficient-maintenance")
    end
}

function Communication.warning(warning_type, ...)
    if speaker_warnings[warning_type] then
        if game.tick - warning_ticks[warning_type] >= 2 * Time.minute then
            warning_params[warning_type] = {...}
        end
    elseif alert_definitions[warning_type] then
        record_alert(warning_type, ...)
    else
        warn_fns[warning_type](...)
    end
end

local function send_speaker_warning(warning_type)
    warn_fns[warning_type](table.unpack(warning_params[warning_type]))

    warning_params[warning_type] = nil
    warning_ticks[warning_type] = game.tick
end

local function look_for_warning()
    for warning_type in pairs(warning_params) do
        send_speaker_warning(warning_type)
        return true
    end

    return false
end

---------------------------------------------------------------------------------------------------
-- << informations >>

local information_prepare_fns = {
    [InformationType.unlocked_gated_technology] = function(tech_name)
        local params = get_subtbl(information_params, InformationType.unlocked_gated_technology)
        params[#params + 1] = tech_name
    end
}

function Communication.inform(information_type, ...)
    information_prepare_fns[information_type](...)
end

local information_fns = {
    [InformationType.unlocked_gated_technology] = function(...)
        local enumeration = Tirislib.Locales.create_enumeration({...}, nil, {"sosciencity.and"})

        say_random_variant("unlocked-gated-technology", nil, enumeration)
    end
}

local function send_information(information_type)
    information_fns[information_type](table.unpack(information_params[information_type]))

    information_params[information_type] = nil
    information_ticks[information_type] = game.tick
end

local information_times = {
    [InformationType.unlocked_gated_technology] = 1 * Time.minute
}

local function look_for_information()
    for information_type in pairs(information_params) do
        if game.tick - information_ticks[information_type] >= information_times[information_type] then
            send_information(information_type)
            return true
        end
    end

    return false
end

---------------------------------------------------------------------------------------------------
-- << notifications >>

--- Removes all subscriptions to notifications about the given entry. Must be called if the entry gets removed.
--- @param entry Entry
function Communication.remove_notifications(entry)
    local unit_number = entry[EK.unit_number]
    notifications[unit_number] = nil
    temporary_texts[unit_number] = nil
end
Register.add_any_destruction_handler(Communication.remove_notifications)

--- Subscribes or unsubscribes the given player for notifications of the given entry.
--- @param entry Entry
--- @param player_id integer
--- @param enabled boolean
function Communication.set_subscription(entry, player_id, enabled)
    local unit_number = entry[EK.unit_number]
    local subscriptions = get_subtbl(notifications, unit_number)

    if enabled then
        subscriptions[player_id] = true
    else
        subscriptions[player_id] = nil
    end
end

--- Checks if the given player is subscribed to the given entry.
--- @param entry Entry
--- @param player_id integer
--- @return boolean
function Communication.check_subscription(entry, player_id)
    local unit_number = entry[EK.unit_number]
    local subscriptions = notifications[unit_number]

    if subscriptions then
        return subscriptions[player_id] ~= nil
    else
        return false
    end
end

--- Sends a notification about the given entry to all subscribed players.
--- @param entry Entry
--- @param message locale
function Communication.send_notification(entry, message)
    local subscriptions = notifications[entry[EK.unit_number]]

    if subscriptions then
        for player_id in pairs(subscriptions) do
            game.get_player(player_id).print(message)
        end
    end
end

---------------------------------------------------------------------------------------------------
-- << general >>

function Communication.update(current_tick)
    if current_tick % alert_refresh_interval == 0 then
        refresh_alerts(current_tick)
    end

    if current_tick % (20 * Time.minute) == (5 * Time.minute) then -- every 20 minutes, first time after 5 minutes
        useless_banter()
        return
    end

    if #allowed_speakers > 0 then
        local said_something = false

        if current_tick % Time.minute == (30 * Time.second) then
            said_something = look_for_report(current_tick)
        end

        -- a warning or information will be searched every 15 seconds if there was no report or random banter
        if not said_something and current_tick % (15 * Time.second) == 0 then
            said_something = look_for_warning()

            if not said_something then
                look_for_information()
            end
        end
    end
end

return Communication
