local DiseaseCategory = require("enums.disease-category")
local DiseasedCause = require("enums.diseased-cause")
local Type = require("enums.type")

local CompanionMods = require("constants.companion-mods")
local Time = require("constants.time")
local Types = require("constants.types")

--- A disease is a particular abnormal condition that negatively affects the structure or function of all or part of an organism
local Diseases = {}

--- the ID of a disease
--- @alias DiseaseID integer

--- Definition table for a disease
--- @class DiseaseDefinition
--- @field name string
--- @field localised_name locale
--- @field localised_description locale
--- @field cure_items table with (item name, count)-pairs
--- @field curing_workload number
--- @field is_treatable boolean false when no hospital can treat the disease (postprocessed to boolean; absent = true)
--- @field curing_facility Type
--- @field contagiousness number
--- @field lethality number
--- @field natural_recovery number
--- @field immunity_duration number
--- @field vaccine_immunity_duration number
--- @field immunity_waning_rate number
--- @field vaccine_immunity_waning_rate number
--- @field escalation DiseaseID
--- @field escalation_probability number
--- @field complication DiseaseID
--- @field complication_probability number
--- @field complication_lethality number
--- @field work_effectivity number
--- @field reports_per_treatment number
--- @field distributed_by_frailty boolean
--- @field staged_disease string
--- @field stage integer
--- @field treatment integer key in Diseases.treatments
--- @field is_test boolean

