-- Pint's Fishing: your Fishing level big on the screen, to read from across the room while you fish away from the
-- keyboard - shown while a fishing pole is in your hands (or always, if you'd rather). Drag it where you want it.
-- And a banner across the top of the screen (like Shield Arcs' Innervate one) every 10 levels, and when you reach your
-- cap (75, 150, 225 - time to train the next rank - and 300).
--   /pfish big          turn the big number on or off
--   /pfish big always   show it even without a pole on (again: only with a pole)
--   /pfish big 96       its size (40-200)
--   /pfish big lock     lock or unlock it in place
--   /pfish big test     show a milestone banner
--   /pfish banners      turn the level banners on or off
--   /pfish ding         the quiet ding on every other Fishing level, on or off
local PF = _G.PintsFishing
if not PF then return end
local CHAR = (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?")
local ICON = "Interface\\Icons\\Trade_Fishing"
local function DB()
	PintsFishingDB = PintsFishingDB or {}
	local d = PintsFishingDB
	d.big = d.big or {}
	d.lastRank = d.lastRank or {}
	return d
end
local function Skill() if PF.Skill then return PF.Skill() end end
local function Pole() return PF.HasPole and PF.HasPole() end

---------------------------------------------------------------- the big number
local big = CreateFrame("Frame", "PintsFishingBigLevel", UIParent)
big:SetSize(260, 120); big:SetFrameStrata("MEDIUM"); big:SetClampedToScreen(true); big:Hide()
big:SetMovable(true); big:EnableMouse(true); big:RegisterForDrag("LeftButton")
big.num = big:CreateFontString(nil, "OVERLAY"); big.num:SetPoint("CENTER", 0, 8)
big.max = big:CreateFontString(nil, "OVERLAY"); big.max:SetPoint("BOTTOMLEFT", big.num, "BOTTOMRIGHT", 6, 10)
big.cap = big:CreateFontString(nil, "OVERLAY"); big.cap:SetPoint("TOP", big.num, "BOTTOM", 0, -2)
big.icon = big:CreateTexture(nil, "ARTWORK"); big.icon:SetTexture(ICON); big.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
big.icon:SetPoint("RIGHT", big.num, "LEFT", -10, 0)
big:SetScript("OnDragStart", function(self) if not DB().big.locked then self:StartMoving() end end)
big:SetScript("OnDragStop", function(self)
	self:StopMovingOrSizing()
	local p, _, rp, x, y = self:GetPoint()
	DB().big.pos = { p, rp, x, y }
end)
big:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_BOTTOM"); GameTooltip:AddLine("Your Fishing level")
	GameTooltip:AddLine(DB().big.locked and "Locked - /pfish big lock to move it" or "Drag to move - /pfish big lock to lock it", 1, 1, 1)
	GameTooltip:AddLine("/pfish big 120 - size;  /pfish big - off", 0.7, 0.7, 0.7); GameTooltip:Show()
end)
big:SetScript("OnLeave", function() GameTooltip:Hide() end)

local function Style()
	local b = DB().big
	local size = math.max(40, math.min(200, tonumber(b.size) or 96))
	big.num:SetFont(STANDARD_TEXT_FONT, size, "THICKOUTLINE"); big.num:SetTextColor(1, 0.82, 0.2)
	big.max:SetFont(STANDARD_TEXT_FONT, math.floor(size * 0.38), "THICKOUTLINE"); big.max:SetTextColor(0.85, 0.85, 0.85)
	big.cap:SetFont(STANDARD_TEXT_FONT, math.max(12, math.floor(size * 0.2)), "OUTLINE")
	big.icon:SetSize(size * 0.62, size * 0.62)
	big:SetSize(size * 3, size * 1.35)
	big:ClearAllPoints()
	if b.pos then big:SetPoint(b.pos[1], UIParent, b.pos[2], b.pos[3], b.pos[4]) else big:SetPoint("TOP", UIParent, "TOP", 0, -170) end
	big:EnableMouse(not b.locked)
end

local function Update()
	local b = DB().big
	if b.off then big:Hide(); return end
	local rank, max, bonus = Skill()
	if not rank or (not b.always and not Pole()) then big:Hide(); return end
	big.num:SetText(rank)
	big.max:SetText("/ " .. (max or "?"))
	-- your fishing with gear, lure and buffs: "305 = 230 + 75"
	local line = ((bonus or 0) > 0) and ("|cff40ff40%d|r |cffc8e0ff= %d + %d|r"):format(rank + bonus, rank, bonus) or ""
	if max and rank >= max and max < 300 then
		line = line .. (line ~= "" and "   " or "") .. "|cffff6040Capped - train the next rank|r"
	end
	big.cap:SetText(line)
	big:Show()
end
PF.BigLevelUpdate = Update

---------------------------------------------------------------- the banner
local banner
local function Splash(title, sub)
	if not banner then
		banner = CreateFrame("Frame", nil, UIParent); banner:SetSize(560, 82); banner:SetPoint("TOP", 0, -64)
		banner:SetFrameStrata("HIGH"); banner:EnableMouse(false); banner:Hide()
		banner.bg = banner:CreateTexture(nil, "BACKGROUND"); banner.bg:SetAllPoints()
		banner.bg:SetColorTexture(0.01, 0.07, 0.10, 0.84)
		for _, side in ipairs({ "TOP", "BOTTOM" }) do
			local l = banner:CreateTexture(nil, "BORDER"); l:SetHeight(2)
			l:SetPoint(side .. "LEFT", 0, 0); l:SetPoint(side .. "RIGHT", 0, 0); l:SetColorTexture(0.95, 0.75, 0.25, 0.95)
		end
		banner.icon = banner:CreateTexture(nil, "ARTWORK"); banner.icon:SetSize(60, 60); banner.icon:SetPoint("LEFT", 14, 0)
		banner.icon:SetTexture(ICON); banner.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		banner.t1 = banner:CreateFontString(nil, "OVERLAY"); banner.t1:SetFont(STANDARD_TEXT_FONT, 32, "THICKOUTLINE")
		banner.t1:SetPoint("TOPLEFT", banner.icon, "TOPRIGHT", 16, -2); banner.t1:SetTextColor(0.45, 0.85, 1)
		banner.t2 = banner:CreateFontString(nil, "OVERLAY"); banner.t2:SetFont(STANDARD_TEXT_FONT, 17, "OUTLINE")
		banner.t2:SetPoint("TOPLEFT", banner.t1, "BOTTOMLEFT", 2, -4); banner.t2:SetTextColor(1, 1, 1)
		banner:SetScript("OnUpdate", function(self, el)
			self.age = (self.age or 0) + el
			local a = self.age
			if a < 0.25 then self:SetAlpha(a / 0.25) elseif a < 5 then self:SetAlpha(1)
			elseif a < 6.5 then self:SetAlpha(1 - (a - 5) / 1.5) else self:Hide() end
		end)
	end
	banner.t1:SetText(title); banner.t2:SetText(sub or "")
	banner.age = 0; banner:SetAlpha(0); banner:Show()
	pcall(PlaySound, (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959, "Master")
	print("|cffd4a017Pint's|r Fishing: " .. title:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") .. (sub and (" - " .. sub) or ""))
end
local NEXT_RANK = { [75] = "Journeyman", [150] = "Expert", [225] = "Artisan" }
local function Milestone(rank, max)
	if max and rank >= max then
		if max >= 300 then return Splash("FISHING 300!", "Maxed out - the best fisher there is") end
		return Splash("FISHING " .. rank .. " - CAPPED", "Train " .. (NEXT_RANK[max] or "the next rank of") .. " Fishing to keep leveling")
	end
	local nxt = max and (" - " .. (max - rank) .. " to go until the " .. max .. " cap") or ""
	Splash("FISHING " .. rank, "Another 10 levels" .. nxt)
end

local function Check()
	local rank, max = Skill()
	if not rank or rank == 0 then return end
	local d = DB()
	local was = d.lastRank[CHAR]
	d.lastRank[CHAR] = rank
	if was and rank > was and d.banners ~= false then
		if (max and rank >= max and was < max) then Milestone(rank, max)
		elseif math.floor(rank / 10) > math.floor(was / 10) then Milestone(rank, max)
		elseif d.ding ~= false then pcall(PlaySound, (SOUNDKIT and SOUNDKIT.MAP_PING) or 3175, "SFX") end   -- (a quiet ding)
	elseif was and rank > was and d.ding ~= false then
		pcall(PlaySound, (SOUNDKIT and SOUNDKIT.MAP_PING) or 3175, "SFX")
	end
	Update()
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "SKILL_LINES_CHANGED", "CHAT_MSG_SKILL", "UNIT_INVENTORY_CHANGED", "PLAYER_EQUIPMENT_CHANGED" }) do
	pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, e)
	if e == "PLAYER_ENTERING_WORLD" then Style() end
	C_Timer.After(0.2, function() pcall(Check) end)
end)

