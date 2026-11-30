-- Pint's Fishing: putting the off-hand back. Equipping a fishing pole takes your main hand and your off-hand (a shield,
-- an off-hand item or a second weapon) off together; equipping the main hand again only puts the main hand back. This
-- remembers what the off-hand slot held when the pole went on, and puts it back on as soon as a one-handed main hand
-- replaces the pole. (A two-hander leaves no off-hand behind, so nothing happens then.)
local ADDON, NS = ...
local PF = _G.PintsFishing or NS
local GIII = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
local Equip = (C_Item and C_Item.EquipItemByName) or EquipItemByName
local CHAR = (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?")

local function IsPole(link)
	if not link then return false end
	local _, _, _, _, _, classID, subID = GIII(link)
	return classID == 2 and subID == 20
end
local function TwoHanded(link)
	if not link then return false end
	local _, _, _, loc = GIII(link)
	return loc == "INVTYPE_2HWEAPON"
end
local function Saved()
	local db = PF.db
	if not db then return nil end
	db.offSwap = db.offSwap or {}
	return db.offSwap
end
-- is that item in your bags? (bag, slot) - by item number, so a renamed or re-enchanted copy still counts
local function InBags(link)
	local want = link and tonumber(link:match("item:(%d+)"))
	if not (want and C_Container) then return nil end
	for bag = 0, 4 do
		for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
			if C_Container.GetContainerItemID(bag, slot) == want then return bag, slot end
		end
	end
end

local lastOff                       -- what the off-hand slot held the last time the main hand wasn't a pole
local hadPole
local pending                       -- the off-hand to put back once a fight ends
local function PutBack(link)
	if InCombatLockdown() then pending = link; return end
	pending = nil
	if GetInventoryItemLink("player", 17) then return end            -- (something's already there)
	if not InBags(link) then return end                               -- (sold, banked, mailed - nothing to do)
	pcall(Equip, link, 17)
	local name = link:match("%[(.-)%]")
	print(("|cffd4a017Pint's|r Fishing: %s back in your off-hand."):format(name or "your off-hand"))
end
local function Check()
	local main, off = GetInventoryItemLink("player", 16), GetInventoryItemLink("player", 17)
	local pole = IsPole(main)
	local S = Saved()
	if not S then return end
	if pole and not hadPole then
		-- the pole just went on: remember what the off-hand held (nothing, after a two-hander)
		S[CHAR] = lastOff
	elseif not pole then
		if hadPole and main and S[CHAR] and not TwoHanded(main) then
			local link = S[CHAR]
			S[CHAR] = nil
			-- (a moment later: the game finishes moving the pole to your bags first)
			C_Timer.After(0.3, function() PutBack(link) end)
		elseif hadPole and main then
			S[CHAR] = nil
		end
		lastOff = off
	end
	hadPole = pole
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN"); f:RegisterEvent("PLAYER_EQUIPMENT_CHANGED"); f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:SetScript("OnEvent", function(_, e, slot)
	if e == "PLAYER_LOGIN" then
		hadPole = IsPole(GetInventoryItemLink("player", 16))
		if not hadPole then lastOff = GetInventoryItemLink("player", 17) end
	elseif e == "PLAYER_REGEN_ENABLED" then
		if pending then PutBack(pending) end
	elseif slot == 16 or slot == 17 then
		Check()
	end
end)