--- Disease definitions<br>
--- **name:** prototype name of the disease<br>
--- **localised_name:** localised name for this disease<br>
--- **localised_description:** localised description for this disease<br>
--- **cure_items:** items needed to cure the disease<br>
--- **curing_workload:** operations needed to cure the disease<br>
--- **curing_facility:** facility needed to cure the disease<br>
--- **contagiousness:** probability that the disease infects someone else during a social meeting<br>
--- **lethality:** probability that the person doesn't survive the disease<br>
--- **natural_recovery:** average time till recovery - will be translated to the probability per tick during runtime<br>
--- **immunity_duration:** average time a person stays immune after living through the disease; nil means no immunity,
--- math.huge lifelong immunity<br>
--- **vaccine_immunity_duration:** like immunity_duration, but for immunity from a vaccine<br>
--- **immunity_waning_rate:** probability per tick of losing the immunity from immunity_duration (0 for lifelong) - set during postprocessing<br>
--- **vaccine_immunity_waning_rate:** like immunity_waning_rate, for vaccine_immunity_duration - set during postprocessing<br>
--- **escalation:** the disease that this disease can escalate to when it doesn't get cured<br>
--- **escalation_probability:** the probability that the disease escalates<br>
--- **complication:** the disease that this disease can transform to, even if it gets cured<br>
--- **complication_probability:** the probability of a complication<br>
--- **complication_lethality:** the probability that the person doesn't survive the disease when it gets cured
--- (defaults to the lethality, capped at Diseases.default_complication_lethality - set during postprocessing)<br>
--- **work_effectivity:** The percentage of the normal points the inhabitants provide<br>
--- **is_treatable:** false when no hospital can treat the disease; absent means treatable<br>
--- **reports_per_treatment:** The count of medical reports that a treatment of this disease produces<br>
--- **distributed_by_frailty:** the cases hit the healthy inhabitants of a house with a chance in proportion to their
--- frailty, so mostly the old ones; nil means every healthy inhabitant has the same chance<br>
--- **is_test:** test disease of sosciencity-debug: plain-string name and no flavor text, so it needs no locale entries -
--- set for every disease of the test block<br>
--- **staged_disease:** the key in Diseases.stages when the disease is a stage of another one - set during postprocessing<br>
--- **stage:** the severity of the stage, from 1 for the mildest - set during postprocessing<br>
--- **treatment:** the key of the kind of treatment in Diseases.treatments - set during postprocessing<br>
Diseases.values = {
    -- 1+: primarily accidents
    [1] = {
        name = "limb-loss",
        cure_items = {
            ["artificial-limb"] = 1
        },
        curing_workload = 4,
        work_effectivity = 0.5,
        reports_per_treatment = 1
    },
    [2] = {
        name = "broken-bone",
        cure_items = {
            ["bandage"] = 1,
            ["analgesics"] = 1
        },
        curing_workload = 3,
        natural_recovery = 3 * Time.nauvis_week,
        work_effectivity = 0,
        reports_per_treatment = 1
    },
    [3] = {
        name = "burnt-skin",
        cure_items = {
            ["bandage"] = 2
        },
        curing_workload = 1,
        natural_recovery = 1 * Time.nauvis_week,
        escalation = "severe-burns",
        escalation_probability = 0.1,
        work_effectivity = 0,
        reports_per_treatment = 1
    },
    [4] = {
        name = "deep-cuts",
        cure_items = {
            ["bandage"] = 1
        },
        curing_workload = 1,
        lethality = 0.15,
        natural_recovery = 1 * Time.nauvis_week,
        escalation = "tetanus",
        escalation_probability = 0.1,
        work_effectivity = 0,
        reports_per_treatment = 1
    },
    [5] = {
        name = "biter-bite",
        cure_items = {
            ["bandage"] = 2,
            ["antimicrobials"] = 1,
            ["antitoxin"] = 1
        },
        curing_workload = 1,
        lethality = 0.1,
        natural_recovery = 1 * Time.nauvis_week,
        escalation = "necrosis",
        escalation_probability = 0.25,
        work_effectivity = 0,
        reports_per_treatment = 1
    },
    [6] = {
        name = "joint-dislocation",
        cure_items = {
            ["analgesics"] = 1
        },
        curing_workload = 2,
        natural_recovery = 1 * Time.nauvis_week,
        escalation = "limb-loss",
        escalation_probability = 0.2,
        work_effectivity = 0,
        reports_per_treatment = 0.5
    },
    [7] = {
        name = "hematoma",
        is_treatable = false,
        natural_recovery = 2 * Time.nauvis_day,
        work_effectivity = 0.5
    },
    [8] = {
        name = "head-trauma",
        cure_items = {
            ["medical-instruments"] = 1,
            ["anesthetics"] = 1,
            ["potent-analgesics"] = 1
        },
        curing_workload = 6,
        curing_facility = Type.intensive_care_unit,
        lethality = 0.3,
        natural_recovery = 3 * Time.nauvis_week,
        work_effectivity = 0.2,
        reports_per_treatment = 2
    },
    [9] = {
        name = "train-collision",
        cure_items = {
            ["medical-instruments"] = 1,
            ["anesthetics"] = 1,
            ["blood-bag"] = 2,
            ["bandage"] = 3
        },
        curing_workload = 8,
        curing_facility = Type.intensive_care_unit,
        lethality = 0.7,
        natural_recovery = 4 * Time.nauvis_week,
        complication = "limb-loss",
        complication_probability = 0.2,
        work_effectivity = 0,
        reports_per_treatment = 2
    },
    [10] = {
        name = "spitter-acid-burns",
        cure_items = {
            ["bandage"] = 2,
            ["antitoxin"] = 1,
            ["potent-analgesics"] = 1
        },
        curing_workload = 3,
        curing_facility = Type.intensive_care_unit,
        lethality = 0.3,
        natural_recovery = 2 * Time.nauvis_week,
        work_effectivity = 0,
        reports_per_treatment = 1
    },
    -- 1000+: primarily mental health related
    [1000] = {
        name = "depression",
        cure_items = {
            ["psychotropics"] = 4
        },
        curing_workload = 10,
        curing_facility = Type.psych_ward,
        lethality = 0.1,
        work_effectivity = 0.5,
        reports_per_treatment = 1
    },
    [1001] = {
        name = "schizophrenia",
        cure_items = {
            ["psychotropics"] = 10
        },
        curing_workload = 10,
        curing_facility = Type.psych_ward,
        lethality = 0.2,
        work_effectivity = 0.3,
        reports_per_treatment = 1
    },
    [1002] = {
        name = "reality-loss",
        cure_items = {
            ["psychotropics"] = 2
        },
        curing_workload = 10,
        curing_facility = Type.psych_ward,
        natural_recovery = 2 * Time.nauvis_week,
        work_effectivity = 0.3,
        reports_per_treatment = 1
    },
    [1003] = {
        name = "factorio-addiction",
        curing_workload = 5,
        curing_facility = Type.psych_ward,
        natural_recovery = 2 * Time.nauvis_week,
        work_effectivity = 0.5,
        reports_per_treatment = 1
    },
    [1004] = {
        name = "burnout",
        curing_workload = 5,
        curing_facility = Type.psych_ward,
        natural_recovery = 3 * Time.nauvis_week,
        work_effectivity = 0.25,
        reports_per_treatment = 1
    },
    -- 2000+: primarily health related
    [2000] = {
        name = "rare-cold",
        curing_workload = 1,
        contagiousness = 0.1,
        natural_recovery = 2 * Time.nauvis_day,
        immunity_duration = 30 * Time.nauvis_day,
        escalation = "lung-infection",
        escalation_probability = 0.1,
        work_effectivity = 0.25,
        reports_per_treatment = 0.5
    },
    [2001] = {
        name = "yeast-infection",
        cure_items = {
            ["antimicrobials"] = 2
        },
        curing_workload = 2,
        natural_recovery = 3 * Time.nauvis_day,
        escalation = "lung-infection",
        escalation_probability = 0.1,
        work_effectivity = 0.5,
        reports_per_treatment = 1
    },
    [2002] = {
        name = "riverhorse-like-flu",
        cure_items = {
            ["antimicrobials"] = 2
        },
        curing_workload = 1,
        lethality = 0.01,
        contagiousness = 0.04,
        natural_recovery = 3 * Time.nauvis_day,
        immunity_duration = 60 * Time.nauvis_day,
        vaccine_immunity_duration = 60 * Time.nauvis_day,
        escalation = "lung-infection",
        escalation_probability = 0.1,
        work_effectivity = 0.5,
        reports_per_treatment = 1
    },
    [2003] = {
        name = "headaches",
        cure_items = {
            ["analgesics"] = 1
        },
        curing_workload = 1,
        natural_recovery = 1 * Time.nauvis_day,
        work_effectivity = 0.5,
        reports_per_treatment = 0.25
    },
    [2004] = {
        name = "diarrhea",
        cure_items = {
            ["isotonic-saline-solution"] = 3,
            ["activated-carbon"] = 3
        },
        curing_workload = 1,
        natural_recovery = 2 * Time.nauvis_day,
        work_effectivity = 0,
        reports_per_treatment = 1
    },
    [2005] = {
        name = "exhaustion",
        is_treatable = false,
        natural_recovery = 2 * Time.nauvis_day,
        work_effectivity = 0,
        reports_per_treatment = 1
    },
    [2006] = {
        name = "kidney-stone",
        curing_workload = 3,
        natural_recovery = 1 * Time.nauvis_week,
        work_effectivity = 0.2,
        reports_per_treatment = 0.5
    },
    [2007] = {
        name = "food-allergy",
        cure_items = {
            ["antihistamines"] = 1,
            ["activated-carbon"] = 1
        },
        curing_workload = 2,
        lethality = 0.05,
        natural_recovery = 1 * Time.nauvis_week,
        escalation = "anaphylaxis",
        escalation_probability = 0.35,
        work_effectivity = 0.65,
        reports_per_treatment = 1
    },
    [2008] = {
        name = "purple-pox",
        cure_items = {
            ["antimicrobials"] = 1,
            ["analgesics"] = 1
        },
        curing_workload = 2,
        lethality = 0.02,
        contagiousness = 0.08,
        natural_recovery = 4 * Time.nauvis_day,
        immunity_duration = math.huge,
        vaccine_immunity_duration = math.huge,
        work_effectivity = 0.2,
        reports_per_treatment = 1
    },
    [2009] = {
        name = "whooping-cough",
        cure_items = {
            ["antimicrobials"] = 2
        },
        curing_workload = 2,
        lethality = 0.01,
        contagiousness = 0.025,
        natural_recovery = 10 * Time.nauvis_day,
        immunity_duration = 200 * Time.nauvis_day,
        vaccine_immunity_duration = 100 * Time.nauvis_day,
        escalation = "lung-infection",
        escalation_probability = 0.1,
        work_effectivity = 0.4,
        reports_per_treatment = 1
    },
    -- 3000+: primarily escalation diseases
    [3000] = {
        name = "lung-infection",
        cure_items = {
            ["antimicrobials"] = 1,
            ["analgesics"] = 1
        },
        curing_workload = 5,
        lethality = 0.05,
        natural_recovery = 2 * Time.nauvis_week,
        escalation = "sepsis",
        escalation_probability = 0.15,
        work_effectivity = 0,
        reports_per_treatment = 1
    },
    [3001] = {
        name = "necrosis",
        cure_items = {
            ["antimicrobials"] = 2,
            ["potent-analgesics"] = 1,
            ["bandage"] = 1
        },
        curing_workload = 10,
        lethality = 0.15,
        natural_recovery = 2 * Time.nauvis_week,
        escalation = "sepsis",
        escalation_probability = 0.3,
        work_effectivity = 0,
        reports_per_treatment = 2
    },
    [3002] = {
        name = "anaphylaxis",
        cure_items = {
            ["antihistamines"] = 2,
            ["antitoxin"] = 1
        },
        curing_workload = 3,
        curing_facility = Type.intensive_care_unit,
        lethality = 0.85,
        natural_recovery = 1 * Time.nauvis_day,
        work_effectivity = 0,
        reports_per_treatment = 2
    },
    [3003] = {
        name = "sepsis",
        cure_items = {
            ["antimicrobials"] = 2,
            ["isotonic-saline-solution"] = 2,
            ["blood-bag"] = 1
        },
        curing_workload = 4,
        curing_facility = Type.intensive_care_unit,
        lethality = 0.6,
        natural_recovery = 1 * Time.nauvis_week,
        work_effectivity = 0,
        reports_per_treatment = 2
    },
    [3004] = {
        name = "severe-burns",
        cure_items = {
            ["bandage"] = 4,
            ["potent-analgesics"] = 1,
            ["isotonic-saline-solution"] = 2
        },
        curing_workload = 5,
        curing_facility = Type.intensive_care_unit,
        lethality = 0.4,
        natural_recovery = 2 * Time.nauvis_week,
        work_effectivity = 0,
        reports_per_treatment = 2
    },
    [3005] = {
        name = "respiratory-failure",
        cure_items = {
            ["antitoxin"] = 1,
            ["anesthetics"] = 1
        },
        curing_workload = 4,
        curing_facility = Type.intensive_care_unit,
        lethality = 0.7,
        natural_recovery = 2 * Time.nauvis_day,
        work_effectivity = 0,
        reports_per_treatment = 2
    },
    [3006] = {
        name = "vector-rejection",
        cure_items = {
            ["antihistamines"] = 3,
            ["isotonic-saline-solution"] = 1
        },
        curing_workload = 3,
        curing_facility = Type.intensive_care_unit,
        lethality = 0.3,
        natural_recovery = 1 * Time.nauvis_week,
        work_effectivity = 0,
        reports_per_treatment = 1
    },
    [3007] = {
        name = "tetanus",
        cure_items = {
            ["antitoxin"] = 1,
            ["isotonic-saline-solution"] = 1
        },
        curing_workload = 4,
        curing_facility = Type.intensive_care_unit,
        lethality = 0.5,
        natural_recovery = 2 * Time.nauvis_week,
        vaccine_immunity_duration = 300 * Time.nauvis_day,
        work_effectivity = 0,
        reports_per_treatment = 2
    },
    -- 4000+: primarily birth defects
    [4000] = {
        name = "weak-heart",
        cure_items = {
            ["artificial-heart"] = 1,
            ["anesthetics"] = 1,
            ["potent-analgesics"] = 1,
            ["bandage"] = 2
        },
        curing_workload = 10,
        curing_facility = Type.intensive_care_unit,
        lethality = 0.7,
        complication = "lung-infection",
        complication_probability = 0.1,
        complication_lethality = 0.1,
        natural_recovery = 2 * Time.nauvis_month,
        work_effectivity = 0.4,
        reports_per_treatment = 2
    },
    [4001] = {
        name = "gender-dysphoria",
        cure_items = {
            ["huwan-hormones"] = 3
        },
        curing_workload = 10,
        work_effectivity = 0.7,
        reports_per_treatment = 2
    },
    [4002] = {
        name = "lack-of-purple-blood-cells",
        cure_items = {
            ["blood-bag"] = 1
        },
        curing_workload = 1,
        work_effectivity = 0.3,
        reports_per_treatment = 1
    },
    [4003] = {
        name = "huntingtons",
        cure_items = {
            ["edited-huwan-genome"] = 1,
            ["blank-dna-virus"] = 1,
            ["nucleobases"] = 1,
            ["thermostable-dna-polymerase"] = 1
        },
        curing_workload = 4,
        curing_facility = Type.gene_clinic,
        natural_recovery = 3 * Time.nauvis_month,
        lethality = 1,
        complication = "vector-rejection",
        complication_probability = 0.1,
        work_effectivity = 0.6,
        reports_per_treatment = 2
    },
    [4004] = {
        name = "premature-hatch-syndrome",
        cure_items = {
            ["nutritional-supplements"] = 1,
            ["huwan-hormones"] = 1
        },
        curing_workload = 1,
        natural_recovery = 1 * Time.nauvis_week,
        lethality = 0.1,
        work_effectivity = 0.3,
        reports_per_treatment = 1
    },
    [4005] = {
        name = "environmental-allergy",
        cure_items = {
            ["antihistamines"] = 3
        },
        curing_workload = 2,
        work_effectivity = 0.8,
        reports_per_treatment = 1
    },
    [4006] = {
        name = "autoimmune-joint-disease",
        cure_items = {
            ["antihistamines"] = 2,
            ["analgesics"] = 2
        },
        curing_workload = 5,
        lethality = 0.6,
        natural_recovery = 3 * Time.nauvis_month,
        work_effectivity = 0.45,
        reports_per_treatment = 2
    },
    [4007] = {
        name = "engineer-syndrome",
        cure_items = {
            ["edited-huwan-genome"] = 1,
            ["blank-dna-virus"] = 1,
            ["psychotropics"] = 2
        },
        curing_workload = 4,
        curing_facility = Type.gene_clinic,
        lethality = 0.8,
        natural_recovery = 1 * Time.nauvis_month,
        complication = "vector-rejection",
        complication_probability = 0.1,
        work_effectivity = 1.5,
        reports_per_treatment = 2
    },
    [4008] = {
        name = "purple-surplus",
        cure_items = {
            ["edited-huwan-genome"] = 1,
            ["blank-dna-virus"] = 1,
            ["nucleobases"] = 1
        },
        curing_workload = 4,
        curing_facility = Type.gene_clinic,
        lethality = 0.6,
        natural_recovery = 1 * Time.nauvis_month,
        complication = "vector-rejection",
        complication_probability = 0.1,
        work_effectivity = 1.3,
        reports_per_treatment = 2
    },
    [4009] = {
        name = "hemophilia",
        cure_items = {
            ["edited-huwan-genome"] = 1,
            ["blank-dna-virus"] = 1,
            ["nucleobases"] = 1,
            ["thermostable-dna-polymerase"] = 1,
            ["blood-bag"] = 1
        },
        curing_workload = 4,
        curing_facility = Type.gene_clinic,
        complication = "vector-rejection",
        complication_probability = 0.1,
        work_effectivity = 0.5,
        reports_per_treatment = 2
    },
    [4010] = {
        name = "sickle-cell-disease",
        cure_items = {
            ["edited-huwan-genome"] = 1,
            ["blank-dna-virus"] = 1,
            ["nucleobases"] = 1,
            ["thermostable-dna-polymerase"] = 1
        },
        curing_workload = 4,
        curing_facility = Type.gene_clinic,
        lethality = 0.5,
        natural_recovery = 2 * Time.nauvis_month,
        complication = "vector-rejection",
        complication_probability = 0.1,
        work_effectivity = 0.4,
        reports_per_treatment = 2
    },
    [4011] = {
        name = "mirror-metabolism",
        cure_items = {
            ["edited-huwan-genome"] = 1,
            ["blank-dna-virus"] = 1,
            ["nutritional-supplements"] = 2
        },
        curing_workload = 4,
        curing_facility = Type.gene_clinic,
        complication = "vector-rejection",
        complication_probability = 0.1,
        work_effectivity = 0.5,
        reports_per_treatment = 2
    },
    -- 5000+: primarily zoonoses
    [5001] = {
        name = "real-riverhorse-flu",
        --cure_items = {
        --["antimicrobials"] = 1
        --},
        curing_workload = 2,
        lethality = 0.03,
        contagiousness = 0.055,
        natural_recovery = 6 * Time.nauvis_day,
        immunity_duration = 100 * Time.nauvis_day,
        vaccine_immunity_duration = 100 * Time.nauvis_day,
        escalation = "lung-infection",
        escalation_probability = 0.2,
        work_effectivity = 0,
        reports_per_treatment = 0.5
    },
    -- 6000+: old age
    [6000] = {
        name = "eggshell-bones",
        cure_items = {
            ["bandage"] = 2,
            ["analgesics"] = 1
        },
        curing_workload = 3,
        lethality = 0.5,
        complication_lethality = 0.05,
        natural_recovery = 3 * Time.nauvis_week,
        work_effectivity = 0,
        reports_per_treatment = 1,
        distributed_by_frailty = true
    },
    [6001] = {
        name = "elderly-pneumonia",
        cure_items = {
            ["antimicrobials"] = 1,
            ["isotonic-saline-solution"] = 1
        },
        curing_workload = 2,
        lethality = 0.5,
        complication_lethality = 0.05,
        natural_recovery = 1 * Time.nauvis_week,
        escalation = "respiratory-failure",
        escalation_probability = 0.3,
        work_effectivity = 0.2,
        reports_per_treatment = 1,
        distributed_by_frailty = true
    },
    [6002] = {
        name = "tired-heart",
        cure_items = {
            ["artificial-heart"] = 1,
            ["anesthetics"] = 1
        },
        curing_workload = 6,
        curing_facility = Type.intensive_care_unit,
        lethality = 0.9,
        complication_lethality = 0.12,
        natural_recovery = 2 * Time.nauvis_day,
        work_effectivity = 0,
        reports_per_treatment = 2,
        distributed_by_frailty = true
    },
    [6003] = {
        name = "stroke",
        cure_items = {
            ["anesthetics"] = 1,
            ["blood-bag"] = 1
        },
        curing_workload = 4,
        curing_facility = Type.intensive_care_unit,
        lethality = 0.8,
        complication = "hatching-nostalgia",
        complication_probability = 0.3,
        complication_lethality = 0.12,
        natural_recovery = 2 * Time.nauvis_day,
        work_effectivity = 0,
        reports_per_treatment = 2,
        distributed_by_frailty = true
    },
    [6004] = {
        name = "hatching-nostalgia",
        cure_items = {
            ["psychotropics"] = 3
        },
        curing_workload = 8,
        curing_facility = Type.psych_ward,
        lethality = 0.05,
        natural_recovery = 1 * Time.nauvis_month,
        work_effectivity = 0,
        reports_per_treatment = 1,
        distributed_by_frailty = true
    },
    [6005] = {
        name = "purple-fade",
        cure_items = {
            ["edited-huwan-genome"] = 1,
            ["blank-dna-virus"] = 1,
            ["nucleobases"] = 1,
            ["thermostable-dna-polymerase"] = 1
        },
        curing_workload = 4,
        curing_facility = Type.gene_clinic,
        lethality = 0.7,
        complication_lethality = 0.1,
        natural_recovery = 1 * Time.nauvis_month,
        complication = "vector-rejection",
        complication_probability = 0.1,
        work_effectivity = 0.3,
        reports_per_treatment = 2,
        distributed_by_frailty = true
    },
    -- 9000+: primarily malnutrition
    [9000] = {
        name = "malnutrition",
        cure_items = {
            ["nutritional-supplements"] = 1
        },
        curing_workload = 1,
        lethality = 0.1,
        natural_recovery = 5 * Time.nauvis_day,
        escalation = "severe-malnutrition",
        escalation_probability = 0.7,
        work_effectivity = 0.5,
        reports_per_treatment = 1
    },
    [9001] = {
        name = "severe-malnutrition",
        cure_items = {
            ["nutritional-supplements"] = 1,
            ["vitamine-supplements"] = 1
        },
        curing_workload = 3,
        lethality = 0.5,
        natural_recovery = 5 * Time.nauvis_day,
        escalation = "extreme-malnutrition",
        escalation_probability = 1,
        work_effectivity = 0,
        reports_per_treatment = 1
    },
    [9002] = {
        name = "extreme-malnutrition",
        cure_items = {
            ["nutritional-supplements"] = 2,
            ["vitamine-supplements"] = 1,
            ["blood-bag"] = 1
        },
        curing_workload = 5,
        curing_facility = Type.intensive_care_unit,
        lethality = 1,
        natural_recovery = 5 * Time.nauvis_day,
        work_effectivity = 0,
        reports_per_treatment = 1
    },
    -- 10000+: primarily dehydration
    [10000] = {
        name = "dehydration",
        cure_items = {
            ["isotonic-saline-solution"] = 1
        },
        curing_workload = 1,
        lethality = 0.1,
        natural_recovery = 2 * Time.nauvis_day,
        escalation = "severe-dehydration",
        escalation_probability = 0.7,
        work_effectivity = 0.5,
        reports_per_treatment = 1
    },
    [10001] = {
        name = "severe-dehydration",
        cure_items = {
            ["isotonic-saline-solution"] = 3,
            ["vitamine-supplements"] = 1
        },
        curing_workload = 3,
        lethality = 0.5,
        natural_recovery = 2 * Time.nauvis_day,
        escalation = "extreme-dehydration",
        escalation_probability = 1,
        work_effectivity = 0,
        reports_per_treatment = 1
    },
    [10002] = {
        name = "extreme-dehydration",
        cure_items = {
            ["isotonic-saline-solution"] = 3,
            ["vitamine-supplements"] = 1,
            ["nutritional-supplements"] = 1,
            ["blood-bag"] = 1
        },
        curing_workload = 5,
        curing_facility = Type.intensive_care_unit,
        lethality = 1,
        natural_recovery = 2 * Time.nauvis_day,
        work_effectivity = 0,
        reports_per_treatment = 1
    },
    -- 11000+: primarily food poisoning
    [11000] = {
        name = "food-poisoning",
        cure_items = {
            ["activated-carbon"] = 1,
            ["isotonic-saline-solution"] = 1
        },
        curing_workload = 2,
        lethality = 0.05,
        natural_recovery = 2 * Time.nauvis_day,
        escalation = "diarrhea",
        escalation_probability = 0.5,
        work_effectivity = 0.4,
        reports_per_treatment = 1
    },
    [11001] = {
        name = "salmonella",
        cure_items = {
            ["antimicrobials"] = 1
        },
        curing_workload = 2,
        lethality = 0.15,
        natural_recovery = 2 * Time.nauvis_day,
        work_effectivity = 0,
        reports_per_treatment = 1
    },
    [11002] = {
        name = "botulism",
        cure_items = {
            ["antitoxin"] = 1,
            ["antimicrobials"] = 1
        },
        curing_workload = 3,
        lethality = 0.2,
        natural_recovery = 5 * Time.nauvis_day,
        escalation = "respiratory-failure",
        escalation_probability = 0.3,
        work_effectivity = 0,
        reports_per_treatment = 1
    },
    [11003] = {
        name = "listeriosis",
        cure_items = {
            ["antimicrobials"] = 2
        },
        curing_workload = 3,
        lethality = 0.25,
        natural_recovery = 5 * Time.nauvis_day,
        work_effectivity = 0,
        reports_per_treatment = 1
    },
    [11004] = {
        name = "hepatitis-a",
        cure_items = {
            ["antimicrobials"] = 2
        },
        curing_workload = 5,
        lethality = 0.1,
        natural_recovery = 5 * Time.nauvis_day,
        work_effectivity = 0.2,
        reports_per_treatment = 1
    },
    [11005] = {
        name = "ergotism",
        cure_items = {
            ["activated-carbon"] = 1,
            ["psychotropics"] = 1
        },
        curing_workload = 2,
        natural_recovery = 3 * Time.nauvis_day,
        escalation = "reality-loss",
        escalation_probability = 0.3,
        work_effectivity = 0.3,
        reports_per_treatment = 1
    },
    -- 12000+: primarily waterborne diseases
    [12000] = {
        name = "gastroenteritis",
        cure_items = {
            ["activated-carbon"] = 1,
            ["isotonic-saline-solution"] = 1
        },
        curing_workload = 2,
        lethality = 0.05,
        contagiousness = 0.06,
        natural_recovery = 2 * Time.nauvis_day,
        immunity_duration = 25 * Time.nauvis_day,
        escalation = "diarrhea",
        escalation_probability = 0.5,
        work_effectivity = 0.4,
        reports_per_treatment = 1
    },
    [12001] = {
        name = "cholera",
        cure_items = {
            ["isotonic-saline-solution"] = 3,
            ["antimicrobials"] = 1
        },
        curing_workload = 2,
        lethality = 0.2,
        natural_recovery = 2 * Time.nauvis_day,
        escalation = "severe-dehydration",
        escalation_probability = 0.4,
        work_effectivity = 0,
        reports_per_treatment = 1
    },
    [12002] = {
        name = "giardiasis",
        cure_items = {
            ["antimicrobials"] = 1
        },
        curing_workload = 1,
        natural_recovery = 2 * Time.nauvis_week,
        work_effectivity = 0.6,
        reports_per_treatment = 0.5
    },
    [12003] = {
        name = "heavy-metal-poisoning",
        cure_items = {
            ["activated-carbon"] = 3,
            ["isotonic-saline-solution"] = 1
        },
        curing_workload = 3,
        lethality = 0.2,
        natural_recovery = 3 * Time.nauvis_week,
        work_effectivity = 0.5,
        reports_per_treatment = 1
    },
    -- 20000+: primarily hard work accident group

    -- 21000+: primarily office work accident group
    [21000] = {
        name = "caffeine-overload",
        cure_items = {
            ["activated-carbon"] = 1,
            ["isotonic-saline-solution"] = 1
        },
        curing_workload = 1,
        lethality = 0.05,
        natural_recovery = 2 * Time.nauvis_day,
        work_effectivity = 1.25,
        reports_per_treatment = 0.5
    },

    -- 22000+: primarily moderate work accident group
    [22000] = {
        name = "allergic-reaction",
        cure_items = {
            ["antihistamines"] = 1
        },
        curing_workload = 1,
        lethality = 0.05,
        natural_recovery = 2 * Time.nauvis_day,
        work_effectivity = 0.5,
        reports_per_treatment = 0.5
    },
    [22001] = {
        name = "repetitive-strain-injury",
        cure_items = {
            ["analgesics"] = 1
        },
        curing_workload = 2,
        natural_recovery = 2 * Time.nauvis_week,
        escalation = "joint-dislocation",
        escalation_probability = 0.2,
        work_effectivity = 0.6,
        reports_per_treatment = 1
    },
    [22002] = {
        name = "chemical-sensitivity",
        cure_items = {
            ["antihistamines"] = 1
        },
        curing_workload = 2,
        natural_recovery = 1 * Time.nauvis_week,
        escalation = "environmental-allergy",
        escalation_probability = 0.25,
        work_effectivity = 0.7,
        reports_per_treatment = 0.5
    },

    -- 30000+: fishing hut accident group
    [30000] = {
        name = "nausea",
        cure_items = {
            ["antiemetics"] = 1
        },
        curing_workload = 1,
        natural_recovery = 1 * Time.nauvis_day,
        work_effectivity = 0.25,
        reports_per_treatment = 0.25
    },
    [30001] = {
        name = "swimmers-itch",
        cure_items = {
            ["antihistamines"] = 1
        },
        curing_workload = 1,
        natural_recovery = 4 * Time.nauvis_day,
        work_effectivity = 0.5,
        reports_per_treatment = 0.25
    },
    -- 31000+: hunting hut accident group
    [31000] = {
        name = "animal-scratch",
        cure_items = {
            ["bandage"] = 1,
            ["antimicrobials"] = 1
        },
        curing_workload = 1,
        natural_recovery = 3 * Time.nauvis_day,
        escalation = "tetanus",
        escalation_probability = 0.05,
        work_effectivity = 0.5,
        reports_per_treatment = 0.5
    },
    [31001] = {
        name = "sunburn",
        cure_items = {
            ["bandage"] = 1,
            ["analgesics"] = 1
        },
        curing_workload = 1,
        natural_recovery = 2 * Time.nauvis_day,
        escalation = "skin-cancer",
        escalation_probability = 0.05,
        work_effectivity = 0.75,
        reports_per_treatment = 0.5
    },
    -- 40000+: cancers
    [40000] = {
        name = "skin-cancer",
        cure_items = {
            -- the idea is: it's a local surgery, so no chemo
            ["medical-instruments"] = 1,
            ["potent-analgesics"] = 1,
            ["bandage"] = 1
        },
        curing_workload = 2,
        lethality = 0.8,
        natural_recovery = 10 * Time.nauvis_day,
        work_effectivity = 0,
        reports_per_treatment = 1
    },
    [40001] = {
        name = "colon-cancer",
        cure_items = {
            ["medical-instruments"] = 1,
            ["anesthetics"] = 1,
            ["potent-analgesics"] = 1,
            ["bandage"] = 2
        },
        curing_workload = 6,
        lethality = 0.9,
        complication_lethality = 0.12,
        natural_recovery = 1 * Time.nauvis_month,
        work_effectivity = 0.2,
        reports_per_treatment = 2,
        distributed_by_frailty = true
    },
    [40002] = {
        name = "shell-gland-carcinoma",
        cure_items = {
            ["medical-instruments"] = 1,
            ["anesthetics"] = 1,
            ["potent-analgesics"] = 1,
            ["bandage"] = 2
        },
        curing_workload = 6,
        lethality = 0.85,
        complication_lethality = 0.12,
        natural_recovery = 1 * Time.nauvis_month,
        work_effectivity = 0.2,
        reports_per_treatment = 2,
        distributed_by_frailty = true
    },
    [40003] = {
        name = "purple-leukemia",
        cure_items = {
            ["edited-huwan-genome"] = 1,
            ["blank-dna-virus"] = 1,
            ["nucleobases"] = 1,
            ["thermostable-dna-polymerase"] = 1,
            ["blood-bag"] = 1
        },
        curing_workload = 6,
        curing_facility = Type.gene_clinic,
        lethality = 0.85,
        complication = "vector-rejection",
        complication_probability = 0.1,
        complication_lethality = 0.12,
        natural_recovery = 1 * Time.nauvis_month,
        work_effectivity = 0.2,
        reports_per_treatment = 2,
        distributed_by_frailty = true
    }
}