---------------------------------------------------------------- /pfish big, /pfish banners
local prev = SlashCmdList.PINTSFISHING
SlashCmdList.PINTSFISHING = function(msg)
	local m = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	local P = function(t) print("|cffd4a017Pint's|r Fishing: " .. t) end
	if m == "ding" then
		local d = DB(); d.ding = (d.ding == false) and true or false
		P("a quiet ding on each Fishing level " .. (d.ding and "on" or "off") .. "."); return
	end
	if m == "banners" then
		local d = DB(); d.banners = (d.banners == false) and true or false
		P("level banners " .. (d.banners and "on" or "off") .. "."); return
	end
	local arg = m:match("^big%s*(.*)$")
	if not arg then if prev then prev(msg) end return end
	local b = DB().big
	if arg == "" then b.off = not b.off or nil; P("big Fishing level " .. (b.off and "off" or "on") .. ".")
	elseif arg == "always" then b.always = not b.always or nil; P("big Fishing level shows " .. (b.always and "all the time." or "only with a fishing pole on."))
	elseif arg == "lock" then b.locked = not b.locked or nil; P("big Fishing level " .. (b.locked and "locked." or "unlocked - drag it."))
	elseif arg == "reset" then b.pos = nil; P("big Fishing level back to its spot.")
	elseif arg == "test" then local r, mx = Skill(); Milestone(math.floor((r or 150) / 10) * 10, mx); return
	elseif tonumber(arg) then b.size = math.max(40, math.min(200, tonumber(arg))); P("big Fishing level size " .. b.size .. ".")
	else P("/pfish big [always | lock | reset | test | size 40-200], /pfish banners"); return end
	Style(); Update()
end
