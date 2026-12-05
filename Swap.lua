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
	-- (WoW Forever blocks an add-on changing gear in a fight: kept for when it ends)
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
	if pole and PF.db.wantMain and PF.db.wantMain[CHAR] and not hadPole then PF.db.wantMain[CHAR] = nil end
	if pole then
		-- (the pole you fish with, for when you cast without it on)
		PF.db.lastPole = PF.db.lastPole or {}
		PF.db.lastPole[CHAR] = main
	end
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
		-- (the weapon you had on before the pole, for when you're done fishing)
		if main then PF.db.lastMain = PF.db.lastMain or {}; PF.db.lastMain[CHAR] = main end
	end
	hadPole = pole
end

-- Fishing without a pole on ("Must have a Fishing Pole equipped"): the pole you last fished with goes on, if it's in
-- your bags (weapons change even in a fight). (The game won't let an add-on cast for you - press Fishing again.)
local function PoleBack()
	if not PF.db then return end
	local link = PF.db.lastPole and PF.db.lastPole[CHAR]
	local bag, slot = InBags(link)
	if not bag then
		-- (never fished on this character yet, or that pole's gone: any fishing pole in your bags)
		for b = 0, 4 do
			for s = 1, (C_Container.GetContainerNumSlots(b) or 0) do
				local l = C_Container.GetContainerItemLink(b, s)
				if l and IsPole(l) then link, bag = l, b; break end
			end
			if bag then break end
		end
	end
	if not bag then print("|cffd4a017Pint's|r Fishing: no fishing pole in your bags."); return end
	-- (WoW Forever blocks an add-on changing your gear in a fight)
	if InCombatLockdown() then print("|cffd4a017Pint's|r Fishing: can't put your pole on in a fight - try again after."); return end
	pcall(Equip, link, 16)
	local name = link:match("%[(.-)%]")
	print(("|cffd4a017Pint's|r Fishing: %s on - cast again."):format(name or "your fishing pole"))
end

-- done fishing (sound and targeting back to normal): the weapon you had on before the pole goes back on, and with a
-- one-hander, your off-hand after it. Nothing if the pole isn't on any more.
local pendingDone
function PF.FishingDone()
	if not PF.db or not IsPole(GetInventoryItemLink("player", 16)) then return end
	pendingDone = nil
	local link = PF.db.lastMain and PF.db.lastMain[CHAR]
	if not (link and InBags(link)) then return end
	-- (kept until it's really on: a swap asked for during a loading screen - into a battleground, say - doesn't happen,
	-- so it's tried again once you're in)
	PF.db.wantMain = PF.db.wantMain or {}
	PF.db.wantMain[CHAR] = true
	if InCombatLockdown() then return end      -- (blocked in a fight on WoW Forever: done when it ends)
	pcall(Equip, link, 16)
	C_Timer.After(1.5, function()
		if IsPole(GetInventoryItemLink("player", 16)) then return end      -- (still the pole: tried again after the next load)
		PF.db.wantMain[CHAR] = nil
		local name = link:match("%[(.-)%]")
		print(("|cffd4a017Pint's|r Fishing: done fishing - %s back on."):format(name or "your weapon"))
	end)
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN"); f:RegisterEvent("PLAYER_EQUIPMENT_CHANGED"); f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:RegisterEvent("UI_ERROR_MESSAGE"); f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:SetScript("OnEvent", function(_, e, slot, msg)
	if e == "PLAYER_ENTERING_WORLD" then
		-- (a weapon swap that was due when the loading screen came up)
		if PF.db and PF.db.wantMain and PF.db.wantMain[CHAR] then C_Timer.After(2, PF.FishingDone) end
		return
	end
	if e == "UI_ERROR_MESSAGE" then
		if type(msg) == "string" and not (issecretvalue and issecretvalue(msg)) and msg:find("Fishing Pole", 1, true) then PoleBack() end
		return
	end
	if e == "PLAYER_LOGIN" then
		hadPole = IsPole(GetInventoryItemLink("player", 16))
		if not hadPole then lastOff = GetInventoryItemLink("player", 17) end
	elseif e == "PLAYER_REGEN_ENABLED" then
		if pending then PutBack(pending) end
		if PF.db and PF.db.wantMain and PF.db.wantMain[CHAR] then C_Timer.After(0.5, PF.FishingDone) end
		if pendingDone then C_Timer.After(0.5, PF.FishingDone) end
	elseif slot == 16 or slot == 17 then
		Check()
	end
end)