local function get_disease_id(disease_name)
    for id, disease in pairs(Diseases.values) do
        if disease_name == disease.name then
            return id
        end
    end
    error("Diseases looked for the ID of a nonexistant disease: " .. disease_name)
end

--- Returns the DiseaseID of the disease with the given name. Errors if there is none.
--- @param disease_name string
--- @return DiseaseID
Diseases.get_id = get_disease_id

--- Defines which diseases belong to the categories and with which frequency. Contains the DiseaseID as keys and a frequency as value.
Diseases.categories = {
    [DiseaseCategory.health] = {
        ["rare-cold"] = 100,
        ["yeast-infection"] = 100,
        ["riverhorse-like-flu"] = 100,
        ["purple-pox"] = 30,
        ["whooping-cough"] = 30,
        ["headaches"] = 100,
        ["diarrhea"] = 100,
        ["exhaustion"] = 500,
        ["kidney-stone"] = 300,
        ["food-allergy"] = 100,
        ["lung-infection"] = 10,
        ["necrosis"] = 10,
        ["weak-heart"] = 5
    },
    [DiseaseCategory.sanity] = {
        ["depression"] = 50,
        ["schizophrenia"] = 50,
        ["reality-loss"] = 100,
        ["factorio-addiction"] = 100,
        ["burnout"] = 100
    },
    [DiseaseCategory.accident] = {
        ["limb-loss"] = 100,
        ["broken-bone"] = 150,
        ["burnt-skin"] = 300,
        ["deep-cuts"] = 300,
        ["biter-bite"] = 50,
        ["joint-dislocation"] = 400,
        ["hematoma"] = 400,
        ["head-trauma"] = 30,
        ["train-collision"] = 5
    },
    [DiseaseCategory.birth_defect] = {
        ["lack-of-purple-blood-cells"] = 600,
        ["premature-hatch-syndrome"] = 600,
        ["limb-loss"] = 100,
        ["weak-heart"] = 100,
        ["gender-dysphoria"] = 50,
        ["huntingtons"] = 100,
        ["environmental-allergy"] = 300,
        ["autoimmune-joint-disease"] = 50,
        ["engineer-syndrome"] = 50,
        ["purple-surplus"] = 100,
        ["hemophilia"] = 100,
        ["sickle-cell-disease"] = 100,
        ["mirror-metabolism"] = 50
    },
    [DiseaseCategory.zoonosis] = {
        ["real-riverhorse-flu"] = 100
    },
    [DiseaseCategory.infection] = {},    -- filled automatically
    [DiseaseCategory.escalation] = {},   -- filled automatically
    [DiseaseCategory.complication] = {}, -- filled automatically
    [DiseaseCategory.malnutrition] = {
        ["malnutrition"] = 300,
        ["severe-malnutrition"] = 100,
        ["extreme-malnutrition"] = 10
    },
    [DiseaseCategory.dehydration] = {
        ["dehydration"] = 300,
        ["severe-dehydration"] = 100,
        ["extreme-dehydration"] = 10
    },
    [DiseaseCategory.food_poisoning] = {
        ["food-poisoning"] = 300,
        ["diarrhea"] = 200,
        ["salmonella"] = 100,
        ["listeriosis"] = 50,
        ["hepatitis-a"] = 50,
        ["botulism"] = 20,
        ["ergotism"] = 30
    },
    [DiseaseCategory.waterborne] = {
        ["gastroenteritis"] = 300,
        ["diarrhea"] = 200,
        ["hepatitis-a"] = 50,
        ["cholera"] = 50,
        ["giardiasis"] = 150,
        ["heavy-metal-poisoning"] = 50
    },
    [DiseaseCategory.hard_work] = {
        ["limb-loss"] = 100,
        ["broken-bone"] = 150,
        ["burnt-skin"] = 300,
        ["deep-cuts"] = 300,
        ["biter-bite"] = 50,
        ["joint-dislocation"] = 400,
        ["hematoma"] = 400,
        ["exhaustion"] = 400,
        ["head-trauma"] = 50,
        ["train-collision"] = 20
    },
    [DiseaseCategory.office_work] = {
        ["rare-cold"] = 100,
        ["burnt-skin"] = 200,
        ["hematoma"] = 200,
        ["exhaustion"] = 400,
        ["depression"] = 50,
        ["burnout"] = 50,
        ["allergic-reaction"] = 200,
        ["caffeine-overload"] = 150
    },
    [DiseaseCategory.moderate_work] = {
        ["allergic-reaction"] = 200,
        ["repetitive-strain-injury"] = 200,
        ["chemical-sensitivity"] = 100,
        ["exhaustion"] = 300,
        ["headaches"] = 200,
        ["hematoma"] = 200
    },
    [DiseaseCategory.fishing_hut] = {
        ["nausea"] = 200,
        ["sunburn"] = 200,
        ["deep-cuts"] = 150,
        ["animal-scratch"] = 300,
        ["gastroenteritis"] = 100,
        ["joint-dislocation"] = 100,
        ["swimmers-itch"] = 150
    },
    [DiseaseCategory.old_age] = {
        ["eggshell-bones"] = 25,
        ["elderly-pneumonia"] = 20,
        ["tired-heart"] = 13,
        ["stroke"] = 12,
        ["purple-fade"] = 8,
        ["shell-gland-carcinoma"] = 7,
        ["colon-cancer"] = 6,
        ["hatching-nostalgia"] = 5,
        ["purple-leukemia"] = 4
    },
    [DiseaseCategory.hunting_hut] = {
        ["biter-bite"] = 50,
        ["broken-bone"] = 200,
        ["joint-dislocation"] = 400,
        ["limb-loss"] = 50,
        ["spitter-acid-burns"] = 30
    }
}

