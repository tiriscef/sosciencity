local Assert = Tirislib.Testing.Assert

local DiseaseCategory = require("enums.disease-category")

local Diseases = require("constants.diseases")

Tirislib.Testing.add_test_case(
    "Every disease category is in exactly one category group",
    "diseases",
    function()
        local seen = {}
        for _, group in pairs(Diseases.category_groups) do
            for _, category in pairs(group.categories) do
                Assert.is_nil(seen[category], "category " .. category .. " is in two groups")
                seen[category] = true
            end
        end

        for name, category in pairs(DiseaseCategory) do
            Assert.is_true(seen[category], "category " .. name .. " is in no group")
        end
    end
)

Tirislib.Testing.add_test_case(
    "A disease's treatment matches its curing facility and treatability",
    "diseases",
    function()
        for _, disease in pairs(Diseases.values) do
            local treatment = Diseases.treatments[disease.treatment]
            Assert.not_nil(treatment, disease.name)

            if not disease.is_treatable then
                Assert.equals(treatment.name, "not-treatable", disease.name)
            else
                Assert.equals(treatment.facility, disease.curing_facility, disease.name)
            end
        end
    end
)
