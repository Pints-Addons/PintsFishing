-- Pint's Fishing: fishing levels on the world map. Under the zone name the map shows when you point at a zone (on a zone,
-- continent or world map), a line in the same style: "(Fishing 55-150)" - the lowest skill anything bites at, and where
-- nothing gets away - coloured for your skill: green - nothing gets away, yellow - some do, red - nothing bites for you
-- yet. Under it, the zone's recommended levels. On a zone's own map (pointing at nothing) its name and levels show the same way.
-- Zone skills are Classic's, plus WoW Forever's new waters (from Wowhead).  /pfish maplevels turns it off or on.
local PF = _G.PintsFishing
if not (PF and WorldMapFrame and C_Map and C_Map.GetMapInfo) then return end

local ZONE = (Enum and Enum.UIMapType and Enum.UIMapType.Zone) or 3
local function On() return not (PintsFishingDB and PintsFishingDB.mapLevels == false) end

local function ZoneOf(mapID)
	local info = C_Map.GetMapInfo(mapID)
	while info and info.mapType and info.mapType > ZONE and info.parentMapID and info.parentMapID > 0 do
		info = C_Map.GetMapInfo(info.parentMapID)
	end
	return info
end
-- "(Fishing 55-150)" coloured for your skill
local function Short(name)
	local base = PF.ZONE_BASE and PF.ZONE_BASE[name]
	if not base then return end
	local skill = (PF.Skill and PF.Skill()) or 0
	local c = PF.Chance and PF.Chance(skill, base) or 0
	local col = (c >= 1 and "|cff40ff40") or (c > 0 and "|cffffd100") or "|cffff6060"
	return ("%s(Fishing %d-%d)|r"):format(col, math.max(1, base + 5), base + 95)
end
PF.ZoneFishingShort = Short