-- automatically fill the complication category
Diseases.categories[DiseaseCategory.complication] = Tirislib.LazyLuaq.from(Diseases.values)
    :choose(
        function(disease)
            return disease.complication ~= nil, disease.complication
        end
    )
    :to_lookup(1)

-- automatically fill the escalation category
Diseases.categories[DiseaseCategory.escalation] = Tirislib.LazyLuaq.from(Diseases.values)
    :choose(
        function(disease)
            return disease.escalation ~= nil, disease.escalation
        end
    )
    :to_lookup(1)

-- automatically fill the infection category
Diseases.categories[DiseaseCategory.infection] = Tirislib.LazyLuaq.from(Diseases.values)
    :choose(
        function(disease)
            return disease.contagiousness ~= nil, disease.name
        end
    )
    :to_lookup(1)

-- exchange the disease-name-keys with their corresponding DiseaseIDs
Diseases.categories = Tirislib.LazyLuaq.from(Diseases.categories)
    :select(
        function(category)
            return Tirislib.LazyLuaq.from(category)
                :to_dictionary(
                    Tirislib.Utils.identity,
                    function(_, key)
                        return get_disease_id(key)
                    end
                )
        end
    )
    :to_table()

--- table with (disease category, diseased cause)-pairs
Diseases.disease_causes = {
    [DiseaseCategory.health] = DiseasedCause.health,
    [DiseaseCategory.sanity] = DiseasedCause.sanity,
    [DiseaseCategory.accident] = DiseasedCause.accident,
    [DiseaseCategory.birth_defect] = DiseasedCause.birth,
    [DiseaseCategory.zoonosis] = DiseasedCause.zoonosis,
    [DiseaseCategory.malnutrition] = DiseasedCause.malnutrition,
    [DiseaseCategory.dehydration] = DiseasedCause.dehydration,
    [DiseaseCategory.food_poisoning] = DiseasedCause.food_poisoning,
    [DiseaseCategory.waterborne] = DiseasedCause.waterborne,
    [DiseaseCategory.old_age] = DiseasedCause.old_age,
    [DiseaseCategory.hard_work] = DiseasedCause.workplace_accident,
    [DiseaseCategory.office_work] = DiseasedCause.workplace_accident,
    [DiseaseCategory.moderate_work] = DiseasedCause.workplace_accident,
    [DiseaseCategory.fishing_hut] = DiseasedCause.workplace_accident,
    [DiseaseCategory.hunting_hut] = DiseasedCause.workplace_accident
}

