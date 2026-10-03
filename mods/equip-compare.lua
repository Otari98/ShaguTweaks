local _G = ShaguTweaks.GetGlobalEnv()
local T = ShaguTweaks.T
local GetItemIDFromLink = ShaguTweaks.GetItemIDFromLink
local GetItemLinkByName = ShaguTweaks.GetItemLinkByName
local HookScript = ShaguTweaks.HookScript

local module = ShaguTweaks:register({
  title = T["Equip Compare"],
  description = T["Shows currently equipped items on tooltips while the shift key is pressed."],
  expansions = { ["vanilla"] = true, ["tbc"] = nil },
  category = T["Tooltip & Items"],
  enabled = true,
})

module.enable = function()
  local wrapping_lines = {
    ["^Set:"] = gsub("^"..ITEM_SET_BONUS, "%%s", ""),
    ["^%(%d%) Set:"] = gsub(gsub(ITEM_SET_BONUS_GRAY, "%(%%d%)", "^%%(%%d%%)"), "%%s", ""),
    ["^Effect:"] = gsub("^"..ITEM_SPELL_EFFECT, "%%s", ""),
    ["^Equip:"] = "^"..ITEM_SPELL_TRIGGER_ONEQUIP,
    ["^Chance on hit:"] = "^"..ITEM_SPELL_TRIGGER_ONPROC,
    ["^Use:"] = "^"..ITEM_SPELL_TRIGGER_ONUSE,
    ["^\nRequires"] = "^\n"..gsub(ITEM_REQ_SKILL, "%%s", "")
  }

  -- tooltip data cache
  local lines = {}
  for i = 1, 30 do lines[i] = {} end

  local function AddHeader(tooltip)
    local name = tooltip:GetName()

    -- remove previous tooltip data
    for i in pairs(lines) do
      for j in pairs(lines[i]) do lines[i][j] = nil end
    end

    -- store current tooltip data
    for i = 1, tooltip:NumLines() do
      local left = _G[name.."TextLeft"..i]
      local right =  _G[name.."TextRight"..i]
      local leftText = left:GetText()
      local rightText = right:IsShown() and right:GetText()
      local rL, gL, bL = left:GetTextColor()
      local rR, gR, bR = right:GetTextColor()
      if not lines[i] then lines[i] = {} end
      lines[i][1] = leftText
      lines[i][2] = rightText
      lines[i][3] = rL
      lines[i][4] = gL
      lines[i][5] = bL
      lines[i][6] = rR
      lines[i][7] = gR
      lines[i][8] = bR
    end

    -- reconstruct tooltip from the top
    -- add "Currently Equipped" header
    tooltip:SetText(CURRENTLY_EQUIPPED, .5, .5, .5, 1, false)
    for _, data in ipairs(lines) do
      -- add the rest
      if data[2] then
        tooltip:AddDoubleLine(data[1], data[2], data[3], data[4], data[5], data[6], data[7], data[8])
      else
        local wrap = false
        -- flavor text is wrapped
        if strsub(data[1] or "", 1, 1) == "\"" then
          wrap = true
        else
          for _, pattern in pairs(wrapping_lines) do
            if strfind(data[1] or "", pattern) then
              wrap = true
              break
            end
          end
        end
        tooltip:AddLine(data[1], data[3], data[4], data[5], wrap)
      end
    end

    -- update tooltip sizes
    tooltip:Show()
  end

  local function SlotIndex(invtype)
    if invtype == "INVTYPE_AMMO" then return 0
    elseif invtype == "INVTYPE_HEAD" then return 1
    elseif invtype == "INVTYPE_NECK" then return 2
    elseif invtype == "INVTYPE_SHOULDER" then return 3
    elseif invtype == "INVTYPE_BODY" then return 4
    elseif invtype == "INVTYPE_CHEST" then return 5
    elseif invtype == "INVTYPE_ROBE" then return 5
    elseif invtype == "INVTYPE_WAIST" then return 6
    elseif invtype == "INVTYPE_LEGS" then return 7
    elseif invtype == "INVTYPE_FEET" then return 8
    elseif invtype == "INVTYPE_WRIST" then return 9
    elseif invtype == "INVTYPE_HAND" then return 10
    elseif invtype == "INVTYPE_FINGER" then return 11, 12
    elseif invtype == "INVTYPE_TRINKET" then return 13, 14
    elseif invtype == "INVTYPE_CLOAK" then return 15
    elseif invtype == "INVTYPE_2HWEAPON" or invtype == "INVTYPE_WEAPONMAINHAND" or invtype == "INVTYPE_WEAPON"
        or invtype == "INVTYPE_WEAPONOFFHAND" or invtype == "INVTYPE_HOLDABLE" or invtype == "INVTYPE_SHIELD"
        then return 16, 17
    elseif invtype == "INVTYPE_RANGED" or invtype == "INVTYPE_RANGEDRIGHT" then return 18
    elseif invtype == "INVTYPE_TABARD" then return 19
    end
  end

  -- prevent tooltips from going off screen
  ShoppingTooltip1:SetClampedToScreen(true)
  ShoppingTooltip2:SetClampedToScreen(true)

  -- restore horizontal alignment caused by AddHeader function
  for t = 1, 2 do
    local tooltip = "ShoppingTooltip"..t
    for i = 1, 30 do
      _G[tooltip.."TextLeft"..i]:SetJustifyH("LEFT")
      _G[tooltip.."TextRight"..i]:SetJustifyH("LEFT")
    end
  end

  local function ShowCompare(tooltip, onMouseOverOnly)
    -- abort if shift is not pressed
    if not IsShiftKeyDown() or (onMouseOverOnly and GetMouseFocus() ~= tooltip) then
      ShoppingTooltip1:Hide()
      ShoppingTooltip2:Hide()
      return
    end

    if tooltip.GetItem then
      local name, link, itemID = tooltip:GetItem()
      tooltip.itemID = itemID or GetItemIDFromLink(link)
      tooltip.itemLink = link
    end

    if not tooltip.itemID then return end

    local itemName, itemLink, itemQuality, itemLevel, itemType, itemSubType, itemCount, itemEquipLoc, itemTexture = GetItemInfo(tooltip.itemID)
    local index1, index2 = SlotIndex(itemEquipLoc)

    -- abort if not a piece of gear
    if not index1 then return end

    -- determine screen part
    local x = GetCursorPosition() / UIParent:GetScale()
    local middle = GetScreenWidth() / 2
    local anchor, relative
    if x < middle then
      anchor, relative = "TOPLEFT", "TOPRIGHT"
    else
      anchor, relative = "TOPRIGHT", "TOPLEFT"
    end

    -- first tooltip
    ShoppingTooltip1:SetOwner(tooltip, "ANCHOR_NONE")
    ShoppingTooltip1:ClearAllPoints()
    ShoppingTooltip1:SetPoint(anchor, tooltip, relative, 0, 0)
    if ShoppingTooltip1.SetHyperlinkCompareItem then
      ShoppingTooltip1:SetHyperlinkCompareItem(tooltip.itemLink, 1, true)
      ShoppingTooltip1:Show()
    else
      ShoppingTooltip1:SetInventoryItem("player", index1)
      ShoppingTooltip1:Show()
      AddHeader(ShoppingTooltip1)
    end

    -- second tooltip
    if index2 and GetInventoryItemLink("player", index2) then
      ShoppingTooltip2:SetOwner(tooltip, "ANCHOR_NONE")
      ShoppingTooltip2:ClearAllPoints()
      if ShoppingTooltip1:IsShown() then
        ShoppingTooltip2:SetPoint(anchor, ShoppingTooltip1, relative, 0, 0)
      else
        ShoppingTooltip2:SetPoint(anchor, tooltip, relative, 0, 0)
      end
      if ShoppingTooltip1.SetHyperlinkCompareItem then
        ShoppingTooltip2:SetHyperlinkCompareItem(tooltip.itemLink, 2, true)
        ShoppingTooltip2:Show()
      else
        ShoppingTooltip2:SetInventoryItem("player", index2)
        ShoppingTooltip2:Show()
        AddHeader(ShoppingTooltip2)
      end
    end
  end

  -- hook tooltip methods to extract item ID
  local function HookTooltip(tooltip, onMouseOverOnly)
    if not tooltip then return end

    HookScript(tooltip, "OnHide", function()
      ShoppingTooltip1:Hide()
      ShoppingTooltip2:Hide()
      tooltip.itemID = nil
      tooltip.itemLink = nil
    end)

    HookScript(tooltip, "OnUpdate", function()
      ShowCompare(tooltip, onMouseOverOnly)
    end)

    if tooltip.GetItem then return end

    local original_SetInventoryItem = tooltip.SetInventoryItem
    function tooltip.SetInventoryItem(self, unit, slot)
      local hasItem, hasCooldown, repairCost = original_SetInventoryItem(self, unit, slot)
      self.itemID = GetItemIDFromLink(GetInventoryItemLink(unit, slot))
      return hasItem, hasCooldown, repairCost
    end

    local original_SetBagItem = tooltip.SetBagItem
    function tooltip.SetBagItem(self, container, slot)
      local hasCooldown, repairCost = original_SetBagItem(self, container, slot)
      self.itemID = GetItemIDFromLink(GetContainerItemLink(container, slot))
      return hasCooldown, repairCost
    end

    local original_SetHyperlink = tooltip.SetHyperlink
    function tooltip.SetHyperlink(self, arg1)
      original_SetHyperlink(self, arg1)
      self.itemID = GetItemIDFromLink(arg1)
    end

    local original_SetLootRollItem = tooltip.SetLootRollItem
    function tooltip.SetLootRollItem(self, rollID)
      original_SetLootRollItem(self, rollID)
      self.itemID = GetItemIDFromLink(GetLootRollItemLink(rollID))
    end

    local original_SetLootItem = tooltip.SetLootItem
    function tooltip.SetLootItem(self, slot)
      original_SetLootItem(self, slot)
      self.itemID = GetItemIDFromLink(GetLootSlotLink(slot))
    end

    local original_SetMerchantItem = tooltip.SetMerchantItem
    function tooltip.SetMerchantItem(self, merchantIndex)
      original_SetMerchantItem(self, merchantIndex)
      self.itemID = GetItemIDFromLink(GetMerchantItemLink(merchantIndex))
    end

    local original_SetQuestLogItem = tooltip.SetQuestLogItem
    function tooltip.SetQuestLogItem(self, itemType, index)
      original_SetQuestLogItem(self, itemType, index)
      self.itemID = GetItemIDFromLink(GetQuestLogItemLink(itemType, index))
    end

    local original_SetQuestItem = tooltip.SetQuestItem
    function tooltip.SetQuestItem(self, itemType, index)
      original_SetQuestItem(self, itemType, index)
      self.itemID = GetItemIDFromLink(GetQuestItemLink(itemType, index))
    end

    local original_SetInboxItem = tooltip.SetInboxItem
    function tooltip.SetInboxItem(self, mailID, attachmentIndex)
      original_SetInboxItem(self, mailID, attachmentIndex)
      if GetInboxItemLink then
        self.itemID = GetItemIDFromLink(GetInboxItemLink(mailID, attachmentIndex))
      else
        self.itemID = GetItemIDFromLink(GetItemLinkByName(GetInboxItem(mailID, attachmentIndex)))
      end
    end

    local original_SetCraftItem = tooltip.SetCraftItem
    function tooltip.SetCraftItem(self, skill, slot)
      original_SetCraftItem(self, skill, slot)
      self.itemID = GetItemIDFromLink(GetCraftReagentItemLink(skill, slot))
    end

    local original_SetCraftSpell = tooltip.SetCraftSpell
    function tooltip.SetCraftSpell(self, slot)
      original_SetCraftSpell(self, slot)
      self.itemID = GetItemIDFromLink(GetCraftItemLink(slot))
    end

    local original_SetTradeSkillItem = tooltip.SetTradeSkillItem
    function tooltip.SetTradeSkillItem(self, skillIndex, reagentIndex)
      original_SetTradeSkillItem(self, skillIndex, reagentIndex)
      if reagentIndex then
        self.itemID = GetItemIDFromLink(GetTradeSkillReagentItemLink(skillIndex, reagentIndex))
      else
        self.itemID = GetItemIDFromLink(GetTradeSkillItemLink(skillIndex))
      end
    end

    local original_SetAuctionItem = tooltip.SetAuctionItem
    function tooltip.SetAuctionItem(self, atype, index)
      original_SetAuctionItem(self, atype, index)
      self.itemID = GetItemIDFromLink(GetAuctionItemLink(atype, index))
    end

    local original_SetAuctionSellItem = tooltip.SetAuctionSellItem
    function tooltip.SetAuctionSellItem(self)
      original_SetAuctionSellItem(self)
      self.itemID = GetItemIDFromLink(GetItemLinkByName(GetAuctionSellItemInfo()))
    end

    local original_SetTradePlayerItem = tooltip.SetTradePlayerItem
    function tooltip.SetTradePlayerItem(self, index)
      original_SetTradePlayerItem(self, index)
      self.itemID = GetItemIDFromLink(GetTradePlayerItemLink(index))
    end

    local original_SetTradeTargetItem = tooltip.SetTradeTargetItem
    function tooltip.SetTradeTargetItem(self, index)
      original_SetTradeTargetItem(self, index)
      self.itemID = GetItemIDFromLink(GetTradeTargetItemLink(index))
    end
  end

  -- show item compare on default tooltips
  HookTooltip(GameTooltip)
  HookTooltip(ItemRefTooltip, true)

  -- show compare on atlas tooltips
  ShaguTweaks.HookAddonOrVariable("AtlasLoot", function()
    HookTooltip(AtlasLootTooltip)
    HookTooltip(AtlasLootTooltip2)
  end)

  ShaguTweaks.HookTooltip = HookTooltip
  ShaguTweaks.ShowCompare = ShowCompare
end