-- the zone's recommended levels, under the fishing line: "(Level 51-58)", coloured for your level - red: too high
-- for you yet, yellow: your level, green: you're past it, grey: well past it. Classic's ranges; zones not in the list
-- (WoW Forever's new ones) ask the game (C_Map.GetMapLevels) when it knows them
local LEVELS = {
	["Elwynn Forest"] = { 1, 10 }, ["Dun Morogh"] = { 1, 10 }, ["Teldrassil"] = { 1, 10 }, ["Durotar"] = { 1, 10 },
	["Mulgore"] = { 1, 10 }, ["Tirisfal Glades"] = { 1, 10 }, ["Westfall"] = { 10, 20 }, ["Loch Modan"] = { 10, 20 },
	["Darkshore"] = { 10, 20 }, ["Silverpine Forest"] = { 10, 20 }, ["The Barrens"] = { 10, 25 },
	["Redridge Mountains"] = { 15, 25 }, ["Stonetalon Mountains"] = { 15, 27 }, ["Ashenvale"] = { 18, 30 },
	["Duskwood"] = { 18, 30 }, ["Hillsbrad Foothills"] = { 20, 30 }, ["Wetlands"] = { 20, 30 },
	["Thousand Needles"] = { 25, 35 }, ["Alterac Mountains"] = { 30, 40 }, ["Arathi Highlands"] = { 30, 40 },
	["Desolace"] = { 30, 40 }, ["Stranglethorn Vale"] = { 30, 45 }, ["Dustwallow Marsh"] = { 35, 45 },
	["Badlands"] = { 35, 45 }, ["Swamp of Sorrows"] = { 35, 45 }, ["Feralas"] = { 40, 50 }, ["The Hinterlands"] = { 40, 50 },
	["Tanaris"] = { 40, 50 }, ["Searing Gorge"] = { 43, 50 }, ["Azshara"] = { 45, 55 }, ["Blasted Lands"] = { 45, 55 },
	["Un'Goro Crater"] = { 48, 55 }, ["Felwood"] = { 48, 55 }, ["Burning Steppes"] = { 50, 58 },
	["Western Plaguelands"] = { 51, 58 }, ["Eastern Plaguelands"] = { 53, 60 }, ["Winterspring"] = { 55, 60 },
	["Deadwind Pass"] = { 55, 60 }, ["Silithus"] = { 55, 60 },
}
local zoneIDs
local function ZoneID(name)
	if not zoneIDs then
		zoneIDs = {}
		for _, root in ipairs({ 1415, 1414, 947 }) do
			local ok, kids = pcall(C_Map.GetMapChildrenInfo, root, ZONE, true)
			for _, k in ipairs(ok and kids or {}) do if k.name and not zoneIDs[k.name] then zoneIDs[k.name] = k.mapID end end
		end
	end
	return zoneIDs[name]
end
local function LevelLine(name)
	local r = LEVELS[name]
	local lo, hi = r and r[1], r and r[2]
	if not lo and C_Map.GetMapLevels then
		local id = ZoneID(name)
		if id then local ok, a, b = pcall(C_Map.GetMapLevels, id); if ok and a and b and a > 0 then lo, hi = a, b end end
	end
	if not lo then return end
	local me = UnitLevel("player") or 1
	local col = (me < lo and "|cffff4040") or (me <= hi and "|cffffd100") or (me <= hi + 5 and "|cff40ff40") or "|cff9d9d9d"
	return ("%s(Level %d-%d)|r"):format(col, lo, hi)
end
PF.ZoneLevelLine = LevelLine

-- the map's own zone-name label (the big name when you point at a zone): our line goes under it, in its own font
local label
local function FindLabel()
	if label then return label end
	for dp in pairs(WorldMapFrame.dataProviders or {}) do
		local l = type(dp) == "table" and dp.Label
		if type(l) == "table" and l.Name and l.Description and l.Name.GetText then label = l; return l end
	end
end
-- our own copy of that label's look, for a zone's own map when you're pointing at nothing
local holder = WorldMapFrame.ScrollContainer or WorldMapFrame
local own = CreateFrame("Frame", nil, holder); own:SetAllPoints(holder); own:SetFrameLevel((holder:GetFrameLevel() or 1) + 40)
own.name = own:CreateFontString(nil, "OVERLAY", "WorldMapTextFont" and _G.WorldMapTextFont and "WorldMapTextFont" or "GameFontNormalHuge")
own.name:SetPoint("TOP", own, "TOP", 0, -12)
own.sub = own:CreateFontString(nil, "OVERLAY", "SubZoneTextFont" and _G.SubZoneTextFont and "SubZoneTextFont" or "GameFontHighlightLarge")
own.sub:SetPoint("TOP", own.name, "BOTTOM", 0, -2)
own.lvl = own:CreateFontString(nil, "OVERLAY", "SubZoneTextFont" and _G.SubZoneTextFont and "SubZoneTextFont" or "GameFontHighlightLarge")
own.lvl:SetPoint("TOP", own.sub, "BOTTOM", 0, -2)
-- our two lines (fishing level, recommended levels): smaller than the zone's name and a little see-through, so they
-- sit under it quietly
local SMALL, SOFT = 0.75, 0.7
local function Soften(fs)
	local font, size, flags = fs:GetFont()
	if font then fs:SetFont(font, math.max(9, math.floor((size or 14) * SMALL + 0.5)), flags) end
	fs:SetAlpha(SOFT)
end
Soften(own.sub); Soften(own.lvl)
own:Hide()

local mine, mineLvl  -- our lines under the game's label (our own font strings, so the game never overwrites them)
local acc = 0
local watch = CreateFrame("Frame", nil, WorldMapFrame)
watch:SetScript("OnUpdate", function(_, el)
	acc = acc + el
	if acc < 0.05 then return end
	acc = 0
	local l = FindLabel()
	if l and not mine then
		mine = l:CreateFontString(nil, "OVERLAY")
		local font, size, flags = l.Description:GetFont()
		if font then mine:SetFont(font, size or 14, flags) else mine:SetFontObject("GameFontHighlightLarge") end
		mine:SetShadowColor(0, 0, 0, 1); mine:SetShadowOffset(1, -1)
		mineLvl = l:CreateFontString(nil, "OVERLAY")
		if font then mineLvl:SetFont(font, size or 14, flags) else mineLvl:SetFontObject("GameFontHighlightLarge") end
		mineLvl:SetShadowColor(0, 0, 0, 1); mineLvl:SetShadowOffset(1, -1)
		Soften(mine); Soften(mineLvl)
	end
	local shown = l and l:IsShown() and l.Name:IsShown() and l.Name:GetText()
	if shown and shown ~= "" then
		own:Hide()
		local f = On() and Short(shown)
		local d = l.Description:IsShown() and l.Description:GetText()
		local below = (d and d ~= "") and l.Description or l.Name
		if f then
			mine:ClearAllPoints(); mine:SetPoint("TOP", below, "BOTTOM", 0, -2)
			mine:SetText(f); mine:Show(); below = mine
		else mine:Hide() end
		-- (not when the game's own line already gives the levels)
		local lv = On() and not (d and d:find("%d")) and LevelLine(shown)
		if lv then
			mineLvl:ClearAllPoints(); mineLvl:SetPoint("TOP", below, "BOTTOM", 0, -2)
			mineLvl:SetText(lv); mineLvl:Show()
		else mineLvl:Hide() end
		return
	end
	if mine then mine:Hide(); mineLvl:Hide() end
	-- nothing pointed at: a zone's own map shows its name and fishing level the same way
	local id = WorldMapFrame:GetMapID()
	local info = id and C_Map.GetMapInfo(id)
	local f, z
	local lv
	if On() and info and info.mapType and info.mapType >= ZONE then
		z = ZoneOf(id); f = z and Short(z.name); lv = z and LevelLine(z.name)
		if lv and not f then f, lv = lv, nil end
	end
	if f then
		-- the zone's name and level fade out after a moment, so the map behind them shows (back when the map changes
		-- or is opened again)
		local key = z.name .. f
		if own.key ~= key then own.key = key; own.at = GetTime() end
		local t = GetTime() - (own.at or 0)
		own:SetAlpha((t < 2.5 and 1) or (t < 3.5 and (3.5 - t)) or 0)
		own.name:SetText(z.name); own.sub:SetText(f); own.lvl:SetText(lv or ""); own:Show()
	else own:Hide(); own.key = nil end
end)
WorldMapFrame:HookScript("OnHide", function() own:Hide(); own.key = nil; if mine then mine:Hide(); mineLvl:Hide() end end)

-- /pfish maplevels
local prev = SlashCmdList.PINTSFISHING
SlashCmdList.PINTSFISHING = function(msg)
	local m = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	if m == "maplevels" or m == "map" then
		PintsFishingDB = PintsFishingDB or {}
		PintsFishingDB.mapLevels = not On() and true or false
		print("|cff33ccffPint's Fishing|r: fishing levels on the world map " .. (On() and "on" or "off") .. ".")
	elseif prev then prev(msg) end
end