-- test diseases: only present when sosciencity-debug is active
if CompanionMods.debug then
    local test_diseases = {}

    test_diseases[99001] = {
        name = "test-disease-simple",
        curing_workload = 1,
        work_effectivity = 0,
        reports_per_treatment = 0
    }
    test_diseases[99002] = {
        name = "test-disease-with-items",
        cure_items = {["bandage"] = 1},
        curing_workload = 1,
        work_effectivity = 0,
        reports_per_treatment = 0
    }
    test_diseases[99003] = {
        name = "test-disease-untreatable",
        is_treatable = false,
        work_effectivity = 0
    }
    test_diseases[99004] = {
        name = "test-disease-psych-ward",
        curing_workload = 1,
        curing_facility = Type.psych_ward,
        work_effectivity = 0,
        reports_per_treatment = 1
    }
    test_diseases[99005] = {
        name = "test-disease-immunity",
        curing_workload = 1,
        natural_recovery = 60,
        immunity_duration = 600,
        vaccine_immunity_duration = math.huge,
        work_effectivity = 0,
        reports_per_treatment = 0
    }
    test_diseases[99006] = {
        name = "test-disease-immunity-2",
        curing_workload = 1,
        natural_recovery = 60,
        immunity_duration = 600,
        vaccine_immunity_duration = math.huge,
        work_effectivity = 0,
        reports_per_treatment = 0
    }
    test_diseases[99007] = {
        name = "test-disease-frail",
        curing_workload = 1,
        lethality = 1,
        work_effectivity = 0,
        reports_per_treatment = 0,
        distributed_by_frailty = true
    }

    for id, disease in pairs(test_diseases) do
        disease.is_test = true
        Diseases.values[id] = disease
    end
