local _G = ShaguTweaks.GetGlobalEnv()
local T = ShaguTweaks.T
local gfind = string.gmatch or string.gfind
local module = ShaguTweaks:register({
  title = T["Auto Stance"],
  description = T["Automatically switch to the required warrior or druid stance on spell cast."],
  expansions = { ["vanilla"] = true, ["tbc"] = nil },
  enabled = true,
})

module.enable = function(self)
  local stancedance = CreateFrame("Frame", "ShaguTweaksStancedance")
  stancedance.scanString = string.gsub(SPELL_FAILED_ONLY_SHAPESHIFT, "%%s", "(.+)")
  stancedance:RegisterEvent("UI_ERROR_MESSAGE")
  stancedance:SetScript("OnEvent", function()
    for stances in gfind(arg1, stancedance.scanString) do
      for stance in gfind(stances, "[^,]+") do
        CastSpellByName(string.gsub(stance,"^%s*(.-)%s*$", "%1"))
      end
    end
  end)
end
