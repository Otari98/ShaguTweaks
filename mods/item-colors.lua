local _G = ShaguTweaks.GetGlobalEnv()
local T = ShaguTweaks.T
local HookAddonOrVariable = ShaguTweaks.HookAddonOrVariable
local hooksecurefunc = ShaguTweaks.hooksecurefunc

local module = ShaguTweaks:register({
  title = T["Item Rarity Borders"],
  description = T["Show item rarity as the border color on bags, bank, character and inspect frames."],
  expansions = { ["vanilla"] = true, ["tbc"] = true },
  category = T["Tooltip & Items"],
  enabled = true,
})

module.enable = function(self)
  local function ReplaceBorderTexture(frame)
    local texture = frame:GetNormalTexture()
    texture:SetTexture("Interface\\AddOns\\ShaguTweaks\\img\\UI-Quickslot3.blp")
    frame.ShaguTweaks_border = texture
    return texture
  end

  do -- paperdoll
    hooksecurefunc(_G, "PaperDollItemSlotButton_Update", function()
      local button = this
      local border = button.ShaguTweaks_border
      if not border then border = ReplaceBorderTexture(button) end
      local id = button:GetID()
      local quality = GetInventoryItemQuality("player", id)
      if quality and GetInventoryItemTexture("player", id) and id >= 0 and id <= 19 then
        border:SetVertexColor(GetItemQualityColor(quality))
      else
        border:SetVertexColor(.5, .5, .5)
      end
    end)
  end

  do -- inspect
    HookAddonOrVariable("Blizzard_InspectUI", function()
      hooksecurefunc(_G, "InspectPaperDollItemSlotButton_Update", function(button)
        local border = button.ShaguTweaks_border
        if not border then border = ReplaceBorderTexture(button) end
        local id = button:GetID()
        local unit = InspectFrame.unit
        local link = GetInventoryItemLink(unit, id)
        border:SetVertexColor(.5, .5, .5)
        if link then
          local _, _, istring = string.find(link, "|H(.+)|h")
          local _, _, quality = GetItemInfo(istring)
          if quality then
            border:SetVertexColor(GetItemQualityColor(quality))
          end
        end
      end)
    end)
  end

  do -- bags
    local function UpdateBagFrameBorders(frame)
    	local id = frame:GetID()
      local name = frame:GetName()
      for i = 1, frame.size do
        local button = _G[name.."Item"..i]
        local border = button.ShaguTweaks_border
        if not border then border = ReplaceBorderTexture(button) end
        local slot = button:GetID()
        local link = GetContainerItemLink(id, slot)
        border:SetVertexColor(.5, .5, .5)
        if link then
          local _, _, istring = string.find(link, "|H(.+)|h")
          local _, _, quality = GetItemInfo(istring)
          if quality then
            border:SetVertexColor(GetItemQualityColor(quality))
          end
        end
      end
    end
    hooksecurefunc(_G, "ContainerFrame_Update", UpdateBagFrameBorders)
    hooksecurefunc(_G, "ContainerFrame_OnShow", function() UpdateBagFrameBorders(this) end)
  end

  do -- bank
    local function UpdateBankButtonBorder()
      local button = this
      if button:GetParent() ~= BankFrame then return end
      local border = button.ShaguTweaks_border
      if not border then border = ReplaceBorderTexture(button) end
      if button.isBag then
        local link = GetInventoryItemLink("player", button:GetInventorySlot())
        if link then
          local _, _, istring = string.find(link, "|H(.+)|h")
          local _, _, quality = GetItemInfo(istring)
          if quality then
            border:SetVertexColor(GetItemQualityColor(quality))
          end
        end
      else
        local slot = button:GetID()
        local link = GetContainerItemLink(BANK_CONTAINER, slot)
        border:SetVertexColor(.5, .5, .5)
        if link then
          local _, _, istring = string.find(link, "|H(.+)|h")
          local _, _, quality = GetItemInfo(istring)
          if quality then
            border:SetVertexColor(GetItemQualityColor(quality))
          end
        end
      end
    end
    hooksecurefunc(_G, "BankFrameItemButton_OnUpdate", UpdateBankButtonBorder)
  end
end