end

--- Diseases that are severity stages of one disease, from the mildest to the worst. A huwan has at most one stage
--- of each: catching a worse stage replaces the milder one, a milder or the same stage doesn't take hold.
Diseases.stages = {
    malnutrition = {"malnutrition", "severe-malnutrition", "extreme-malnutrition"},
    dehydration = {"dehydration", "severe-dehydration", "extreme-dehydration"},
    burns = {"burnt-skin", "severe-burns"}
}

--- The kinds of treatment a disease can need, in the order the disease catalogue shows them.<br>
--- **name:** names the sprite `sosciencity-treatment-<name>`<br>
--- **facility:** the curing_facility of its diseases; nil for general medicine and the untreatable ones<br>
--- **localised_name:** set during postprocessing for the facilities<br>
--- **sprite:** sprite name - set during postprocessing<br>
--- **icon:** rich text of the sprite - set during postprocessing
Diseases.treatments = {
    [1] = {name = "general-medicine", localised_name = {"sosciencity.general-medicine"}},
    [2] = {name = "psych-ward", facility = Type.psych_ward},
    [3] = {name = "intensive-care-unit", facility = Type.intensive_care_unit},
    [4] = {name = "gene-clinic", facility = Type.gene_clinic},
    [5] = {name = "not-treatable", localised_name = {"sosciencity.not-treatable"}}
}

local TREATMENT_GENERAL_MEDICINE = 1
local TREATMENT_NOT_TREATABLE = 5

--- The disease categories grouped by kind of cause, in the order the disease catalogue shows them.
Diseases.category_groups = {
    {
        name = "daily-life",
        categories = {
            DiseaseCategory.health,
            DiseaseCategory.sanity,
            DiseaseCategory.accident,
            DiseaseCategory.old_age,
            DiseaseCategory.zoonosis
        }
    },
    {
        name = "supply",
        categories = {
            DiseaseCategory.malnutrition,
            DiseaseCategory.dehydration,
            DiseaseCategory.food_poisoning,
            DiseaseCategory.waterborne
        }
    },
    {
        name = "work",
        categories = {
            DiseaseCategory.hard_work,
            DiseaseCategory.moderate_work,
            DiseaseCategory.office_work,
            DiseaseCategory.fishing_hut,
            DiseaseCategory.hunting_hut
        }
    },
    {
        name = "other-diseases",
        categories = {
            DiseaseCategory.escalation,
            DiseaseCategory.complication,
            DiseaseCategory.infection
        }
    },
    {
        name = "birth",
        categories = {
            DiseaseCategory.birth_defect
        }
    }
}

--- Death chance of treated cases for diseases that don't define a complication_lethality. Capped by the lethality,
--- so diseases that can't kill untreated stay harmless when treated.
Diseases.default_complication_lethality = 0.01

-- postprocessing
do
    local function get_percentage(n)
        return math.ceil(n * 100)
    end

    local treatment_by_facility = {}
    for id, treatment in pairs(Diseases.treatments) do
        if treatment.facility then
            treatment_by_facility[treatment.facility] = id
            treatment.localised_name = Types.definitions[treatment.facility].localised_name
        end
        treatment.sprite = "sosciencity-treatment-" .. treatment.name
        treatment.icon = "[img=" .. treatment.sprite .. "]"
    end

    local function get_treatment(disease)
        if disease.is_treatable == false then
            return TREATMENT_NOT_TREATABLE
        end
        if not disease.curing_facility then
            return TREATMENT_GENERAL_MEDICINE
        end

        local treatment = treatment_by_facility[disease.curing_facility]
        if not treatment then
            error(string.format("Disease '%s' has a curing facility without a treatment entry.", disease.name))
        end
        return treatment
    end

    local function get_localised_cure(disease)
        local treatment = Diseases.treatments[disease.treatment]

        if disease.is_treatable == false then
            return {"sosciencity.not-curable", treatment.icon}
        end

        local points = {
            {"sosciencity.treated-in", treatment.icon, treatment.localised_name},
            {"sosciencity.cure-workload", disease.curing_workload}
        }

        if disease.cure_items then
            points[#points + 1] = {
                "sosciencity.cure-medicine",
                Tirislib.Locales.create_enumeration(
                    Tirislib.Luaq.from(disease.cure_items):select(
                        function(item, count)
                            return Tirislib.Locales.display_item_stack_datastage(item, count)
                        end
                    ):to_array(),
                    ", "
                )
            }
        end

        if disease.complication then
            points[#points + 1] = {
                "sosciencity.complication",
                {"disease-name." .. disease.complication},
                get_percentage(disease.complication_probability)
            }
        end

        return Tirislib.Locales.create_enumeration(points, "\n")
    end

    --- Returns a locale for an immunity duration, using lifelong_key for math.huge and key otherwise.
    local function get_localised_immunity(duration, key, lifelong_key)
        if duration == math.huge then
            return {lifelong_key}
        end
        return {
            key,
            Tirislib.Locales.display_ingame_time(duration),
            Tirislib.Locales.display_time(math.ceil(duration / 3600) * 3600)
        }
    end

    local function get_localised_properties(disease)
        local points = {
            disease.natural_recovery
            and
            {
                "sosciencity.natural-recovery",
                Tirislib.Locales.display_ingame_time(disease.natural_recovery),
                Tirislib.Locales.display_time(math.ceil(disease.natural_recovery / 3600) * 3600)
            }
            or
            {"sosciencity.no-natural-recovery"}
        }

        if disease.lethality and disease.complication_lethality then
            points[#points + 1] =
                disease.lethality == disease.complication_lethality and
                {"sosciencity.lethality", get_percentage(disease.lethality)} or
                {
                    "sosciencity.lethality-cure",
                    get_percentage(disease.lethality),
                    get_percentage(disease.complication_lethality)
                }
        elseif disease.lethality or disease.complication_lethality then
            points[#points + 1] = {
                "sosciencity.lethality",
                get_percentage(disease.lethality or disease.complication_lethality)
            }
        end

        if disease.contagiousness then
            points[#points + 1] = {"sosciencity.contagious", get_percentage(disease.contagiousness)}
        end

        if disease.immunity_duration then
            points[#points + 1] = get_localised_immunity(
                disease.immunity_duration,
                "sosciencity.immunity",
                "sosciencity.immunity-lifelong"
            )
        end

        if disease.vaccine_immunity_duration then
            points[#points + 1] = get_localised_immunity(
                disease.vaccine_immunity_duration,
                "sosciencity.vaccine-immunity",
                "sosciencity.vaccine-immunity-lifelong"
            )
        end

        if disease.escalation then
            points[#points + 1] = {
                "sosciencity.escalation",
                {"disease-name." .. disease.escalation},
                get_percentage(disease.escalation_probability)
            }
        end

        return Tirislib.Locales.create_enumeration(points, "\n")
    end

    local function get_localised_description(disease)
        return Tirislib.Locales.create_enumeration(
            {
                {"sosciencity.bold", disease.localised_name},
                -- test diseases have no flavor text; pairs skips the nil
                not disease.is_test and {"sosciencity.grey", {"disease-description." .. disease.name}} or nil,
                get_localised_properties(disease),
                {"sosciencity.work-effectivity", disease.work_effectivity * 100},
                get_localised_cure(disease)
            },
            "\n",
            "\n\n"
        )
    end

    for id, disease in pairs(Diseases.values) do
        if disease.lethality and not disease.complication_lethality then
            disease.complication_lethality = math.min(disease.lethality, Diseases.default_complication_lethality)
        end

        disease.localised_name = disease.is_test and disease.name or {"disease-name." .. disease.name}
        disease.treatment = get_treatment(disease)
        disease.localised_description = get_localised_description(disease)
        disease.id = id

        -- normalize is_treatable: absent or true → true, false → false
        disease.is_treatable = disease.is_treatable ~= false

        -- convert recovery from ticks till recovery to progress per tick
        disease.natural_recovery = disease.natural_recovery and 1 / disease.natural_recovery or nil

        -- derive the probability per tick of losing the immunity from the immunity durations (0 for lifelong)
        disease.immunity_waning_rate = disease.immunity_duration and 1 / disease.immunity_duration or nil
        disease.vaccine_immunity_waning_rate =
            disease.vaccine_immunity_duration and 1 / disease.vaccine_immunity_duration or nil

        -- exchange escalation and complication diseases with their ID for efficient lookups
        disease.escalation = disease.escalation and get_disease_id(disease.escalation) or nil
        disease.complication = disease.complication and get_disease_id(disease.complication) or nil
    end

    for staged_disease, names in pairs(Diseases.stages) do
        for stage, name in pairs(names) do
            local disease = Diseases.values[get_disease_id(name)]
            disease.staged_disease = staged_disease
            disease.stage = stage
        end
    end
end

return Diseases
