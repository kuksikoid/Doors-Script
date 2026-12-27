local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local ProximityPromptService = game:GetService("ProximityPromptService")
local GuiService = game:GetService("GuiService")
local SoundService = game:GetService("SoundService")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")

repeat task.wait() until game:IsLoaded()

local genv: { [string]: any } = (typeof(getgenv) == "function" and getgenv()) or _G

if LocalPlayer:GetAttribute("NovaLoaded") then
	if genv.Library then
		genv.Library:Notify("Nova Hub 『 Already Loaded 』", 4)
	else
		print("Nova Hub 『 Already Loaded 』")
	end
	return
end
LocalPlayer:SetAttribute("NovaLoaded", true)

local LibraryName = "Nova Hub"
repeat task.wait() until LocalPlayer.Character

genv.ScriptLibrary = genv.ScriptLibrary or "Linoria"

local repo = genv.ScriptLibrary == "Obsidian"
and "https://raw.githubusercontent.com/mstudio45/Obsidian/main/"
or "https://raw.githubusercontent.com/mstudio45/LinoriaLib/main/"

local okLib, Library = pcall(function()
	return loadstring(game:HttpGet(repo .. "Library.lua"))()
end)
if not okLib or type(Library) ~= "table" then
	LocalPlayer:SetAttribute("NovaLoaded", nil)
	warn("[Nova Hub] Failed to load UI Library:", Library)
	return
end
task.wait()

local ThemeManager, SaveManager
pcall(function() ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))() end)
pcall(function() SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))() end)

local okESP, ESPLibrary = pcall(function()
	return loadstring(game:HttpGet("https://raw.githubusercontent.com/TheHunterSolo1/Scripts/main/ESPLibrary"))()
end)
if not okESP or type(ESPLibrary) ~= "table" then
	LocalPlayer:SetAttribute("NovaLoaded", nil)
	pcall(function() Library:Unload() end)
	warn("[Nova Hub] Failed to load ESPLibrary:", ESPLibrary)
	return
end

pcall(function()
	if typeof(ESPLibrary.SetFadeTime) == "function" then
		ESPLibrary:SetFadeTime(0)
	end
end)

if SaveManager then
	local function GetConfigPath(manager, name)
		if not manager or not manager.Folder or type(name) ~= "string" or name == "" then
			return nil
		end
		local sub = (type(manager.SubFolder) == "string" and manager.SubFolder ~= "")
		and (manager.SubFolder .. "/")
		or ""
		return manager.Folder .. "/settings/" .. sub .. name .. ".json"
	end

	local oldSave = SaveManager.Save
	SaveManager.Save = function(self, name)
		local ok, err = oldSave(self, name)
		if not ok then
			return ok, err
		end
		if Library.KeybindFrame then
			local pos = Library.KeybindFrame.Position
			local data = { pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset }
			genv.NovaHub_KeybindPos = data
			pcall(function()
				local configPath = GetConfigPath(self, name)
				if configPath and isfile and readfile and writefile and isfile(configPath) then
					local decoded = HttpService:JSONDecode(readfile(configPath))
					if type(decoded) == "table" then
						decoded.NovaHub_KeybindPos = data
						writefile(configPath, HttpService:JSONEncode(decoded))
					end
				end
			end)
		end
		return ok, err
	end

	local oldLoad = SaveManager.Load
	SaveManager.Load = function(self, name)
		local ok, err = oldLoad(self, name)
		if ok == false then
			return ok, err
		end
		pcall(function()
			if not (isfile and readfile and Library.KeybindFrame) then return end
			local data = nil
			local configPath = GetConfigPath(self, name)
			if configPath and isfile(configPath) then
				local decoded = HttpService:JSONDecode(readfile(configPath))
				if type(decoded) == "table" and type(decoded.NovaHub_KeybindPos) == "table" then
					data = decoded.NovaHub_KeybindPos
				end
			end
			if not data and self.Folder then
				local legacyPath = self.Folder .. "/settings/" .. tostring(name) .. "_keybindpos.json"
				if isfile(legacyPath) then
					local legacy = HttpService:JSONDecode(readfile(legacyPath))
					if type(legacy) == "table" then
						data = legacy
					end
				end
			end
			if type(data) == "table" and #data >= 4 then
				Library.KeybindFrame.Position = UDim2.new(
					tonumber(data[1]) or 0,
					tonumber(data[2]) or 0,
					tonumber(data[3]) or 0,
					tonumber(data[4]) or 0
				)
				genv.NovaHub_KeybindPos = data
			end
		end)
		return ok, err
	end
end

local Options = Library.Options
local Toggles = Library.Toggles
local Connections: { RBXScriptConnection } = {}
local TransientConns: { [RBXScriptConnection]: boolean } = {}

local function TrackTransientConn(inst: Instance?, con: RBXScriptConnection?): RBXScriptConnection?
	if not con then return nil end
	if inst and not inst:IsDescendantOf(game) then
		pcall(function() con:Disconnect() end)
		return con
	end
	TransientConns[con] = true
	if inst then
		local ancCon: RBXScriptConnection? = nil
		ancCon = inst.AncestryChanged:Connect(function(_, parent)
			if not parent then
				TransientConns[con] = nil
				pcall(function() con:Disconnect() end)
				if ancCon then
					TransientConns[ancCon] = nil
					pcall(function() ancCon:Disconnect() end)
					ancCon = nil
				end
			end
		end)
		if ancCon then
			TransientConns[ancCon] = true
		end
	end
	return con
end

local function DisconnectAllTransientConns()
	for con in pairs(TransientConns) do
		pcall(function() con:Disconnect() end)
	end
	table.clear(TransientConns)
end

local Window = Library:CreateWindow({
	Title = LibraryName,
	Center = true,
	ToggleKeybind = Enum.KeyCode.RightControl,
	AutoShow = true,
	NotifySide = "Right",
	ShowCustomCursor = false,
})

if Library.KeybindFrame then
	if type(genv.NovaHub_KeybindPos) == "table" and #genv.NovaHub_KeybindPos >= 4 then
		local p = genv.NovaHub_KeybindPos
		Library.KeybindFrame.Position = UDim2.new(
			tonumber(p[1]) or 0,
			tonumber(p[2]) or 0,
			tonumber(p[3]) or 0,
			tonumber(p[4]) or 0
		)
	end
	table.insert(Connections, Library.KeybindFrame:GetPropertyChangedSignal("Position"):Connect(function()
		local pos = Library.KeybindFrame.Position
		genv.NovaHub_KeybindPos = { pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset }
	end))
end

local PlaySound = true
local function Notify(txt, duration)
	Library:Notify(txt, duration)
	if PlaySound then
		local Sound = Instance.new("Sound")
		Sound.SoundId = "rbxassetid://101511361468852"
		Sound.PlaybackSpeed = 0.77
		Sound.Volume = 2
		Sound.Parent = SoundService
		Sound:Play()
		Debris:AddItem(Sound, 3)
	end
end

local function AddESP(part, txt, color)
	ESPLibrary:AddESP({
		Object = part,
		Text = txt,
		Color = color,
	})
end

local function GetLibraryCode()
	local gameData = ReplicatedStorage:FindFirstChild("GameData")
	local floorVal = gameData and gameData:FindFirstChild("Floor")
	local CodeLength = (floorVal and floorVal:IsA("StringValue") and floorVal.Value == "Fools") and 10 or 5
	local Slot = table.create(CodeLength, "_")
	local Paper: Instance? = nil
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local bp = plr:FindFirstChildOfClass("Backpack")
		Paper = (char and (char:FindFirstChild("LibraryHintPaper") or char:FindFirstChild("LibraryHintPaperHard")))
		or (bp and (bp:FindFirstChild("LibraryHintPaper") or bp:FindFirstChild("LibraryHintPaperHard")))
		if Paper then break end
	end
	local paperUI = Paper and Paper:FindFirstChild("UI")
	if not paperUI then
		return table.concat(Slot)
	end
	local permUI = LocalPlayer:FindFirstChild("PlayerGui") and LocalPlayer.PlayerGui:FindFirstChild("PermUI")
	local hintsFolder = permUI and permUI:FindFirstChild("Hints")
	if not hintsFolder then
		return table.concat(Slot)
	end
	local Hints = hintsFolder:GetChildren()
	for _, i in ipairs(paperUI:GetChildren()) do
		if i:IsA("ImageLabel") and i.Name ~= "Image" then
			local Pos = tonumber(i.Name)
			if Pos and Slot[Pos] then
				for _, v in ipairs(Hints) do
					if v.Name == "Icon" and v:IsA("ImageLabel") and v.ImageRectOffset.X == i.ImageRectOffset.X then
						local Label = v:FindFirstChild("TextLabel")
						if Label and Label:IsA("TextLabel") then
							Slot[Pos] = Label.Text
						end
						break
					end
				end
			end
		end
	end
	return table.concat(Slot)
end

if workspace:FindFirstChild("Lobby") then
	local Tabs = {
		Main = Window:AddTab("Game", "star"),
		Settings = Window:AddTab("Settings", "settings"),
	}

	local ModifiersMod, AccessibleFloors, FloorAppearances, ReplicaDataModule
	pcall(function()
		local m = ReplicatedStorage:FindFirstChild("Modifiers")
		if m and m:IsA("ModuleScript") then ModifiersMod = require(m) end
	end)
	pcall(function()
		local ms = ReplicatedStorage:FindFirstChild("ModulesShared")
		local af = ms and ms:FindFirstChild("AccessibleFloors")
		if af and af:IsA("ModuleScript") then AccessibleFloors = require(af) end
		local fa = ms and ms:FindFirstChild("FloorAppearances")
		if fa and fa:IsA("ModuleScript") then FloorAppearances = require(fa) end
	end)
	pcall(function()
		local rd = ReplicatedStorage:FindFirstChild("ReplicaDataModule")
		if rd and rd:IsA("ModuleScript") then ReplicaDataModule = require(rd) end
	end)

	local function SetLabelText(lbl, text)
		if not lbl then return end
		if typeof(lbl.SetText) == "function" then
			pcall(lbl.SetText, lbl, text)
		elseif lbl.TextLabel then
			lbl.TextLabel.Text = text
		end
	end

	local function HasAchievement(achId)
		if not achId then return true end
		local data = ReplicaDataModule and ReplicaDataModule.data
		local list = data and data.Achievements
		if type(list) ~= "table" then return true end
		return table.find(list, achId) ~= nil
	end

	local FloorEntriesById: { [string]: any } = {}
	local function UpsertFloor(id, data)
		if type(id) ~= "string" or id == "" or id == "Ripple" then return end
		local existing = FloorEntriesById[id] or { id = id }
		if type(data) == "table" then
			if data.Title then existing.title = tostring(data.Title) end
			if data.Sort ~= nil then
				local parsedSort = tonumber(data.Sort)
				if parsedSort then existing.sort = parsedSort end
			end
			if data.Moddable ~= nil then existing.moddable = (data.Moddable == true) end
			if data.CanUseAdmin ~= nil then existing.canUseAdmin = (data.CanUseAdmin == true) end
			if data.IsVision ~= nil then existing.isVision = (data.IsVision == true) end
			if data.StardustCost ~= nil then existing.stardustCost = tonumber(data.StardustCost) or 0 end
			if data.Skippable ~= nil then existing.skippable = (data.Skippable == true) end
			if data.Requires ~= nil then existing.requires = data.Requires end
			if data.DefaultCMode ~= nil then existing.defaultCMode = (data.DefaultCMode == true) end
		end
		existing.title = existing.title or id
		existing.sort = existing.sort or 500
		FloorEntriesById[id] = existing
	end

	if type(AccessibleFloors) == "table" then
		for id, info in pairs(AccessibleFloors) do
			UpsertFloor(id, info)
		end
	else
		UpsertFloor("Hotel", { Title = "The Hotel", Sort = 2, Moddable = true, CanUseAdmin = true })
		UpsertFloor("Mines", { Title = "The Mines", Sort = 3, Moddable = true, CanUseAdmin = true, Skippable = true })
		UpsertFloor("Archives", { Title = "The Archives", Sort = 4, Moddable = false, CanUseAdmin = true })
		UpsertFloor("Garden", { Title = "The Outdoors", Sort = 5, Moddable = false, CanUseAdmin = true })
		UpsertFloor("Backdoor", { Title = "The Backdoor", Sort = 6, Moddable = false, CanUseAdmin = true })
		UpsertFloor("Stairwell", { Title = "The Stairwell", Sort = 6, Moddable = false, CanUseAdmin = true })
		UpsertFloor("Party", { Title = "BATTLE MODE", Sort = 7, Moddable = false, CanUseAdmin = false, IsVision = true })
		UpsertFloor("Fools26", { Title = "RUSH MODE", Sort = 298, Moddable = false, CanUseAdmin = false })
	end

	if type(FloorAppearances) == "table" then
		for id, info in pairs(FloorAppearances) do
			UpsertFloor(id, info)
		end
	else
		UpsertFloor("BeforePlus", { Title = "The Hotel (Hotel-)", Sort = 400, IsVision = true })
		UpsertFloor("Rooms", { Title = "The Rooms (2023-2026)", Sort = 401, IsVision = true, CanUseAdmin = true })
		UpsertFloor("Retro", { Title = "April Fools 2024 'Retro Mode'", Sort = 402, IsVision = true })
		UpsertFloor("Fools", { Title = "Super Hard Mode (April Fools 2023)", Sort = 403, IsVision = true })
		UpsertFloor("Halloween25", { Title = "TRICK OR TREAT 2025", Sort = 404, IsVision = true })
	end

	UpsertFloor("Daily", { Title = "Daily Run", Sort = 100, IsVision = true })
	UpsertFloor("Curated", { Title = "Chaos / Stream", Sort = 101, IsVision = true })

	pcall(function()
		for _, tagged in ipairs(CollectionService:GetTagged("CreateElevatorOnTouch")) do
			local p = tagged.Parent
			local dest = p and p:GetAttribute("CreateDestination")
			if type(dest) == "string" and dest ~= "" then
				UpsertFloor(dest, {
					Title = dest,
					Sort = 350,
					DefaultCMode = p:GetAttribute("cmode") ~= nil,
				})
			end
		end
		local lobbyModel = workspace:FindFirstChild("Lobby")
		local elevs = lobbyModel and lobbyModel:FindFirstChild("LobbyElevators")
		if elevs then
			for _, child in ipairs(elevs:GetChildren()) do
				local dest = child:GetAttribute("Destination")
				if type(dest) == "string" and dest ~= "" and not FloorEntriesById[dest] then
					UpsertFloor(dest, { Title = dest, Sort = 360 })
				end
			end
		end
	end)

	local FloorLabels = {}
	local LabelToFloorId = {}
	local IdToFloorLabel = {}
	local function RebuildFloorList()
		table.clear(FloorLabels)
		table.clear(LabelToFloorId)
		table.clear(IdToFloorLabel)
		local sorted = {}
		for _, entry in pairs(FloorEntriesById) do
			table.insert(sorted, entry)
		end
		table.sort(sorted, function(a, b)
			if a.sort ~= b.sort then return a.sort < b.sort end
			return a.id < b.id
		end)
		for _, entry in ipairs(sorted) do
			local label = string.format("%s [%s]", entry.title, entry.id)
			table.insert(FloorLabels, label)
			LabelToFloorId[label] = entry.id
			IdToFloorLabel[entry.id] = label
		end
	end
	RebuildFloorList()

	local function GetSelectedDestination()
		local custom = Options.LobbyCustomDest and Options.LobbyCustomDest.Value or ""
		custom = string.gsub(custom, "^%s*(.-)%s*$", "%1")
		if custom ~= "" then
			return custom
		end
		local selectedLabel = Options.LobbyDestination and Options.LobbyDestination.Value
		if selectedLabel and LabelToFloorId[selectedLabel] then
			return LabelToFloorId[selectedLabel]
		end
		return (selectedLabel and string.match(selectedLabel, "%[(.-)%]$")) or "Hotel"
	end

	local ModCatalog = {}
	local ModById = {}
	local CategorySort = {}
	local CategoryValues = { "All" }
	if type(ModifiersMod) == "table" and type(ModifiersMod.categories) == "table" then
		local catList = {}
		for catName, catInfo in pairs(ModifiersMod.categories) do
			local s = tonumber(catInfo and catInfo.sort) or 99
			CategorySort[catName] = s
			table.insert(catList, { name = catName, sort = s })
		end
		table.sort(catList, function(a, b)
			if a.sort ~= b.sort then return a.sort < b.sort end
			return a.name < b.name
		end)
		for _, cat in ipairs(catList) do
			table.insert(CategoryValues, cat.name)
		end
	else
		CategoryValues = { "All", "Normal", "Entity", "Player", "Random", "Highlight", "Challenge" }
	end

	local function GetModInfoSafe(rawMod)
		if type(rawMod) == "table" and typeof(rawMod.GetInfo) == "function" then
			local ok, info = pcall(rawMod.GetInfo, rawMod)
			if ok and type(info) == "table" then
				return info
			end
		end
		return rawMod
	end

	if type(ModifiersMod) == "table" and type(ModifiersMod.mods) == "table" then
		for id, rawMod in pairs(ModifiersMod.mods) do
			local info = GetModInfoSafe(rawMod)
			if type(info) == "table" then
				local modId = info.Name or id
				if not info.Invisible then
					local bonus = tonumber(info.Bonus) or 0
					local cat = tostring(info.Category or "Normal")
					local label = string.format("%s (%s%d%%) [%s]", tostring(info.Title or modId), bonus >= 0 and "+" or "", bonus, modId)
					local item = {
						id = modId,
						title = tostring(info.Title or modId),
						desc = tostring(info.Desc or ""),
						category = cat,
						bonus = bonus,
						sort = tonumber(info.Sort) or 999,
						catSort = CategorySort[cat] or 99,
						merge = info.Merge,
						solo = info.Solo == true,
						compatible = info.Compatible,
						unlock = info.Unlock,
						maintenance = info.Maintenance == true,
						penalties = type(info.Penalties) == "table" and info.Penalties or {},
						label = label,
					}
					table.insert(ModCatalog, item)
					ModById[modId] = item
				end
			end
		end
		table.sort(ModCatalog, function(a, b)
			if a.catSort ~= b.catSort then return a.catSort < b.catSort end
			if a.sort ~= b.sort then return a.sort < b.sort end
			return a.id < b.id
		end)
	end

	local SelectedMods: { [string]: boolean? } = {}
	local ExtraImportedSettings: { [string]: any } = {}
	local isSyncingMods = false
	local isSyncingSpecial = false
	local CustomModsDropdownCleanup: (() -> ())? = nil

	local SetupBox = Tabs.Main:AddLeftGroupbox("Elevator Setup")
	local ActiveBox = Tabs.Main:AddLeftGroupbox("Active Elevator")
	local ModBox = Tabs.Main:AddRightGroupbox("Modifiers")
	local SettingsBox = Tabs.Main:AddRightGroupbox("Mode & Mod Settings")

	local SummaryLabel
	local ActiveElevLabel
	local OpenElevatorMap: { [string]: Instance } = {}

	local function BuildFinalModsAndSettings()
		local dest = GetSelectedDestination()
		local modsOut = {}
		local seen = {}

		for _, item in ipairs(ModCatalog) do
			if SelectedMods[item.id] and not seen[item.id] then
				seen[item.id] = true
				table.insert(modsOut, item.id)
			end
		end
		for id, enabled in pairs(SelectedMods) do
			if enabled and not seen[id] then
				seen[id] = true
				table.insert(modsOut, id)
			end
		end

		if Toggles.LobbyUseSeed and Toggles.LobbyUseSeed.Value and not seen["CustomSeed"] then
			seen["CustomSeed"] = true
			table.insert(modsOut, "CustomSeed")
		end
		if Toggles.LobbyUseStreamer and Toggles.LobbyUseStreamer.Value and not seen["StreamerMode"] then
			seen["StreamerMode"] = true
			table.insert(modsOut, "StreamerMode")
		end
		if Toggles.LobbyAdminPanel and Toggles.LobbyAdminPanel.Value and not seen["AdminPanel"] then
			seen["AdminPanel"] = true
			table.insert(modsOut, "AdminPanel")
		end

		local settingsOut: { [string]: any } = {}
		for k, v in pairs(ExtraImportedSettings) do
			settingsOut[k] = v
		end

		local seedText = Options.LobbySeed and Options.LobbySeed.Value or ""
		local ytText = Options.LobbyYoutube and Options.LobbyYoutube.Value or ""
		local twText = Options.LobbyTwitch and Options.LobbyTwitch.Value or ""

		if seen["CustomSeed"] or seedText ~= "" then
			settingsOut.seed = seedText
		end
		if seen["StreamerMode"] or dest == "Curated" or ytText ~= "" or twText ~= "" then
			settingsOut.youtube = ytText
			settingsOut.twitch = twText
		end
		if Toggles.LobbyCMode and Toggles.LobbyCMode.Value then
			settingsOut.cMode = "true"
		end

		return dest, modsOut, settingsOut
	end

	local function UpdateLobbySummary()
		local dest, modsOut, settingsOut = BuildFinalModsAndSettings()
		local floorEntry = FloorEntriesById[dest]
		local maxPlayers = math.clamp(math.floor((Options.LobbyMaxPlayers and Options.LobbyMaxPlayers.Value) or 1), 1, 50)
		local friendsOnly = Toggles.LobbyFriendsOnly and Toggles.LobbyFriendsOnly.Value or false

		local knobPct, heatPct = 0, 0
		if #modsOut > 0 and type(ModifiersMod) == "table" and typeof(ModifiersMod.getPercs) == "function" then
			local ok, k, h = pcall(ModifiersMod.getPercs, modsOut)
			if ok then
				knobPct = tonumber(k) or 0
				heatPct = tonumber(h) or 0
			end
		end

		local flags = {}
		if floorEntry and floorEntry.moddable then
			table.insert(flags, "Moddable")
		elseif floorEntry then
			table.insert(flags, "NoMods(Normal)")
		end
		if floorEntry and floorEntry.stardustCost and floorEntry.stardustCost > 0 then
			table.insert(flags, "Cost:" .. tostring(floorEntry.stardustCost) .. "SD")
		end
		if maxPlayers >= 9 then
			table.insert(flags, "9+ NoProgress")
		elseif maxPlayers > 4 then
			table.insert(flags, "5-8 NotRec")
		end
		if settingsOut.seed and settingsOut.seed ~= "" then
			table.insert(flags, "Seed")
		end
		if settingsOut.youtube or settingsOut.twitch then
			table.insert(flags, "Stream")
		end
		if settingsOut.cMode then
			table.insert(flags, "cMode")
		end
		if next(ExtraImportedSettings) ~= nil then
			table.insert(flags, "ExtraSettings")
		end

		local modSummary = string.format("%d mods (%s%d%%", #modsOut, knobPct >= 0 and "+" or "", knobPct)
		if heatPct ~= knobPct and heatPct >= 0 then
			modSummary ..= string.format(", Heat %d%%", heatPct)
		end
		modSummary ..= ")"

		local line = string.format(
			"Dest: %s | Max: %d | Friends: %s\n%s\n%s",
			dest,
			maxPlayers,
			tostring(friendsOnly),
			modSummary,
			#flags > 0 and table.concat(flags, ", ") or "Standard"
		)
		SetLabelText(SummaryLabel, line)
	end

	local function SyncSpecialModToggles()
		isSyncingSpecial = true
		pcall(function()
			if Toggles.LobbyUseSeed then
				local wantSeed = SelectedMods["CustomSeed"] == true
				if Toggles.LobbyUseSeed.Value ~= wantSeed then
					Toggles.LobbyUseSeed:SetValue(wantSeed)
				end
			end
			if Toggles.LobbyUseStreamer then
				local wantStream = SelectedMods["StreamerMode"] == true
				if Toggles.LobbyUseStreamer.Value ~= wantStream then
					Toggles.LobbyUseStreamer:SetValue(wantStream)
				end
			end
		end)
		isSyncingSpecial = false
	end

	local function ApplyExclusiveModRules(addedIds)
		local changed = false
		if not (Toggles.LobbyRespectMerge and Toggles.LobbyRespectMerge.Value) then
			return false
		end
		for _, addedId in ipairs(addedIds) do
			local addedItem = ModById[addedId]
			if addedItem then
				if addedItem.solo then
					for otherId in pairs(SelectedMods) do
						if otherId ~= addedId then
							SelectedMods[otherId] = nil
							changed = true
						end
					end
				else
					for otherId in pairs(SelectedMods) do
						if otherId ~= addedId then
							local otherItem = ModById[otherId]
							if otherItem and (otherItem.solo or (addedItem.merge and otherItem.merge == addedItem.merge)) then
								SelectedMods[otherId] = nil
								changed = true
							end
						end
					end
				end
			end
		end
		return changed
	end

	local function IsModVisibleForFilters(item, queryLower)
		local catFilter = Options.LobbyModCategory and Options.LobbyModCategory.Value or "All"
		local onlyAvail = Toggles.LobbyOnlyAvailableMods and Toggles.LobbyOnlyAvailableMods.Value or false
		local dest = GetSelectedDestination()

		local passCat = (catFilter == "All") or (item.category == catFilter)
		if not passCat then return false end

		if queryLower and queryLower ~= "" then
			local match = (string.find(string.lower(item.title), queryLower, 1, true) ~= nil)
			or (string.find(string.lower(item.id), queryLower, 1, true) ~= nil)
			or (string.find(string.lower(item.desc), queryLower, 1, true) ~= nil)
			if not match then return false end
		end

		if onlyAvail then
			if item.maintenance then
				return false
			elseif item.unlock and not HasAchievement(item.unlock) then
				return false
			elseif type(item.compatible) == "table" and not table.find(item.compatible, dest) then
				return false
			end
		end
		return true
	end

	SetupBox:AddDropdown("LobbyDestination", {
		Values = FloorLabels,
		Default = 1,
		Multi = false,
		Text = "Destination",
		Tooltip = "Floor or Vision mode for CreateElevator",
		Callback = function()
			if Options.LobbyModsDropdown and Options.LobbyModsDropdown.RefreshFilters then
				Options.LobbyModsDropdown:RefreshFilters()
			end
			UpdateLobbySummary()
		end,
	})

	SetupBox:AddInput("LobbyCustomDest", {
		Default = "",
		Numeric = false,
		Finished = false,
		Text = "Custom Destination ID",
		Placeholder = "Optional raw ID (overrides dropdown)",
		Callback = function()
			if Options.LobbyModsDropdown and Options.LobbyModsDropdown.RefreshFilters then
				Options.LobbyModsDropdown:RefreshFilters()
			end
			UpdateLobbySummary()
		end,
	})

	SetupBox:AddSlider("LobbyMaxPlayers", {
		Text = "Max Players",
		Default = 1,
		Min = 1,
		Max = 50,
		Rounding = 0,
		Compact = false,
		Tooltip = "1-4 recommended; 9+ disables progression/achievements",
		Callback = function()
			UpdateLobbySummary()
		end,
	})

	SetupBox:AddToggle("LobbyFriendsOnly", {
		Text = "Friends Only",
		Default = false,
		Callback = function()
			UpdateLobbySummary()
		end,
	})

	SetupBox:AddDivider()
	SummaryLabel = SetupBox:AddLabel("Loading...", true)

	SetupBox:AddButton({
		Text = "Create Elevator",
		Tooltip = "Send CreateElevator with all configured options",
		Func = function()
			local remotes = ReplicatedStorage:FindFirstChild("RemotesFolder")
			local ev = remotes and remotes:FindFirstChild("CreateElevator")
			if not ev or not ev:IsA("RemoteEvent") then
				Notify("CreateElevator remote not found", 3)
				return
			end
			local dest, modsOut, settingsOut = BuildFinalModsAndSettings()
			local maxPlayers = tostring(math.clamp(math.floor((Options.LobbyMaxPlayers and Options.LobbyMaxPlayers.Value) or 1), 1, 50))
			local friendsOnly = (Toggles.LobbyFriendsOnly and Toggles.LobbyFriendsOnly.Value) == true
			ev:FireServer({
				Mods = modsOut,
				Settings = settingsOut,
				Destination = dest,
				FriendsOnly = friendsOnly,
				MaxPlayers = maxPlayers,
			})
			Notify(string.format("CreateElevator -> %s (Max %s, %d mods)", dest, maxPlayers, #modsOut), 3)
		end,
	}):AddButton({
		Text = "Import From Game UI",
		Tooltip = "Arms 1-shot capture: next PLAY click in DOORS UI imports payload & new Settings keys",
		Func = function()
			local HookMeta = hookmetamethod
			local CheckCaller = checkcaller
			if typeof(HookMeta) ~= "function" or typeof(getnamecallmethod) ~= "function" or typeof(CheckCaller) ~= "function" then
				Notify("Executor lacks hookmetamethod for auto-import", 3)
				return
			end
			if not genv.NovaLobbyOneShot then
				genv.NovaLobbyOneShot = { Armed = false, Handler = nil, Installed = false }
			end
			local cap = genv.NovaLobbyOneShot
			cap.Handler = function(payload)
				if Library.Unloaded or type(payload) ~= "table" then return end
				task.defer(function()
					if Library.Unloaded then return end
					local dest = payload.Destination
					if type(dest) == "string" and dest ~= "" then
						if IdToFloorLabel[dest] and Options.LobbyDestination then
							Options.LobbyDestination:SetValue(IdToFloorLabel[dest])
							if Options.LobbyCustomDest then Options.LobbyCustomDest:SetValue("") end
						else
							UpsertFloor(dest, { Title = dest, Sort = 390 })
							RebuildFloorList()
							if Options.LobbyDestination then
								Options.LobbyDestination:SetValues(FloorLabels)
								Options.LobbyDestination:SetValue(IdToFloorLabel[dest])
							end
							if Options.LobbyCustomDest then Options.LobbyCustomDest:SetValue("") end
						end
					end

					local mp = tonumber(payload.MaxPlayers)
					if mp and Options.LobbyMaxPlayers then
						Options.LobbyMaxPlayers:SetValue(math.clamp(math.floor(mp), 1, 50))
					end
					if Toggles.LobbyFriendsOnly then
						Toggles.LobbyFriendsOnly:SetValue(payload.FriendsOnly == true)
					end

					table.clear(SelectedMods)
					local hasAdmin = false
					if type(payload.Mods) == "table" then
						for _, mId in ipairs(payload.Mods) do
							if mId == "AdminPanel" then
								hasAdmin = true
							elseif type(mId) == "string" then
								SelectedMods[mId] = true
							end
						end
					end
					if Toggles.LobbyAdminPanel then
						Toggles.LobbyAdminPanel:SetValue(hasAdmin)
					end

					table.clear(ExtraImportedSettings)
					if type(payload.Settings) == "table" then
						if Options.LobbySeed then Options.LobbySeed:SetValue(tostring(payload.Settings.seed or "")) end
						if Options.LobbyYoutube then Options.LobbyYoutube:SetValue(tostring(payload.Settings.youtube or "")) end
						if Options.LobbyTwitch then Options.LobbyTwitch:SetValue(tostring(payload.Settings.twitch or "")) end
						if Toggles.LobbyCMode then Toggles.LobbyCMode:SetValue(payload.Settings.cMode == "true" or payload.Settings.cMode == true) end
						for sk, sv in pairs(payload.Settings) do
							if sk ~= "seed" and sk ~= "youtube" and sk ~= "twitch" and sk ~= "cMode" then
								ExtraImportedSettings[sk] = sv
								warn("[NovaHub Lobby] Imported new Settings key:", sk, sv)
							end
						end
					end

					SyncSpecialModToggles()
					if Options.LobbyModsDropdown and Options.LobbyModsDropdown.SyncFromSelected then
						Options.LobbyModsDropdown:SyncFromSelected()
					end
					UpdateLobbySummary()
					Notify("Imported elevator config from DOORS UI!", 4)
				end)
			end
			if not cap.Installed then
				local wrap = (typeof(newcclosure) == "function") and newcclosure or function(f) return f end
				local OldNC
				OldNC = HookMeta(game, "__namecall", wrap(function(Self, ...)
					if cap.Armed and not CheckCaller() then
						local method = getnamecallmethod()
						if method == "FireServer" and typeof(Self) == "Instance" and Self.Name == "CreateElevator" then
							cap.Armed = false
							local arg1 = ...
							if type(cap.Handler) == "function" then
								pcall(cap.Handler, arg1)
							end
						end
					end
					return OldNC(Self, ...)
				end))
				cap.Installed = true
			end
			cap.Armed = true
			Notify("Armed: open game PLAY menu & create an elevator once to import", 5)
		end,
	})

	ActiveElevLabel = ActiveBox:AddLabel("Status: Not in an elevator", true)

	local function UpdateActiveElevatorStatus()
		local char = LocalPlayer.Character
		local elevId = char and char:GetAttribute("InGameElevator")
		if elevId == nil then
			SetLabelText(ActiveElevLabel, "Status: Not in an elevator")
			return
		end
		if elevId == 999 then
			SetLabelText(ActiveElevLabel, "Status: Teleporting into run...")
			return
		end
		local lobby = workspace:FindFirstChild("Lobby")
		local elevs = lobby and lobby:FindFirstChild("LobbyElevators")
		local matched: Instance? = nil
		if elevs then
			for _, child in ipairs(elevs:GetChildren()) do
				if child:GetAttribute("ID") == elevId then
					matched = child
					break
				end
			end
		end
		if not matched then
			SetLabelText(ActiveElevLabel, "Status: In Elevator #" .. tostring(elevId))
			return
		end
		local dest = tostring(matched:GetAttribute("Destination") or "?")
		local host = tostring(matched:GetAttribute("Host") or "Lobby")
		local maxP = tostring(matched:GetAttribute("Max") or "?")
		local stateStr = matched:GetAttribute("PauseTimer") and "Paused" or "Timer Running"
		local modsFolder = matched:FindFirstChild("Modifiers")
		local modCount = modsFolder and #modsFolder:GetChildren() or 0
		SetLabelText(
			ActiveElevLabel,
			string.format("Elevator #%s | %s | Host: %s\nMax: %s | %s | Mods: %d", tostring(elevId), dest, host, maxP, stateStr, modCount)
		)
	end

	local function RefreshOpenElevators()
		table.clear(OpenElevatorMap)
		local values = {}
		local lobby = workspace:FindFirstChild("Lobby")
		local elevs = lobby and lobby:FindFirstChild("LobbyElevators")
		if elevs then
			for _, child in ipairs(elevs:GetChildren()) do
				if child:IsA("Model") and (child:GetAttribute("Active") or child:GetAttribute("PlayerMade")) then
					local id = tostring(child:GetAttribute("ID") or "?")
					local dest = tostring(child:GetAttribute("Destination") or "?")
					local host = tostring(child:GetAttribute("Host") or child:GetAttribute("Username") or child.Name)
					local maxP = tostring(child:GetAttribute("Max") or "?")
					local flags = {}
					if child:GetAttribute("FriendsOnly") then table.insert(flags, "F") end
					if child:GetAttribute("Battle") then table.insert(flags, "B") end
					if child:GetAttribute("Full") then table.insert(flags, "FULL") end
					local suffix = #flags > 0 and (" [" .. table.concat(flags, ",") .. "]") or ""
					local label = string.format("#%s %s | %s (Max %s)%s", id, dest, host, maxP, suffix)
					table.insert(values, label)
					OpenElevatorMap[label] = child
				end
			end
		end
		if #values == 0 then
			values = { "(No open elevators)" }
		end
		if Options.OpenElevatorsList then
			Options.OpenElevatorsList:SetValues(values)
			Options.OpenElevatorsList:SetValue(values[1])
		end
	end

	ActiveBox:AddButton({
		Text = "Start / Ready",
		Func = function()
			local remotes = ReplicatedStorage:FindFirstChild("RemotesFolder")
			local ev = remotes and remotes:FindFirstChild("ElevatorStart")
			if ev and ev:IsA("RemoteEvent") then ev:FireServer(true) end
		end,
	}):AddButton({
		Text = "Pause / Unready",
		Func = function()
			local remotes = ReplicatedStorage:FindFirstChild("RemotesFolder")
			local ev = remotes and remotes:FindFirstChild("ElevatorStart")
			if ev and ev:IsA("RemoteEvent") then ev:FireServer(false) end
		end,
	})

	ActiveBox:AddButton({
		Text = "Quick Battle",
		Tooltip = "Starts Battle Mode quick queue (ElevatorStart(true, true))",
		Func = function()
			local remotes = ReplicatedStorage:FindFirstChild("RemotesFolder")
			local ev = remotes and remotes:FindFirstChild("ElevatorStart")
			if ev and ev:IsA("RemoteEvent") then ev:FireServer(true, true) end
		end,
	}):AddButton({
		Text = "Exit / Close",
		Func = function()
			local remotes = ReplicatedStorage:FindFirstChild("RemotesFolder")
			local ev = remotes and remotes:FindFirstChild("ElevatorExit")
			if ev and ev:IsA("RemoteEvent") then ev:FireServer() end
		end,
	})

	ActiveBox:AddDivider()
	ActiveBox:AddDropdown("OpenElevatorsList", {
		Values = { "(No open elevators)" },
		Default = 1,
		Multi = false,
		Text = "Open Elevators",
	})
	ActiveBox:AddButton({
		Text = "Join Selected",
		Func = function()
			local sel = Options.OpenElevatorsList and Options.OpenElevatorsList.Value
			local target = sel and OpenElevatorMap[sel]
			if not target or not target.Parent then
				Notify("Select an active elevator first", 2)
				return
			end
			local remotes = ReplicatedStorage:FindFirstChild("RemotesFolder")
			local ev = remotes and remotes:FindFirstChild("ElevatorJoin")
			if ev and ev:IsA("RemoteEvent") then ev:FireServer(target) end
		end,
	}):AddButton({
		Text = "Refresh List",
		Func = RefreshOpenElevators,
	})

	local function CreateCombinedModsDropdown()
		local useObsidianNative = (type(Library.Scheme) == "table")
		or (not ModBox.Container)
		or (typeof(Library.CreateLabel) ~= "function")
		or (typeof(Library.AddToRegistry) ~= "function")

		if useObsidianNative then
			local CurrentLabelToModId = {}
			local function SyncObsidianValues()
				if not Options.LobbyModsDropdown then return end
				isSyncingMods = true
				pcall(function()
					local values = {}
					local selectedMap = {}
					table.clear(CurrentLabelToModId)
					for _, item in ipairs(ModCatalog) do
						if IsModVisibleForFilters(item, "") then
							table.insert(values, item.label)
							CurrentLabelToModId[item.label] = item.id
							if SelectedMods[item.id] then
								selectedMap[item.label] = true
							end
						end
					end
					if #values == 0 then
						values = { "(No matching modifiers)" }
					end
					Options.LobbyModsDropdown:SetValues(values)
					Options.LobbyModsDropdown:SetValue(selectedMap)
				end)
				isSyncingMods = false
			end

			local dd = ModBox:AddDropdown("LobbyModsDropdown", {
				Values = { "(No matching modifiers)" },
				AllowNull = true,
				Multi = true,
				Searchable = true,
				MaxVisibleDropdownItems = 10,
				Text = "Modifiers (click to search)",
				Tooltip = "Expand to pick modifiers and type inside the dropdown to search",
				Callback = function(Value)
					if isSyncingMods or type(Value) ~= "table" then return end
					local addedIds = {}
					for label, modId in pairs(CurrentLabelToModId) do
						local want = Value[label] == true
						local had = SelectedMods[modId] == true
						if want and not had then
							table.insert(addedIds, modId)
						end
						SelectedMods[modId] = want and true or nil
					end
					for k, want in pairs(Value) do
						if want and not CurrentLabelToModId[k] then
							local fallbackId = type(k) == "string" and (ModById[k] and k or string.match(k, "%[(.-)%]$"))
							if fallbackId and ModById[fallbackId] then
								if not SelectedMods[fallbackId] then
									table.insert(addedIds, fallbackId)
								end
								SelectedMods[fallbackId] = true
							end
						end
					end
					if ApplyExclusiveModRules(addedIds) then
						SyncObsidianValues()
					end
					SyncSpecialModToggles()
					UpdateLobbySummary()
				end,
			})
			dd.RefreshFilters = SyncObsidianValues
			dd.SyncFromSelected = SyncObsidianValues
			SyncObsidianValues()
			return
		end

		local Container = ModBox.Container
		local HeaderLabel = Library:CreateLabel({
			Size = UDim2.new(1, 0, 0, 14),
			TextSize = 14,
			Text = "Modifiers (arrow = list, text = search)",
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 5,
			Parent = Container,
		})
		ModBox:AddBlank(2)

		local DropdownOuter = Library:Create("Frame", {
			BackgroundColor3 = Color3.new(0, 0, 0),
			BorderColor3 = Color3.new(0, 0, 0),
			Size = UDim2.new(1, -4, 0, 20),
			ZIndex = 5,
			Parent = Container,
		})
		Library:AddToRegistry(DropdownOuter, { BorderColor3 = "Black" })
		Library:OnHighlight(DropdownOuter, DropdownOuter, { BorderColor3 = "AccentColor" }, { BorderColor3 = "Black" })

		local DropdownInner = Library:Create("Frame", {
			BackgroundColor3 = Library.MainColor,
			BorderColor3 = Library.OutlineColor,
			BorderMode = Enum.BorderMode.Inset,
			Size = UDim2.new(1, 0, 1, 0),
			ZIndex = 6,
			Parent = DropdownOuter,
		})
		Library:AddToRegistry(DropdownInner, { BackgroundColor3 = "MainColor", BorderColor3 = "OutlineColor" })
		Library:Create("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212)),
			}),
			Rotation = 90,
			Parent = DropdownInner,
		})

		local LeftZone = Library:Create("Frame", {
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Position = UDim2.fromOffset(0, 0),
			Size = UDim2.new(1, -22, 1, 0),
			ZIndex = 7,
			Parent = DropdownInner,
		})

		local DisplayText = Library:CreateLabel({
			Position = UDim2.fromOffset(5, 0),
			Size = UDim2.new(1, -7, 1, 0),
			TextSize = 14,
			Text = "--",
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 7,
			Parent = LeftZone,
		})

		local LeftHit = Library:Create("TextButton", {
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = "",
			Size = UDim2.fromScale(1, 1),
			ZIndex = 8,
			Parent = LeftZone,
		})

		local SearchBox = Library:Create("TextBox", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(5, 0),
			Size = UDim2.new(1, -7, 1, 0),
			Font = Library.Font,
			PlaceholderColor3 = Color3.fromRGB(165, 165, 165),
			PlaceholderText = "Search name, ID, desc...",
			Text = "",
			ClearTextOnFocus = false,
			TextColor3 = Library.FontColor,
			TextSize = 14,
			TextStrokeTransparency = 0,
			TextXAlignment = Enum.TextXAlignment.Left,
			Visible = false,
			ZIndex = 9,
			Parent = LeftZone,
		})
		Library:ApplyTextStroke(SearchBox)
		Library:AddToRegistry(SearchBox, { TextColor3 = "FontColor" })

		local ArrowZone = Library:Create("TextButton", {
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = "",
			Position = UDim2.new(1, -22, 0, 0),
			Size = UDim2.new(0, 22, 1, 0),
			ZIndex = 8,
			Parent = DropdownInner,
		})
		local ArrowSep = Library:Create("Frame", {
			BackgroundColor3 = Library.OutlineColor,
			BorderSizePixel = 0,
			Position = UDim2.new(0, 0, 0, 2),
			Size = UDim2.new(0, 1, 1, -4),
			ZIndex = 8,
			Parent = ArrowZone,
		})
		Library:AddToRegistry(ArrowSep, { BackgroundColor3 = "OutlineColor" })

		local arrowAsset = "rbxassetid://6282522798"
		if Library.ImageManager and typeof(Library.ImageManager.GetAsset) == "function" then
			local okImg, img = pcall(Library.ImageManager.GetAsset, "DropdownArrow")
			if okImg and img then arrowAsset = img end
		end
		local DropdownArrow = Library:Create("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Position = UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.new(0, 12, 0, 12),
			Image = arrowAsset,
			ZIndex = 8,
			Parent = ArrowZone,
		})

		ModBox:AddBlank(5)
		ModBox:Resize()

		local ListOuter = Library:Create("Frame", {
			BackgroundColor3 = Color3.new(0, 0, 0),
			BorderColor3 = Color3.new(0, 0, 0),
			ZIndex = 20,
			Visible = false,
			Parent = Library.ScreenGui,
		})
		Library:AddToRegistry(ListOuter, { BorderColor3 = "Black" })

		local ListInner = Library:Create("Frame", {
			BackgroundColor3 = Library.MainColor,
			BorderColor3 = Library.OutlineColor,
			BorderMode = Enum.BorderMode.Inset,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 21,
			Parent = ListOuter,
		})
		Library:AddToRegistry(ListInner, { BackgroundColor3 = "MainColor", BorderColor3 = "OutlineColor" })

		local Scrolling = Library:Create("ScrollingFrame", {
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			CanvasSize = UDim2.fromOffset(0, 0),
			Size = UDim2.fromScale(1, 1),
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = Library.AccentColor,
			TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
			BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
			ZIndex = 21,
			Parent = ListInner,
		})
		Library:AddToRegistry(Scrolling, { ScrollBarImageColor3 = "AccentColor" })

		Library:Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = Scrolling,
		})

		local NoMatchRow = Library:Create("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 20),
			LayoutOrder = 999999,
			Visible = false,
			ZIndex = 22,
			Parent = Scrolling,
		})
		Library:CreateLabel({
			Position = UDim2.fromOffset(6, 0),
			Size = UDim2.new(1, -10, 1, 0),
			TextSize = 13,
			Text = "No matching modifiers",
			TextColor3 = Color3.fromRGB(160, 160, 160),
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 22,
			Parent = NoMatchRow,
		})

		local RowHeight = math.max(16, NoMatchRow.Size.Y.Offset)
		local RowEntries = {}
		local isOpen = false
		local LabelToModId = {}
		local AllValues = {}

		local DropdownObj: { [string]: any } = {
			Values = AllValues,
			Value = {},
			Multi = true,
			Type = "Dropdown",
			Callback = function() end,
			Changed = nil,
		}

		local function UpdateListPosAndSize(visibleCount)
			local absPos = DropdownOuter.AbsolutePosition
			local absSize = DropdownOuter.AbsoluteSize
			ListOuter.Position = UDim2.fromOffset(absPos.X, absPos.Y + absSize.Y + 1)
			local rowsToShow = math.max(1, math.min(visibleCount, 10))
			ListOuter.Size = UDim2.fromOffset(math.max(absSize.X, 120), rowsToShow * RowHeight + 2)
			Scrolling.CanvasSize = UDim2.fromOffset(0, math.max(1, visibleCount) * RowHeight + 2)
		end

		local visibleCountCache = 0
		local function ApplyFilter()
			local query = string.lower(SearchBox.Text or "")
			local vis = 0
			for _, row in ipairs(RowEntries) do
				local ok = IsModVisibleForFilters(row.item, query)
				row.frame.Visible = ok
				if ok then
					vis += 1
				end
			end
			NoMatchRow.Visible = (vis == 0)
			visibleCountCache = vis
			Scrolling.CanvasPosition = Vector2.zero
			UpdateListPosAndSize(vis)
		end

		local function UpdateRowVisuals()
			for _, row in ipairs(RowEntries) do
				local sel = SelectedMods[row.item.id] == true
				row.selected = sel
				local colorKey = sel and "AccentColor" or "FontColor"
				row.label.TextColor3 = Library[colorKey]
				if Library.RegistryMap and Library.RegistryMap[row.label] then
					Library.RegistryMap[row.label].Properties.TextColor3 = colorKey
				end
				row.check.Text = sel and "[x]" or "[ ]"
				row.check.TextColor3 = Library[colorKey]
				if Library.RegistryMap and Library.RegistryMap[row.check] then
					Library.RegistryMap[row.check].Properties.TextColor3 = colorKey
				end
			end
		end

		local function RebuildValueMap()
			local map = {}
			local count = 0
			local firstTitle = nil
			local bonusSum = 0
			for _, item in ipairs(ModCatalog) do
				if SelectedMods[item.id] then
					map[item.label] = true
					count += 1
					if not firstTitle then firstTitle = item.title end
					bonusSum += item.bonus
				end
			end
			DropdownObj.Value = map
			if count == 0 then
				DisplayText.Text = "--"
			elseif count == 1 then
				DisplayText.Text = string.format("%s (%s%d%%)", firstTitle or "1 mod", bonusSum >= 0 and "+" or "", bonusSum)
			else
				DisplayText.Text = string.format("%d mods (%s%d%%)", count, bonusSum >= 0 and "+" or "", bonusSum)
			end
			HeaderLabel.Text = string.format("Modifiers (%d)", count)
		end

		function DropdownObj:Display()
			RebuildValueMap()
			UpdateRowVisuals()
		end

		function DropdownObj:SyncFromSelected()
			DropdownObj:Display()
		end

		function DropdownObj:RefreshFilters()
			ApplyFilter()
		end

		function DropdownObj:SetValues(newValues)
			if type(newValues) == "table" then
				DropdownObj.Values = newValues
			end
			ApplyFilter()
		end

		function DropdownObj:SetValue(val)
			if type(val) ~= "table" then return end
			table.clear(SelectedMods)
			for k, bool in pairs(val) do
				if bool then
					local modId = LabelToModId[k]
					or (type(k) == "string" and (ModById[k] and k or string.match(k, "%[(.-)%]$")))
					if modId and ModById[modId] then
						SelectedMods[modId] = true
					end
				end
			end
			DropdownObj:Display()
			SyncSpecialModToggles()
			UpdateLobbySummary()
			Library:SafeCallback(DropdownObj.Callback, DropdownObj.Value)
			Library:SafeCallback(DropdownObj.Changed, DropdownObj.Value)
		end

		function DropdownObj:GetActiveValues()
			local out = {}
			for label, bool in pairs(DropdownObj.Value) do
				if bool then table.insert(out, label) end
			end
			return out
		end

		function DropdownObj:OnChanged(fn)
			DropdownObj.Changed = fn
			if type(fn) == "function" then
				fn(DropdownObj.Value)
			end
		end

		local function CloseDropdown()
			if not isOpen then return end
			isOpen = false
			ListOuter.Visible = false
			if Library.OpenedFrames then
				Library.OpenedFrames[ListOuter] = nil
			end
			DropdownArrow.Rotation = 0
			if SearchBox:IsFocused() then
				SearchBox:ReleaseFocus()
			end
			SearchBox.Visible = false
			if SearchBox.Text ~= "" then
				SearchBox.Text = ""
				ApplyFilter()
			end
			DisplayText.Visible = true
		end

		local function OpenDropdown()
			if isOpen then return end
			isOpen = true
			ApplyFilter()
			ListOuter.Visible = true
			if Library.OpenedFrames then
				Library.OpenedFrames[ListOuter] = true
			end
			DropdownArrow.Rotation = 180
			DisplayText.Visible = true
			SearchBox.Visible = false
		end

		local function EnterSearchMode()
			if not isOpen then
				OpenDropdown()
				return
			end
			DisplayText.Visible = false
			SearchBox.Visible = true
			SearchBox:CaptureFocus()
		end

		for idx, item in ipairs(ModCatalog) do
			table.insert(AllValues, item.label)
			LabelToModId[item.label] = item.id

			local rowFrame = Library:Create("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 20),
				LayoutOrder = idx,
				ZIndex = 22,
				Parent = Scrolling,
			})
			local checkLbl = Library:CreateLabel({
				Position = UDim2.fromOffset(4, 0),
				Size = UDim2.new(0, 24, 1, 0),
				TextSize = 13,
				Text = "[ ]",
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 22,
				Parent = rowFrame,
			})
			local tag = ""
			if item.maintenance then
				tag = " [MAINT]"
			elseif item.unlock and not HasAchievement(item.unlock) then
				tag = " [LOCK]"
			end
			local rowLbl = Library:CreateLabel({
				Position = UDim2.fromOffset(28, 0),
				Size = UDim2.new(1, -32, 1, 0),
				TextSize = 13,
				Text = string.format("%s (%s%d%%)%s", item.title, item.bonus >= 0 and "+" or "", item.bonus, tag),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				ZIndex = 22,
				Parent = rowFrame,
			})
			local rowBtn = Library:Create("TextButton", {
				BackgroundTransparency = 1,
				AutoButtonColor = false,
				Text = "",
				Size = UDim2.fromScale(1, 1),
				ZIndex = 23,
				Parent = rowFrame,
			})
			local entry = {
				item = item,
				frame = rowFrame,
				check = checkLbl,
				label = rowLbl,
				selected = false,
			}
			rowBtn.MouseEnter:Connect(function()
				rowLbl.TextColor3 = Library.AccentColor
			end)
			rowBtn.MouseLeave:Connect(function()
				rowLbl.TextColor3 = entry.selected and Library.AccentColor or Library.FontColor
			end)

			rowBtn.MouseButton1Click:Connect(function()
				local newState = not (SelectedMods[item.id] == true)
				SelectedMods[item.id] = newState and true or nil
				if newState then
					ApplyExclusiveModRules({ item.id })
				end
				DropdownObj:Display()
				SyncSpecialModToggles()
				UpdateLobbySummary()
				Library:SafeCallback(DropdownObj.Callback, DropdownObj.Value)
				Library:SafeCallback(DropdownObj.Changed, DropdownObj.Value)
				if typeof(Library.AttemptSave) == "function" then
					Library:AttemptSave()
				end
			end)

			table.insert(RowEntries, entry)
		end

		ArrowZone.MouseButton1Click:Connect(function()
			if isOpen then
				CloseDropdown()
			else
				OpenDropdown()
			end
		end)

		LeftHit.MouseButton1Click:Connect(function()
			EnterSearchMode()
		end)

		SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
			if isOpen then
				ApplyFilter()
			end
		end)

		SearchBox.FocusLost:Connect(function()
			if isOpen and (SearchBox.Text == nil or SearchBox.Text == "") then
				SearchBox.Visible = false
				DisplayText.Visible = true
			end
		end)

		table.insert(Connections, DropdownOuter:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
			if isOpen then UpdateListPosAndSize(visibleCountCache) end
		end))
		table.insert(Connections, DropdownOuter:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			if isOpen then UpdateListPosAndSize(visibleCountCache) end
		end))

		local holder = Window and Window.Holder
		if holder then
			table.insert(Connections, holder:GetPropertyChangedSignal("Visible"):Connect(function()
				if not holder.Visible then
					CloseDropdown()
				end
			end))
		end

		table.insert(Connections, UserInputService.InputBegan:Connect(function(input)
			if not isOpen then return end
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			local over = false
			if typeof(Library.MouseIsOverFrame) == "function" then
				over = Library:MouseIsOverFrame(DropdownOuter, input) or Library:MouseIsOverFrame(ListOuter, input)
			else
				local p = input.Position
				local dp, ds = DropdownOuter.AbsolutePosition, DropdownOuter.AbsoluteSize
				local lp, ls = ListOuter.AbsolutePosition, ListOuter.AbsoluteSize
				over = (p.X >= dp.X and p.X <= dp.X + ds.X and p.Y >= dp.Y and p.Y <= dp.Y + ds.Y)
				or (p.X >= lp.X and p.X <= lp.X + ls.X and p.Y >= lp.Y and p.Y <= lp.Y + ls.Y)
			end
			if not over then
				CloseDropdown()
			end
		end))

		function DropdownObj:CloseDropdown()
			CloseDropdown()
		end

		function DropdownObj:OpenDropdown()
			OpenDropdown()
		end

		function DropdownObj:SetVisible(visibility)
			HeaderLabel.Visible = visibility
			DropdownOuter.Visible = visibility
			if not visibility then
				CloseDropdown()
			end
		end

		CustomModsDropdownCleanup = function()
			CloseDropdown()
			if ListOuter and ListOuter.Parent then
				ListOuter:Destroy()
			end
		end

		Options.LobbyModsDropdown = DropdownObj
		DropdownObj:Display()
		ApplyFilter()
	end

	CreateCombinedModsDropdown()

	ModBox:AddDropdown("LobbyModCategory", {
		Values = CategoryValues,
		Default = 1,
		Multi = false,
		Text = "Category Filter",
		Callback = function()
			if Options.LobbyModsDropdown and Options.LobbyModsDropdown.RefreshFilters then
				Options.LobbyModsDropdown:RefreshFilters()
			end
		end,
	})

	ModBox:AddToggle("LobbyOnlyAvailableMods", {
		Text = "Only Unlocked & Compatible",
		Default = false,
		Tooltip = "Filter out mods locked by achievements, maintenance, or floor",
		Callback = function()
			if Options.LobbyModsDropdown and Options.LobbyModsDropdown.RefreshFilters then
				Options.LobbyModsDropdown:RefreshFilters()
			end
		end,
	})

	ModBox:AddToggle("LobbyRespectMerge", {
		Text = "Enforce Exclusive Groups",
		Default = true,
		Tooltip = "Automatically swap conflicting mods in the same Merge group",
	})

	ModBox:AddToggle("LobbyAdminPanel", {
		Text = "Include AdminPanel",
		Default = false,
		Risky = true,
		Tooltip = "Adds AdminPanel to Mods (requires ownership server-side)",
		Callback = function()
			UpdateLobbySummary()
		end,
	})

	ModBox:AddButton({
		Text = "Clear Mods",
		Func = function()
			table.clear(SelectedMods)
			if Toggles.LobbyAdminPanel and Toggles.LobbyAdminPanel.Value then
				Toggles.LobbyAdminPanel:SetValue(false)
			end
			SyncSpecialModToggles()
			if Options.LobbyModsDropdown and Options.LobbyModsDropdown.SyncFromSelected then
				Options.LobbyModsDropdown:SyncFromSelected()
			end
			UpdateLobbySummary()
		end,
	}):AddButton({
		Text = "Last Run Mods",
		Tooltip = "Loads your most recent entry from ReplicaDataModule.data.ModifierHistory",
		Func = function()
			local hist = ReplicaDataModule and ReplicaDataModule.data and ReplicaDataModule.data.ModifierHistory
			local last: { string }? = nil
			if type(hist) == "table" then
				for i = #hist, 1, -1 do
					if type(hist[i]) == "table" and #hist[i] > 0 then
						last = hist[i]
						break
					end
				end
			end
			if not last then
				Notify("ModifierHistory is empty", 2)
				return
			end
			table.clear(SelectedMods)
			local hasAdmin = false
			for _, modId in ipairs(last) do
				if modId == "AdminPanel" then
					hasAdmin = true
				else
					SelectedMods[modId] = true
				end
			end
			if Toggles.LobbyAdminPanel then
				Toggles.LobbyAdminPanel:SetValue(hasAdmin)
			end
			SyncSpecialModToggles()
			if Options.LobbyModsDropdown and Options.LobbyModsDropdown.SyncFromSelected then
				Options.LobbyModsDropdown:SyncFromSelected()
			end
			UpdateLobbySummary()
			Notify(string.format("Loaded %d mods from history", #last), 2)
		end,
	})

	SettingsBox:AddToggle("LobbyUseSeed", {
		Text = "Enable CustomSeed Mod",
		Default = false,
		Callback = function(Value)
			if isSyncingSpecial then return end
			SelectedMods["CustomSeed"] = Value and true or nil
			if Options.LobbyModsDropdown and Options.LobbyModsDropdown.SyncFromSelected then
				Options.LobbyModsDropdown:SyncFromSelected()
			end
			UpdateLobbySummary()
		end,
	})

	SettingsBox:AddInput("LobbySeed", {
		Default = "",
		Numeric = false,
		Finished = false,
		Text = "Custom Seed",
		Placeholder = "Seed (numbers and/or text)",
		Callback = function()
			UpdateLobbySummary()
		end,
	})

	SettingsBox:AddDivider()

	SettingsBox:AddToggle("LobbyUseStreamer", {
		Text = "Enable StreamerMode Mod",
		Default = false,
		Callback = function(Value)
			if isSyncingSpecial then return end
			SelectedMods["StreamerMode"] = Value and true or nil
			if Options.LobbyModsDropdown and Options.LobbyModsDropdown.SyncFromSelected then
				Options.LobbyModsDropdown:SyncFromSelected()
			end
			UpdateLobbySummary()
		end,
	})

	SettingsBox:AddInput("LobbyYoutube", {
		Default = "",
		Numeric = false,
		Finished = false,
		Text = "YouTube Link / ID",
		Placeholder = "Stream link or ID (watch?v=...)",
		Callback = function()
			UpdateLobbySummary()
		end,
	})

	SettingsBox:AddInput("LobbyTwitch", {
		Default = "",
		Numeric = false,
		Finished = false,
		Text = "Twitch Username",
		Placeholder = "Twitch username",
		Callback = function()
			UpdateLobbySummary()
		end,
	})

	SettingsBox:AddToggle("LobbyCMode", {
		Text = "Battle cMode Flag",
		Default = false,
		Tooltip = "Sets Settings.cMode = 'true' (used by Bloxfest Battle mode)",
		Callback = function()
			UpdateLobbySummary()
		end,
	})

	SettingsBox:AddButton({
		Text = "Clear Imported Extra Settings",
		Func = function()
			table.clear(ExtraImportedSettings)
			UpdateLobbySummary()
			Notify("Cleared imported extra settings", 2)
		end,
	})

	UpdateLobbySummary()
	RefreshOpenElevators()
	UpdateActiveElevatorStatus()

	local charElevConn: RBXScriptConnection? = nil
	local function BindCharacterLobbySignals(char)
		if charElevConn then
			pcall(function() charElevConn:Disconnect() end)
			charElevConn = nil
		end
		if not char then return end
		charElevConn = char:GetAttributeChangedSignal("InGameElevator"):Connect(UpdateActiveElevatorStatus)
		UpdateActiveElevatorStatus()
	end
	if LocalPlayer.Character then
		BindCharacterLobbySignals(LocalPlayer.Character)
	end
	table.insert(Connections, LocalPlayer.CharacterAdded:Connect(BindCharacterLobbySignals))

	local lobbyModel = workspace:FindFirstChild("Lobby")
	local lobbyElevsFolder = lobbyModel and lobbyModel:FindFirstChild("LobbyElevators")
	if lobbyElevsFolder then
		local elevRefreshQueued = false
		local function QueueElevatorRefresh()
			if elevRefreshQueued or Library.Unloaded then return end
			elevRefreshQueued = true
			task.defer(function()
				elevRefreshQueued = false
				if Library.Unloaded then return end
				RefreshOpenElevators()
				UpdateActiveElevatorStatus()
			end)
		end

		local function WatchModifiersFolder(child: Instance, mods: Instance)
			TrackTransientConn(child, mods.ChildAdded:Connect(UpdateActiveElevatorStatus))
			TrackTransientConn(child, mods.ChildRemoved:Connect(UpdateActiveElevatorStatus))
		end

		local function WatchElevatorModel(child)
			if not child or not child:IsA("Model") then return end
			TrackTransientConn(child, child:GetAttributeChangedSignal("Active"):Connect(QueueElevatorRefresh))
			TrackTransientConn(child, child:GetAttributeChangedSignal("Full"):Connect(QueueElevatorRefresh))
			TrackTransientConn(child, child:GetAttributeChangedSignal("PauseTimer"):Connect(UpdateActiveElevatorStatus))
			local mods = child:FindFirstChild("Modifiers")
			if mods then
				WatchModifiersFolder(child, mods)
			else
				TrackTransientConn(child, child.ChildAdded:Connect(function(sub)
					if sub.Name == "Modifiers" then
						WatchModifiersFolder(child, sub)
						UpdateActiveElevatorStatus()
					end
				end))
			end
		end

		for _, child in ipairs(lobbyElevsFolder:GetChildren()) do
			WatchElevatorModel(child)
		end

		table.insert(Connections, lobbyElevsFolder.ChildAdded:Connect(function(child)
			local dest = child and child:GetAttribute("Destination")
			if type(dest) == "string" and dest ~= "" and not FloorEntriesById[dest] then
				UpsertFloor(dest, { Title = dest, Sort = 360 })
				RebuildFloorList()
				if Options.LobbyDestination then
					local prev = Options.LobbyDestination.Value
					Options.LobbyDestination:SetValues(FloorLabels)
					if prev and table.find(FloorLabels, prev) then
						Options.LobbyDestination:SetValue(prev)
					end
				end
			end
			WatchElevatorModel(child)
			QueueElevatorRefresh()
		end))
		table.insert(Connections, lobbyElevsFolder.ChildRemoved:Connect(QueueElevatorRefresh))
	end

	task.spawn(function()
		local rf = ReplicatedStorage:FindFirstChild("RemotesFolder")
		local reqRipples = rf and rf:FindFirstChild("RequestRipples")
		if reqRipples and reqRipples:IsA("RemoteFunction") then
			local ok, ripples = pcall(reqRipples.InvokeServer, reqRipples)
			if ok and type(ripples) == "table" and not Library.Unloaded then
				for rKey, rVal in pairs(ripples) do
					if type(rVal) == "table" then
						UpsertFloor(rKey, {
							Title = rVal.Title or rKey,
							Sort = (tonumber(rVal.Sort) or 1) + 101,
							IsVision = true,
						})
					end
				end
				RebuildFloorList()
				if Options.LobbyDestination then
					local prev = Options.LobbyDestination.Value
					Options.LobbyDestination:SetValues(FloorLabels)
					if prev and table.find(FloorLabels, prev) then
						Options.LobbyDestination:SetValue(prev)
					elseif FloorLabels[1] then
						Options.LobbyDestination:SetValue(FloorLabels[1])
					end
				end
			end
		end

		if Library.Unloaded then return end
		local drifts = {}
		local gd = ReplicatedStorage:FindFirstChild("GameData")
		local rc = gd and gd:FindFirstChild("RobloxConfig")
		if rc and rc:GetAttribute("UseNewElevatorHandler") == true then
			table.insert(drifts, "UseNewElevatorHandler=true")
		end
		local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local mui = pg and pg:FindFirstChild("MainUI")
		local lf = mui and mui:FindFirstChild("LobbyFrame")
		local cef = lf and (lf:FindFirstChild("CreateElevatorNewIdea") or lf:FindFirstChild("CreateElevator"))
		local cefList = cef and cef:FindFirstChild("List")
		if cefList then
			local knownFrames = {
				ModifierCustomSeed = true,
				ModifierStreamerMode = true,
				AdminPanelButton = true,
				LiveAdminPanelButton = true,
			}
			for _, child in ipairs(cefList:GetChildren()) do
				if string.sub(child.Name, 1, 8) == "Modifier" and not knownFrames[child.Name] and child.Name ~= "ModifiersButton" then
					table.insert(drifts, "NewModUI:" .. child.Name)
				end
			end
		end
		if #drifts > 0 then
			local msg = "Lobby schema change detected: " .. table.concat(drifts, ", ")
			warn("[NovaHub Lobby]", msg)
			Notify(msg .. " (use Import From Game UI if needed)", 6)
		end
	end)

	local MenuGroup = Tabs.Settings:AddLeftGroupbox("UI Settings")
	local UtilityBox = Tabs.Settings:AddRightGroupbox("Hub Utilities")
	MenuGroup:AddLabel("Menu bind"):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu keybind" })
	Library.ToggleKeybind = Options.MenuKeybind
	MenuGroup:AddToggle("ShowKeybinds", { Text = "Show Keybinds Overlay", Default = false }):OnChanged(function()
		if Library.KeybindFrame then
			Library.KeybindFrame.Visible = Toggles.ShowKeybinds.Value
		end
	end)
	MenuGroup:AddToggle("ShowCustomCursor", {
		Text = "Custom Cursor",
		Default = false,
		Callback = function(Value)
			Library.ShowCustomCursor = Value
		end,
	})
	MenuGroup:AddDivider()
	MenuGroup:AddToggle("PlayNotifySound", {
		Text = "Play Notification Sound",
		Default = true,
		Callback = function(Value)
			PlaySound = Value
		end,
	})
	MenuGroup:AddDropdown("NotificationSide", {
		Values = { "Left", "Right" },
		Default = "Right",
		Text = "Notification Side",
		Callback = function(Value)
			Library:SetNotifySide(Value)
		end,
	})
	MenuGroup:AddButton("Test Notification", function()
		Notify("Hello World", 2)
	end)
	MenuGroup:AddDropdown("Library", {
		Values = { "Obsidian", "Linoria" },
		Default = genv.ScriptLibrary,
		Text = "Library",
		Callback = function(Value)
			local val = tostring(Value)
			if tostring(genv.ScriptLibrary) ~= val then
				genv.ScriptLibrary = val
				Notify("Please Unload Script and Execute Again to Take Effect", 4)
			end
		end,
	})
	MenuGroup:AddDivider()
	MenuGroup:AddDropdown("DPIDropdown", {
		Values = { "50%", "75%", "100%", "125%", "150%", "175%", "200%" },
		Default = "100%",
		Text = "DPI Scale",
		Callback = function(Value)
			Value = Value:gsub("%%", "")
			local DPI = tonumber(Value)
			if DPI then Library:SetDPIScale(DPI) end
		end,
	})
	UtilityBox:AddButton({
		Text = "Unload Hub",
		Func = function()
			LocalPlayer:SetAttribute("NovaLoaded", nil)
			if CustomModsDropdownCleanup then
				pcall(CustomModsDropdownCleanup)
			end
			if genv.NovaLobbyOneShot then
				genv.NovaLobbyOneShot.Armed = false
				genv.NovaLobbyOneShot.Handler = nil
			end
			if charElevConn then
				pcall(function() charElevConn:Disconnect() end)
				charElevConn = nil
			end
			if Library.KeybindFrame then
				local pos = Library.KeybindFrame.Position
				genv.NovaHub_KeybindPos = { pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset }
			end
			for _, con in pairs(Connections) do
				pcall(function() con:Disconnect() end)
			end
			table.clear(Connections)
			DisconnectAllTransientConns()
			Library:Unload()
			ESPLibrary:Unload()
		end,
	})

	if ThemeManager then
		ThemeManager:SetLibrary(Library)
		ThemeManager:SetFolder("NovaHub")
	end
	if SaveManager then
		SaveManager:SetLibrary(Library)
		SaveManager:IgnoreThemeSettings()
		SaveManager:SetIgnoreIndexes({ "MenuKeybind", "LobbyModCategory", "OpenElevatorsList", "Library" })
		SaveManager:SetFolder("NovaHub/DOORSLOBBY")
		SaveManager:BuildConfigSection(Tabs["Settings"])
	end
	if ThemeManager then
		ThemeManager:ApplyToTab(Tabs["Settings"])
	end
	Notify("Successfully Loaded for Game | DOORS Lobby", 4)
else
	local TrackedState = {
		prompts = {} :: { [ProximityPrompt]: boolean },
		touchParts = setmetatable({}, { __mode = "k" }) :: { [BasePart]: boolean },
		matParts = setmetatable({}, { __mode = "k" }) :: { [BasePart]: boolean },
		floodlines = setmetatable({}, { __mode = "k" }) :: { [BasePart]: boolean },
		bridgeBarriers = setmetatable({}, { __mode = "k" }) :: { [BasePart]: boolean },
		oldAccelSaved = false,
	}

	local function GetDistanceToPlayer(Pos: Vector3): number
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local cam = workspace.CurrentCamera
		local origin = (hrp and hrp:IsA("BasePart") and hrp.Position)
		or (cam and cam.CFrame.Position)
		or Vector3.zero
		return (origin - Pos).Magnitude
	end

	local function GetInstancePosition(inst: Instance?): Vector3?
		if not inst then return nil end
		if inst:IsA("Attachment") then
			return inst.WorldPosition
		elseif inst:IsA("BasePart") then
			return inst.Position
		elseif inst:IsA("Model") then
			if inst.PrimaryPart then
				return inst.PrimaryPart.Position
			end
			local pivot = inst:GetPivot()
			if pivot ~= CFrame.identity then
				return pivot.Position
			end
			local fallback = inst:FindFirstChildWhichIsA("BasePart", true)
			if fallback then
				return fallback.Position
			end
		else
			local fallback = inst:FindFirstChildWhichIsA("BasePart", true) or inst:FindFirstAncestorWhichIsA("BasePart")
			if fallback then
				return fallback.Position
			end
		end
		return nil
	end

	local function GetPromptPosition(prompt: ProximityPrompt?): Vector3?
		return GetInstancePosition(prompt and prompt.Parent)
	end

	local function SetPartCanTouch(part: Instance?, value: boolean)
		if not part or not part:IsA("BasePart") then return end
		if not value then
			if part:GetAttribute("OldCanTouch") == nil then
				part:SetAttribute("OldCanTouch", part.CanTouch)
			end
			part.CanTouch = false
			TrackedState.touchParts[part] = true
		else
			local old = part:GetAttribute("OldCanTouch")
			if old ~= nil then
				part.CanTouch = old
				part:SetAttribute("OldCanTouch", nil)
			else
				part.CanTouch = true
			end
			TrackedState.touchParts[part] = nil
		end
	end

	local AutoRoomsActive = false
	local SyncA90Bypass: (() -> ())? = nil

	local function IsA90Bypassed(): boolean
		if Toggles.A90 and Toggles.A90.Value then
			return true
		end
		if AutoRoomsActive and Toggles.IgnoreA90 and Toggles.IgnoreA90.Value then
			return true
		end
		return false
	end

	local ControlsMoveOverride = {}
	do
		local cachedControls: { [string]: any }? = nil
		local origMoveFns: { [{ [string]: any }]: any } = {}
		local minecartVec: Vector3? = nil
		local roomsVec: Vector3? = nil
		local warnedNoControls = false

		local function hookCtrlTable(tbl: any)
			if type(tbl) ~= "table" or origMoveFns[tbl] ~= nil then return end
			local fn = tbl.GetMoveVector
			if typeof(fn) ~= "function" then return end
			origMoveFns[tbl] = rawget(tbl, "GetMoveVector") or false
			tbl.GetMoveVector = function(self, ...)
				if not Library.Unloaded then
					if minecartVec ~= nil then
						return minecartVec
					elseif roomsVec ~= nil then
						return roomsVec
					end
				end
				return fn(self, ...)
			end
		end

		local function ensureControls()
			if not cachedControls then
				local req = require
				if typeof(req) == "function" then
					local ok, err = pcall(function()
						local ps = LocalPlayer:FindFirstChild("PlayerScripts")
						local pm = ps and ps:FindFirstChild("PlayerModule")
						if pm and pm:IsA("ModuleScript") then
							cachedControls = req(pm):GetControls()
						end
					end)
					if not ok and not warnedNoControls then
						warnedNoControls = true
						warn("[Nova Hub ControlsMoveOverride] require(PlayerModule) failed:", err)
					end
				end
			end
			if type(cachedControls) == "table" then
				hookCtrlTable(cachedControls)
				if type(cachedControls.activeController) == "table" then
					hookCtrlTable(cachedControls.activeController)
				end
				if type(cachedControls.controllers) == "table" then
					for _, sub in pairs(cachedControls.controllers) do
						hookCtrlTable(sub)
					end
				end
			end
			if next(origMoveFns) == nil and not warnedNoControls then
				warnedNoControls = true
				warn("[Nova Hub ControlsMoveOverride] No GetMoveVector tables hooked")
			end
		end

		local function syncHook()
			local needHook = (minecartVec ~= nil) or (roomsVec ~= nil)
			if needHook then
				ensureControls()
			elseif next(origMoveFns) ~= nil then
				for tbl, rawFn in pairs(origMoveFns) do
					tbl.GetMoveVector = rawFn or nil
				end
				table.clear(origMoveFns)
				cachedControls = nil
				warnedNoControls = false
			end
		end

		function ControlsMoveOverride.SetMinecart(vec: Vector3?)
			minecartVec = vec
			syncHook()
		end

		function ControlsMoveOverride.SetRooms(vec: Vector3?)
			roomsVec = vec
			syncHook()
		end

		function ControlsMoveOverride.Reset()
			minecartVec = nil
			roomsVec = nil
			syncHook()
		end
	end

	local AutoRoomsCtrl = {}

	local InfCrucfixTable = {
		RushMoving = 90,
		AmbushMoving = 160,
		A60 = 140,
		A120 = 99,
		GlitchRush = 150,
		GlitchAmbush = 110,
	}

	local Firepp = fireproximityprompt
	local Require = require
	local ReplicateSignal = replicatesignal or (typeof(replicatesignal) == "function" and replicatesignal)
	local FireTouch = firetouchinterest
	local HookMeta = hookmetamethod
	local CheckCaller = checkcaller
	local IsNetworkOwner = isnetworkowner

	local Items = {
		["Bandage"] = "Bandage",
		["Flashlight"] = "Flash light",
		["Battery"] = "Battery",
		["BatteryPack"] = "Battery Pack",
		["SkeletonKey"] = "Skeleton Key",
		["Crucifix"] = "Crucifix",
		["Straplight"] = "Strap Light",
		["Lockpick"] = "Lockpick",
		["Bulklight"] = "Bulk Light",
		["Vitamins"] = "Vitamin",
		["Shears"] = "Shears",
		["LaserPointer"] = "Laser Pointer",
		["Candle"] = "Candle",
		["Smoothie"] = "Smoothie",
		["StarJug"] = "Jug of Bottle",
		["StardustPickup"] = "Stardust",
		["ChestBoxLocked"] = "Locked Chest",
		["ChestBox"] = "Chest",
		["Chest_Vine"] = "Chest Vine",
		["Toolbox_Locked"] = "Locked Toolbox",
		["Toolshed_Small"] = "Toolshed",
		["TimerLever"] = "Lever",
		["HolyGrenade"] = "Holy Grenade",
		["ShieldMini"] = "Mini Shield",
		["ShieldBig"] = "Big Shield",
		["CrucifixWall"] = "Crucifix",
		["Glowsticks"] = "Glow Sticks",
		["BandagePack"] = "Bandage Pack",
		["AlarmClock"] = "Alarm Clock",
		["MouseHole"] = "Louie Mouse",
		["StarVial"] = "Star Vial",
		["StarBottle"] = "Star Bottle",
		["Compass"] = "Compass",
		["Lantern"] = "Lantern",
		["KeyIron"] = "Iron Key",
		["GoldGun"] = "Golden Gun",
		["Candy"] = "Candy",
		["WaterPump"] = "Water Pump",
		["VineGuillotine"] = "Vine Lever",
		["Shakelight"] = "Shake Light",
		["LibraryHintPaper"] = "Hint Paper",
		["LotusPetalPickup"] = "Lotus Petal",
		["KeyJewelry"] = "Jewelry Key",
		["KeyElectrical"] = "Electrical Room Key",
		["KeyRetro"] = "Retro Key",
		["KeyGarage"] = "Garage Key",
		["KeyBackdoor"] = "Backdoor Key",
		["Bomb"] = "Bomb",
		["BigBomb"] = "Big Bomb",
		["RiftCandle"] = "Moonlight Candle",
		["Multitool"] = "Multitool",
		["ObjectScanner"] = "Scanner",
		["BoxingGloves"] = "Boxing Gloves",
		["PocketMirror"] = "Pocket Mirror",
		["RiftSmoothie"] = "Moonlight Float",
		["Drive"] = "Scanner Module",
		["StopSign"] = "Ransom's Stop Sign",
		["CoinRoll"] = "Coin Roll",
		["Pizza"] = "Pizza",
		["PeachCobbler"] = "Peach Cobbler",
		["Bread"] = "Bread",
		["AloeVera"] = "Aloe",
		["Donut"] = "Donut",
		["Nanner"] = "Nanner",
		["NannerPeel"] = "Nanner Peel",
		["RiftJar"] = "Rift Jar",
		["KnockbackStick"] = "Knockback Stick",
		["Lighter"] = "Lighter",
		["GweenSoda"] = "Gween Soda",
		["Cheese"] = "Cheese",
		["Knockbomb"] = "Knockbomb",
		["SnakeBox"] = "Hiding Box",
		["TipJar"] = "Tip Jar",
		["LibraryHintPaperHard"] = "Hint Paper (Hard)",
		["GeneratorFuse"] = "Fuse",
		["HintBook"] = "Book",
	}

	local Floor = ReplicatedStorage:WaitForChild("GameData"):WaitForChild("Floor") :: StringValue
	local LatestRoom = ReplicatedStorage:WaitForChild("GameData"):WaitForChild("LatestRoom") :: IntValue
	local MainGame = LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("MainUI"):WaitForChild("Initiator"):WaitForChild("Main_Game")
	local RemoteListener = MainGame:WaitForChild("RemoteListener")
	local RequiredMainGame: { [string]: any }? = nil
	local ClientModules = ReplicatedStorage:FindFirstChild("ModulesClient") or ReplicatedStorage:FindFirstChild("ClientModules")
	local RemotesFolder = ReplicatedStorage:FindFirstChild("EntityInfo")
	or ReplicatedStorage:FindFirstChild("Bricks")
	or ReplicatedStorage:FindFirstChild("RemotesFolder")
	local MotorReplication = RemotesFolder and RemotesFolder:WaitForChild("MotorReplication", 5)
	local LastSeenRVM: any = nil
	local CollisionClone: BasePart? = nil
	local PL = RemotesFolder and RemotesFolder:WaitForChild("PL", 5)

	local params = RaycastParams.new()
	if LocalPlayer.Character then
		params.FilterDescendantsInstances = { LocalPlayer.Character }
	end

	local SeekPath = Instance.new("Folder")
	SeekPath.Name = "SeekPath"
	SeekPath.Parent = workspace

	local function ShowSeekPath(v: Instance)
		if not v:IsA("BasePart") then return end
		task.defer(function()
			if Library.Unloaded or not v.Parent or not SeekPath or not SeekPath.Parent then return end
			if not (Toggles.ShowPath and Toggles.ShowPath.Value) then return end
			local Part = Instance.new("Part")
			Part.Size = Vector3.new(0.7, 0.7, 0.7)
			Part.Anchored = true
			Part.Shape = Enum.PartType.Ball
			Part.Position = v.Position - Vector3.new(0, 2.4, 0)
			Part.CanCollide = false
			Part.CanQuery = false
			Part.CanTouch = false
			Part.Material = Enum.Material.Neon
			Part.Color = Color3.new(0, 1, 0)
			Part.Parent = SeekPath
			Debris:AddItem(Part, 60)
		end)
	end

	local HubUnloaded = false
	local getcons: any = getconnections or get_signal_cons or genv.get_relative_connections

	local MinecartNodesCtrl = {}
	do
		local runnerFolder: Folder? = nil
		local mcTbl: { [string]: any }? = nil
		local origDecode: ((...any) -> any)? = nil
		local lastDecodeArgs: { [number]: any, n: number }? = nil
		local lastNodeObj: any = nil
		local lastNodes: { any }? = nil
		local mcConns: { RBXScriptConnection } = {}
		local cachedChains: { [any]: { any } } = {}
		local cachedChainsList: { { any } } = {}
		local chainsDirty = true
		local decodeEpoch = 0

		local function extractNodePosition(entry: any): Vector3?
			local inst: Instance? = nil
			if type(entry) == "table" then
				local p = entry._part
				if typeof(p) == "Instance" then
					inst = p
				end
			elseif typeof(entry) == "Instance" then
				inst = entry
			end
			if not inst or not inst.Parent then
				return nil
			end
			return GetInstancePosition(inst)
		end

		local function clearRunnerFolder()
			if runnerFolder then
				pcall(function() runnerFolder:Destroy() end)
				runnerFolder = nil
			end
		end

		local function renderNodes(list: { any })
			if HubUnloaded or Library.Unloaded or not (Toggles.ShowPath and Toggles.ShowPath.Value) then
				return
			end
			if type(list) ~= "table" or #list == 0 then return end
			clearRunnerFolder()
			local folder = Instance.new("Folder")
			folder.Name = "RunnerNodesPath"
			folder.Parent = SeekPath
			runnerFolder = folder

			local prevPos: Vector3? = nil
			for _, entry in ipairs(list) do
				local rawPos = extractNodePosition(entry)
				if rawPos then
					local pos = rawPos - Vector3.new(0, 2.4, 0)
					local marker = Instance.new("Part")
					marker.Size = Vector3.new(0.6, 0.6, 0.6)
					marker.Anchored = true
					marker.Shape = Enum.PartType.Ball
					marker.Position = pos
					marker.CanCollide = false
					marker.CanQuery = false
					marker.CanTouch = false
					marker.Material = Enum.Material.Neon
					marker.Color = Color3.new(0, 1, 0)
					marker.Parent = folder

					if prevPos then
						local diff = pos - prevPos
						local dist = diff.Magnitude
						if dist > 0.25 and dist < 250 then
							local seg = Instance.new("Part")
							seg.Size = Vector3.new(0.18, 0.12, dist)
							seg.Anchored = true
							seg.CanCollide = false
							seg.CanQuery = false
							seg.CanTouch = false
							seg.Material = Enum.Material.Neon
							seg.Transparency = 0.3
							seg.Color = Color3.new(0, 1, 0)
							seg.CFrame = CFrame.lookAt(prevPos:Lerp(pos, 0.5), pos)
							seg.Parent = folder
						end
					end
					prevPos = pos
				end
			end
		end

		local function tryExtractListFromObj(obj: any): { any }?
			if type(obj) ~= "table" then return nil end
			if typeof(obj.getArrayOfNodeObjectsToTheEnd) == "function" then
				local ok, res = pcall(obj.getArrayOfNodeObjectsToTheEnd, obj)
				if ok and type(res) == "table" and #res > 0 and extractNodePosition(res[1]) then
					return res
				end
			end
			for _, v in pairs(obj) do
				if type(v) == "table" and #v > 0 and extractNodePosition(v[1]) then
					return v
				end
			end
			return nil
		end

		function MinecartNodesCtrl.GetDecodeEpoch(): number
			return decodeEpoch
		end

		function MinecartNodesCtrl.Hook()
			if HubUnloaded or Library.Unloaded or not Require then return end
			local nodeFolder = ReplicatedStorage:FindFirstChild("NodeObject")
			local mcMod = nodeFolder and nodeFolder:FindFirstChild("MinecartNodes")
			if mcMod and mcMod:IsA("ModuleScript") and not origDecode then
				local ok, tbl = pcall(Require, mcMod)
				if ok and type(tbl) == "table" and typeof(tbl.Decode) == "function" then
					mcTbl = tbl
					local baseDecode = tbl.Decode
					origDecode = baseDecode
					tbl.Decode = function(...)
						local args = table.pack(...)
						local nodeObj = baseDecode(...)
						decodeEpoch += 1
						lastDecodeArgs = args
						chainsDirty = true
						if nodeObj ~= nil then
							lastNodeObj = nodeObj
							if type(nodeObj) == "table" and typeof(nodeObj.getArrayOfNodeObjectsToTheEnd) == "function" then
								local origGet = nodeObj.getArrayOfNodeObjectsToTheEnd
								pcall(function()
									nodeObj.getArrayOfNodeObjectsToTheEnd = function(selfObj, ...)
										local res = origGet(selfObj, ...)
										local captured = (type(res) == "table" and #res > 0) and res or tryExtractListFromObj(selfObj)
										if type(captured) == "table" and #captured > 0 then
											lastNodes = captured
											chainsDirty = true
											if not HubUnloaded and not Library.Unloaded and Toggles.ShowPath and Toggles.ShowPath.Value then
												renderNodes(captured)
											end
										end
										return res
									end
								end)
							end
							local quickList = tryExtractListFromObj(nodeObj)
							if quickList then
								lastNodes = quickList
								if not HubUnloaded and not Library.Unloaded and Toggles.ShowPath and Toggles.ShowPath.Value then
									task.defer(renderNodes, quickList)
								end
							end
						end
						return nodeObj
					end
				end
			end
		end

		function MinecartNodesCtrl.OnSendRunnerNodes(arg2, arg3, arg4, expectedEpoch)
			MinecartNodesCtrl.Hook()
			local alreadyDecoded = (expectedEpoch ~= nil and decodeEpoch ~= expectedEpoch)
			if not alreadyDecoded and mcTbl and typeof(origDecode) == "function" then
				local okObj, obj = pcall(origDecode, arg2, arg3, arg4)
				if okObj and obj then
					lastNodeObj = obj
					chainsDirty = true
					local list = tryExtractListFromObj(obj)
					if list then
						lastNodes = list
					end
				end
			end
			if not HubUnloaded and not Library.Unloaded and Toggles.ShowPath and Toggles.ShowPath.Value then
				if lastNodes then
					renderNodes(lastNodes)
				elseif lastNodeObj then
					local list = tryExtractListFromObj(lastNodeObj)
					if list then
						lastNodes = list
						renderNodes(list)
					end
				end
			end
		end

		function MinecartNodesCtrl.Refresh()
			MinecartNodesCtrl.Hook()
			if type(lastNodes) == "table" and #lastNodes > 0 then
				renderNodes(lastNodes)
				return
			end
			if lastNodeObj then
				local list = tryExtractListFromObj(lastNodeObj)
				if list then
					lastNodes = list
					renderNodes(list)
					return
				end
			end
			local args = lastDecodeArgs
			if mcTbl and typeof(origDecode) == "function" and args then
				local okObj, obj = pcall(origDecode, table.unpack(args, 1, args.n))
				if okObj and obj then
					lastNodeObj = obj
					chainsDirty = true
					local list = tryExtractListFromObj(obj)
					if list then
						lastNodes = list
						renderNodes(list)
					end
				end
			end
		end

		function MinecartNodesCtrl.GetAllChains(): { { any } }
			MinecartNodesCtrl.Hook()
			if not chainsDirty and #cachedChainsList > 0 then
				return cachedChainsList
			end
			table.clear(cachedChainsList)
			local seenStart = {}
			local function addStart(sNode)
				if type(sNode) ~= "table" or seenStart[sNode] then return end
				seenStart[sNode] = true
				local ch = cachedChains[sNode]
				if not ch and typeof(sNode.getArrayOfNodeObjectsToTheEnd) == "function" then
					local ok, arr = pcall(sNode.getArrayOfNodeObjectsToTheEnd, sNode)
					if ok and type(arr) == "table" and #arr > 0 then
						ch = arr
						cachedChains[sNode] = ch
					end
				end
				if ch then
					table.insert(cachedChainsList, ch)
				end
			end

			if mcTbl and type(mcTbl.allGeneratedNodeObjects) == "table" then
				for _, nObj in pairs(mcTbl.allGeneratedNodeObjects) do
					if type(nObj) == "table" and rawget(nObj, "_isStart") then
						addStart(nObj)
					end
				end
			end
			if lastNodeObj then
				addStart(lastNodeObj)
			end
			if #cachedChainsList == 0 and type(lastNodes) == "table" and #lastNodes > 0 then
				table.insert(cachedChainsList, lastNodes)
			end
			chainsDirty = false
			return cachedChainsList
		end

		function MinecartNodesCtrl.Clear()
			clearRunnerFolder()
		end

		function MinecartNodesCtrl.Cleanup()
			clearRunnerFolder()
			table.clear(cachedChains)
			table.clear(cachedChainsList)
			chainsDirty = true
			for _, c in ipairs(mcConns) do
				pcall(function() c:Disconnect() end)
			end
			table.clear(mcConns)
			if mcTbl and origDecode then
				mcTbl.Decode = origDecode
			end
			mcTbl = nil
			origDecode = nil
			lastDecodeArgs = nil
			lastNodeObj = nil
			lastNodes = nil
		end

		table.insert(mcConns, ReplicatedStorage.DescendantAdded:Connect(function(d)
			if not HubUnloaded and not Library.Unloaded and d.Name == "MinecartNodes" then
				MinecartNodesCtrl.Hook()
			end
		end))
		table.insert(mcConns, LocalPlayer:GetAttributeChangedSignal("CurrentRoom"):Connect(function()
			if not HubUnloaded and not Library.Unloaded then
				chainsDirty = true
				MinecartNodesCtrl.Hook()
			end
		end))

		MinecartNodesCtrl.Hook()
	end

	local HaltPathCtrl = {}
	do
		local activeTokens: { [Instance]: number } = {}
		local inFlightRooms: { [Instance]: boolean } = {}
		local globalToken = 0
		local roomConns: { RBXScriptConnection } = {}

		local function isHaltRoom(room: Instance?): boolean
			if not room or not room:IsA("Model") then return false end
			return room:GetAttribute("RawName") == "Mines_HaltHallway"
			or CollectionService:HasTag(room, "HaltHallway")
		end

		local function getFolderName(room: Instance): string
			return "HaltPath_" .. room.Name
		end

		local function destroyRoomFolder(room: Instance)
			local existing = SeekPath and SeekPath:FindFirstChild(getFolderName(room))
			if existing then
				existing:Destroy()
			end
		end

		local function clearRoomPath(room: Instance)
			activeTokens[room] = (activeTokens[room] or 0) + 1
			inFlightRooms[room] = nil
			destroyRoomFolder(room)
		end

		local function renderPoints(room: Instance, points: { Vector3 }, isFallback: boolean?)
			if HubUnloaded or Library.Unloaded or not SeekPath or not SeekPath.Parent then return end
			if not (Toggles.ShowPath and Toggles.ShowPath.Value) or not room.Parent then return end
			if #points == 0 then return end

			destroyRoomFolder(room)
			local folder = Instance.new("Folder")
			folder.Name = getFolderName(room)
			if isFallback then
				folder:SetAttribute("FallbackOnly", true)
			end
			folder.Parent = SeekPath

			local prevPos: Vector3? = nil
			for _, rawPos in ipairs(points) do
				local pos = rawPos + Vector3.new(0, 0.6, 0)
				local marker = Instance.new("Part")
				marker.Size = Vector3.new(0.85, 0.85, 0.85)
				marker.Anchored = true
				marker.Shape = Enum.PartType.Ball
				marker.Position = pos
				marker.CanCollide = false
				marker.CanQuery = false
				marker.CanTouch = false
				marker.Material = Enum.Material.Neon
				marker.Color = Color3.new(0, 1, 0)
				marker.Parent = folder

				if prevPos then
					local diff = pos - prevPos
					local dist = diff.Magnitude
					if dist > 0.25 and dist < 250 then
						local seg = Instance.new("Part")
						seg.Size = Vector3.new(0.22, 0.14, dist)
						seg.Anchored = true
						seg.CanCollide = false
						seg.CanQuery = false
						seg.CanTouch = false
						seg.Material = Enum.Material.Neon
						seg.Transparency = 0.3
						seg.Color = Color3.new(0, 1, 0)
						seg.CFrame = CFrame.lookAt(prevPos:Lerp(pos, 0.5), pos)
						seg.Parent = folder
					end
				end
				prevPos = pos
			end
		end

		local function getBridgeFallbackPoints(room: Instance, entrancePos: Vector3?, doorPos: Vector3): { Vector3 }
			local assets = room:FindFirstChild("Assets")
			if not assets then return {} end
			local bridges = {}
			for _, child in ipairs(assets:GetChildren()) do
				if child.Name == "Bridge" and child:IsA("Model") then
					local sum = Vector3.zero
					local count = 0
					local topY = -math.huge
					local longestPart: BasePart? = nil
					local longestLen = 0
					for _, desc in ipairs(child:GetDescendants()) do
						if desc.Name == "WallAlt" and desc:IsA("BasePart") then
							sum += desc.Position
							count += 1
							topY = math.max(topY, desc.Position.Y + desc.Size.Y * 0.5)
							local hMax = math.max(desc.Size.X, desc.Size.Z)
							if hMax > longestLen then
								longestLen = hMax
								longestPart = desc
							end
						end
					end
					if count > 0 and longestPart then
						local center = sum / count
						local mid = Vector3.new(center.X, topY + 1.2, center.Z)
						local axis = (longestPart.Size.X >= longestPart.Size.Z)
						and longestPart.CFrame.RightVector
						or longestPart.CFrame.LookVector
						local half = longestLen * 0.45
						local pA = mid - axis * half
						local pB = mid + axis * half
						if entrancePos and (pB - entrancePos).Magnitude < (pA - entrancePos).Magnitude then
							pA, pB = pB, pA
						elseif not entrancePos and (pB - doorPos).Magnitude > (pA - doorPos).Magnitude then
							pA, pB = pB, pA
						end
						local distKey = entrancePos and (mid - entrancePos).Magnitude or -(mid - doorPos).Magnitude
						table.insert(bridges, { dist = distKey, a = pA, m = mid, b = pB })
					end
				end
			end
			table.sort(bridges, function(x, y) return x.dist < y.dist end)
			local pts = {}
			for _, b in ipairs(bridges) do
				table.insert(pts, b.a)
				table.insert(pts, b.m)
				table.insert(pts, b.b)
			end
			if #pts > 0 then
				table.insert(pts, doorPos - Vector3.new(0, 3.5, 0))
			end
			return pts
		end

		local function buildRoomPath(room: Instance)
			if HubUnloaded or Library.Unloaded or not (Toggles.ShowPath and Toggles.ShowPath.Value) then return end
			if not room.Parent or not SeekPath then return end

			local curRoomNum = tonumber(LocalPlayer:GetAttribute("CurrentRoom"))
			local isPlayerInRoom = curRoomNum ~= nil and room.Name == tostring(curRoomNum)
			local existingFolder = SeekPath:FindFirstChild(getFolderName(room))
			if existingFolder and not (isPlayerInRoom and existingFolder:GetAttribute("FallbackOnly")) then
				return
			end
			if inFlightRooms[room] and not isPlayerInRoom then
				return
			end

			local myGlobal = globalToken
			local myRoomTok = (activeTokens[room] or 0) + 1
			activeTokens[room] = myRoomTok

			task.spawn(function()
				inFlightRooms[room] = true
				local function runBuild()
					local waited = 0
					while room.Parent and not isHaltRoom(room) and waited < 2 do
						waited += task.wait(0.1)
					end
					if HubUnloaded or Library.Unloaded or myGlobal ~= globalToken or activeTokens[room] ~= myRoomTok then return end
					if not isHaltRoom(room) or not (Toggles.ShowPath and Toggles.ShowPath.Value) then return end

					local readyWaited = 0
					while room.Parent and room:GetAttribute("LoadModulesReady") ~= true and readyWaited < 3 do
						readyWaited += task.wait(0.1)
					end
					if HubUnloaded or Library.Unloaded or myGlobal ~= globalToken or activeTokens[room] ~= myRoomTok or not room.Parent then return end

					local door = room:FindFirstChild("Door")
					local doorWaited = 0
					while room.Parent and (not door or not door:FindFirstChild("Door")) and doorWaited < 2 do
						doorWaited += task.wait(0.1)
						door = room:FindFirstChild("Door")
					end
					if HubUnloaded or Library.Unloaded or myGlobal ~= globalToken or activeTokens[room] ~= myRoomTok or not room.Parent then return end

					local doorPart = door and door:FindFirstChild("Door")
					if not doorPart or not doorPart:IsA("BasePart") then return end

					local entrance = room:FindFirstChild("RoomEntrance")
					local entrancePos = (entrance and entrance:IsA("BasePart")) and entrance.Position or nil

					local candidates: { Vector3 } = {}
					local char = LocalPlayer.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					if isPlayerInRoom and hrp and hrp:IsA("BasePart") and (hrp.Position - doorPart.Position).Magnitude < 350 then
						table.insert(candidates, hrp.Position)
					end
					if entrancePos then
						local flat = (doorPart.Position - entrancePos) * Vector3.new(1, 0, 1)
						local dirUnit = (flat.Magnitude > 0.01) and flat.Unit or Vector3.new(0, 0, -1)
						table.insert(candidates, entrancePos + dirUnit * 14 - Vector3.new(0, 7, 0))

						local partsFolder = room:FindFirstChild("Parts")
						local bestFloor: BasePart? = nil
						local bestDist = math.huge
						if partsFolder then
							for _, child in ipairs(partsFolder:GetChildren()) do
								if child.Name == "Floor" and child:IsA("BasePart") then
									local d = (child.Position - entrancePos).Magnitude
									if d < bestDist then
										bestDist = d
										bestFloor = child
									end
								end
							end
						end
						if bestFloor then
							table.insert(candidates, bestFloor.Position + Vector3.new(0, bestFloor.Size.Y * 0.5 + 1.5, 0))
						end
					end
					if not isPlayerInRoom and hrp and hrp:IsA("BasePart") and (hrp.Position - doorPart.Position).Magnitude < 350 then
						table.insert(candidates, hrp.Position)
					end

					local bestWaypoints: { Vector3 }? = nil
					for _ = 1, 4 do
						if HubUnloaded or Library.Unloaded or myGlobal ~= globalToken or activeTokens[room] ~= myRoomTok or not room.Parent then
							return
						end
						if not (Toggles.ShowPath and Toggles.ShowPath.Value) then return end

						for _, startPos in ipairs(candidates) do
							local p = PathfindingService:CreatePath({
								AgentRadius = 2,
								AgentHeight = 5,
								AgentCanJump = false,
								WaypointSpacing = 6,
							})
							local ok = pcall(p.ComputeAsync, p, startPos, doorPart.Position)
							local wps = (ok and p.Status == Enum.PathStatus.Success) and p:GetWaypoints() or nil
							pcall(p.Destroy, p)
							if wps and #wps >= 2 then
								local pts = table.create(#wps)
								for i, wp in ipairs(wps) do
									pts[i] = wp.Position
								end
								bestWaypoints = pts
								break
							end
						end
						if bestWaypoints then break end
						task.wait(0.4)
					end

					if HubUnloaded or Library.Unloaded or myGlobal ~= globalToken or activeTokens[room] ~= myRoomTok or not room.Parent then
						return
					end
					if not (Toggles.ShowPath and Toggles.ShowPath.Value) then return end

					local usedFallback = false
					if not bestWaypoints then
						local fallback = getBridgeFallbackPoints(room, entrancePos, doorPart.Position)
						if #fallback > 0 then
							bestWaypoints = fallback
							usedFallback = true
						end
					end

					if bestWaypoints then
						renderPoints(room, bestWaypoints, usedFallback)
					end
				end
				runBuild()
				if activeTokens[room] == myRoomTok then
					inFlightRooms[room] = nil
				end
			end)
		end

		function HaltPathCtrl.Refresh()
			local rooms = workspace:FindFirstChild("CurrentRooms")
			if not rooms then return end
			for _, room in ipairs(rooms:GetChildren()) do
				buildRoomPath(room)
			end
		end

		function HaltPathCtrl.Clear()
			globalToken += 1
			table.clear(activeTokens)
			table.clear(inFlightRooms)
			if SeekPath then
				for _, child in ipairs(SeekPath:GetChildren()) do
					if string.sub(child.Name, 1, 9) == "HaltPath_" then
						child:Destroy()
					end
				end
			end
		end

		function HaltPathCtrl.Cleanup()
			HaltPathCtrl.Clear()
			for _, c in ipairs(roomConns) do
				pcall(function() c:Disconnect() end)
			end
			table.clear(roomConns)
		end

		local boundRooms: Instance? = nil
		local function bindRoomsFolder(rooms: Instance?)
			if not rooms or boundRooms == rooms then return end
			boundRooms = rooms
			table.insert(roomConns, rooms.ChildAdded:Connect(function(room)
				if not HubUnloaded and not Library.Unloaded and Toggles.ShowPath and Toggles.ShowPath.Value then
					buildRoomPath(room)
				end
			end))
			table.insert(roomConns, rooms.ChildRemoved:Connect(function(room)
				clearRoomPath(room)
				activeTokens[room] = nil
			end))
		end

		bindRoomsFolder(workspace:FindFirstChild("CurrentRooms"))
		table.insert(roomConns, workspace.ChildAdded:Connect(function(child)
			if child.Name == "CurrentRooms" then
				bindRoomsFolder(child)
				if not HubUnloaded and not Library.Unloaded and Toggles.ShowPath and Toggles.ShowPath.Value then
					HaltPathCtrl.Refresh()
				end
			end
		end))
		table.insert(roomConns, LocalPlayer:GetAttributeChangedSignal("CurrentRoom"):Connect(function()
			if not HubUnloaded and not Library.Unloaded and Toggles.ShowPath and Toggles.ShowPath.Value then
				HaltPathCtrl.Refresh()
			end
		end))
	end

	local NestAnchorPathCtrl = {}
	do
		local FOLDER_NAME = "NestAnchorPath"
		local CONSOLE_KEY = "CONSOLE"
		local nestConns: { RBXScriptConnection } = {}
		local anchorWatchConns: { RBXScriptConnection } = {}
		local boundHintInst: Instance? = nil
		local cacheRebuildQueued = false
		local precomputeToken = 0
		local rerouteToken = 0
		local precomputeState: "idle" | "running" | "done" = "idle"
		local reroutingTarget: any = nil
		local lastRerouteFailAt = 0
		local lastStepAt = 0
		local lastRenderedTarget: any = nil
		local lastRenderedIdx = -1

		local cachedNest: Instance? = nil
		local cachedAnchors: { Model } = {}
		local cachedConsole: Instance? = nil
		local cachedDrawbridgeParts: { BasePart } = {}
		local cachedVines: { Instance } = {}
		local consoleDone = false
		local cachedLadders: { { model: Model, bot: Vector3, top: Vector3 } } = {}
		local cachedGraphNodes: { Vector3 } = {}
		local cachedGraphAdj: { [number]: { { to: number, w: number } } } = {}
		local graphBuilt = false
		local precomputedRoutes: { [any]: { { pos: Vector3, lift: number } } } = {}
		local cachedOpenSpot: { [any]: Vector3 } = {}

		local function destroyNestFolder()
			local existing = SeekPath and SeekPath:FindFirstChild(FOLDER_NAME)
			if existing then
				existing:Destroy()
			end
		end

		local function clearWatchers()
			for _, c in ipairs(anchorWatchConns) do
				pcall(function() c:Disconnect() end)
			end
			table.clear(anchorWatchConns)
		end

		local function resetNestCache()
			clearWatchers()
			boundHintInst = nil
			cacheRebuildQueued = false
			precomputeToken += 1
			rerouteToken += 1
			precomputeState = "idle"
			reroutingTarget = nil
			lastRerouteFailAt = 0
			cachedNest = nil
			cachedConsole = nil
			consoleDone = false
			lastRenderedTarget = nil
			lastRenderedIdx = -1
			table.clear(cachedAnchors)
			table.clear(cachedDrawbridgeParts)
			table.clear(cachedVines)
			table.clear(cachedLadders)
			table.clear(cachedGraphNodes)
			table.clear(cachedGraphAdj)
			table.clear(precomputedRoutes)
			table.clear(cachedOpenSpot)
			graphBuilt = false
		end

		local function findNestRoom(): Instance?
			local rooms = workspace:FindFirstChild("CurrentRooms")
			if not rooms then return nil end
			local curNum = LocalPlayer:GetAttribute("CurrentRoom")
			if curNum == nil then return nil end
			local r = rooms:FindFirstChild(tostring(curNum))
			if r and (r:GetAttribute("RawName") == "Mines_Nest" or r.Name == "150" or r.Name == "50" or r:FindFirstChild("_NestHandler") ~= nil) then
				return r
			end
			return nil
		end

		local function makeNestRayParams(nest: Instance): RaycastParams
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.RespectCanCollide = true
			local filter: { Instance } = {}
			if LocalPlayer.Character then
				table.insert(filter, LocalPlayer.Character)
			end
			if SeekPath then
				table.insert(filter, SeekPath)
			end
			local nh = nest:FindFirstChild("_NestHandler")
			if nh then
				table.insert(filter, nh)
			end
			for _, v in ipairs(cachedVines) do
				if v.Parent then
					table.insert(filter, v)
				end
			end
			rp.FilterDescendantsInstances = filter
			return rp
		end

		local function findOpenLadderEnd(posAtEnd: Vector3, pivCF: CFrame, rayParams: RaycastParams): Vector3
			local rawDirs = {
				pivCF.LookVector,
				-pivCF.LookVector,
				pivCF.RightVector,
				-pivCF.RightVector,
				Vector3.xAxis,
				-Vector3.xAxis,
				Vector3.zAxis,
				-Vector3.zAxis,
			}
			for _, rawDir in ipairs(rawDirs) do
				local flat = Vector3.new(rawDir.X, 0, rawDir.Z)
				if flat.Magnitude > 0.01 then
					local d = flat.Unit
					if not workspace:Raycast(posAtEnd, d * 3.5, rayParams) then
						local sidePos = posAtEnd + d * 3.5
						local floorHit = workspace:Raycast(sidePos + Vector3.new(0, 1.5, 0), Vector3.new(0, -7, 0), rayParams)
						if floorHit then
							return floorHit.Position + Vector3.new(0, 1, 0)
						end
					end
				end
			end
			return posAtEnd
		end

		local function snapToFloor(pos: Vector3, rayParams: RaycastParams): Vector3
			local hit = workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0), rayParams)
			if hit then
				return Vector3.new(pos.X, hit.Position.Y + 0.6, pos.Z)
			end
			return pos - Vector3.new(0, 1.2, 0)
		end

		local function renderPoints(nest: Instance, points: { { pos: Vector3, lift: number } })
			if HubUnloaded or Library.Unloaded or not SeekPath or not SeekPath.Parent then return end
			if not (Toggles.ShowPath and Toggles.ShowPath.Value) or not nest.Parent then return end
			if #points == 0 then return end

			destroyNestFolder()
			local folder = Instance.new("Folder")
			folder.Name = FOLDER_NAME
			folder.Parent = SeekPath

			local prevPos: Vector3? = nil
			for _, item in ipairs(points) do
				local pos = item.pos + Vector3.new(0, item.lift, 0)
				local marker = Instance.new("Part")
				marker.Size = Vector3.new(0.8, 0.8, 0.8)
				marker.Anchored = true
				marker.Shape = Enum.PartType.Ball
				marker.Position = pos
				marker.CanCollide = false
				marker.CanQuery = false
				marker.CanTouch = false
				marker.Material = Enum.Material.Neon
				marker.Color = Color3.new(0, 1, 0)
				marker.Parent = folder

				if prevPos then
					local diff = pos - prevPos
					local dist = diff.Magnitude
					if dist > 0.25 and dist < 250 then
						local dir = diff.Unit
						local upVec = (math.abs(dir.Y) > 0.98) and Vector3.zAxis or Vector3.yAxis
						local seg = Instance.new("Part")
						seg.Size = Vector3.new(0.22, 0.14, dist)
						seg.Anchored = true
						seg.CanCollide = false
						seg.CanQuery = false
						seg.CanTouch = false
						seg.Material = Enum.Material.Neon
						seg.Transparency = 0.3
						seg.Color = Color3.new(0, 1, 0)
						seg.CFrame = CFrame.lookAt(prevPos:Lerp(pos, 0.5), pos, upVec)
						seg.Parent = folder
					end
				end
				prevPos = pos
			end
		end

		local function getActiveAnchorCode(): string?
			local pg = LocalPlayer:FindFirstChild("PlayerGui")
			local mui = pg and pg:FindFirstChild("MainUI")
			local hint = mui and mui:FindFirstChild("AnchorHintFrame")
			if hint and hint:IsA("GuiObject") and hint.Visible then
				local ac = hint:FindFirstChild("AnchorCode")
				if ac and ac:IsA("TextLabel") then
					local txt = string.gsub(ac.Text, "%s+", "")
					if txt ~= "" then
						return txt
					end
				end
			end
			return nil
		end

		local function getAnchorLabel(anchor: Model): string
			local sign = anchor:FindFirstChild("Sign")
			local lbl = sign and sign:FindFirstChild("TextLabel")
			return (lbl and lbl:IsA("TextLabel")) and string.gsub(lbl.Text, "%s+", "") or ""
		end

		local function isDrawbridgeLowered(): boolean
			for _, bm in ipairs(cachedDrawbridgeParts) do
				if bm.Parent and math.abs(bm.CFrame.UpVector.Y) > 0.7 then
					return true
				end
			end
			return false
		end

		local function getTargetCandidates(target: any): { Vector3 }
			if target == CONSOLE_KEY then
				if not cachedConsole or not cachedConsole.Parent then
					return {}
				end
				local piv = cachedConsole:IsA("PVInstance") and cachedConsole:GetPivot() or CFrame.new()
				local distZ, distX = 7, 10
				if cachedConsole:IsA("Model") then
					local okB, cf, size = pcall(cachedConsole.GetBoundingBox, cachedConsole)
					if okB then
						piv = cf
						distZ = math.max(5, size.Z * 0.5 + 3.5)
						distX = math.max(5, size.X * 0.5 + 3.5)
					end
				elseif cachedConsole:IsA("BasePart") then
					distZ = math.max(5, cachedConsole.Size.Z * 0.5 + 3.5)
					distX = math.max(5, cachedConsole.Size.X * 0.5 + 3.5)
				end
				local list = {
					piv.Position - piv.LookVector * distZ,
					piv.Position + piv.LookVector * distZ,
					piv.Position + piv.RightVector * distX,
					piv.Position - piv.RightVector * distX,
				}
				local pr = cachedConsole:FindFirstChildWhichIsA("ProximityPrompt", true)
				local pPos = GetPromptPosition(pr)
				if pPos then
					local flat = (pPos - piv.Position) * Vector3.new(1, 0, 1)
					if flat.Magnitude > 0.1 then
						table.insert(list, 1, pPos + flat.Unit * 3)
					end
				end
				return list
			elseif typeof(target) == "Instance" and target:IsA("Model") then
				local piv = target:GetPivot()
				return {
					piv.Position + piv.LookVector * 5,
					piv.Position - piv.LookVector * 5,
					piv.Position + piv.RightVector * 5,
					piv.Position - piv.RightVector * 5,
				}
			end
			return {}
		end

		local function getFallbackOpenSpot(nest: Instance, target: any, rp: RaycastParams): Vector3?
			if cachedOpenSpot[target] then
				return cachedOpenSpot[target]
			end
			local cands = getTargetCandidates(target)
			if #cands == 0 then return nil end
			local origin: Vector3? = nil
			if target == CONSOLE_KEY and cachedConsole and cachedConsole:IsA("PVInstance") then
				origin = cachedConsole:GetPivot().Position + Vector3.new(0, 2, 0)
			elseif typeof(target) == "Instance" and target:IsA("Model") then
				origin = target:GetPivot().Position + Vector3.new(0, 2, 0)
			end
			if origin then
				for _, c in ipairs(cands) do
					local dir = c - Vector3.new(origin.X, c.Y, origin.Z)
					if dir.Magnitude < 0.1 or not workspace:Raycast(origin, Vector3.new(dir.X, 0, dir.Z), rp) then
						local fHit = workspace:Raycast(c + Vector3.new(0, 3, 0), Vector3.new(0, -10, 0), rp)
						if fHit then
							local spot = fHit.Position + Vector3.new(0, 1, 0)
							cachedOpenSpot[target] = spot
							return spot
						end
					end
				end
			end
			cachedOpenSpot[target] = cands[1]
			return cands[1]
		end

		local function ensureNestCache(nest: Instance)
			if cachedNest == nest and #cachedAnchors > 0 then
				return
			end
			resetNestCache()
			cachedNest = nest

			local nh = nest:FindFirstChild("_NestHandler")
			local anchorRoot: Instance = nh or nest

			for _, d in ipairs(nest:GetDescendants()) do
				if d.Name == "CuttableVines" then
					table.insert(cachedVines, d)
				end
			end

			local rp = makeNestRayParams(nest)

			for _, d in ipairs(anchorRoot:GetDescendants()) do
				if d.Name == "MinesAnchor" and d:IsA("Model") then
					table.insert(cachedAnchors, d)
					table.insert(anchorWatchConns, d:GetAttributeChangedSignal("Activated"):Connect(function()
						if not HubUnloaded and not Library.Unloaded and Toggles.ShowPath and Toggles.ShowPath.Value then
							lastRenderedTarget = nil
							lastRenderedIdx = -1
							NestAnchorPathCtrl.Refresh(true)
						end
					end))
				end
			end

			table.sort(cachedAnchors, function(a, b)
				return getAnchorLabel(a) < getAnchorLabel(b)
			end)

			local fallbackConsole: Instance? = nil
			for _, d in ipairs(nest:GetDescendants()) do
				local dn = d.Name
				if dn == "Ladder" and d:IsA("Model") then
					local okB, cf, size = pcall(d.GetBoundingBox, d)
					if okB and size.Y > 4 then
						local botRaw = Vector3.new(cf.Position.X, cf.Position.Y - size.Y * 0.5 + 1.5, cf.Position.Z)
						local topRaw = Vector3.new(cf.Position.X, cf.Position.Y + size.Y * 0.5 + 1.5, cf.Position.Z)
						table.insert(cachedLadders, {
							model = d,
							bot = findOpenLadderEnd(botRaw, cf, rp),
							top = findOpenLadderEnd(topRaw, cf, rp),
						})
					end
				elseif dn == "Console" and (d:IsA("Model") or d:IsA("BasePart")) then
					if d:FindFirstChild("MainPart") or d:FindFirstChildWhichIsA("ProximityPrompt", true) then
						cachedConsole = d
					elseif not fallbackConsole then
						fallbackConsole = d
					end
				elseif dn == "BridgeMain" and d:IsA("BasePart") then
					table.insert(cachedDrawbridgeParts, d)
				end
			end
			if not cachedConsole then
				cachedConsole = fallbackConsole
			end

			if cachedConsole then
				for _, d in ipairs(cachedConsole:GetDescendants()) do
					if d:IsA("ProximityPrompt") then
						table.insert(anchorWatchConns, d.Triggered:Connect(function()
							consoleDone = true
							destroyNestFolder()
							lastRenderedTarget = nil
						end))
					end
				end
			end
			for _, bm in ipairs(cachedDrawbridgeParts) do
				table.insert(anchorWatchConns, bm:GetPropertyChangedSignal("CFrame"):Connect(function()
					if isDrawbridgeLowered() then
						consoleDone = true
						destroyNestFolder()
						lastRenderedTarget = nil
					end
				end))
			end

			local function queueCacheRebuild()
				if cacheRebuildQueued or HubUnloaded or Library.Unloaded then return end
				cacheRebuildQueued = true
				task.delay(0.25, function()
					cacheRebuildQueued = false
					if HubUnloaded or Library.Unloaded then return end
					if Toggles.ShowPath and Toggles.ShowPath.Value and findNestRoom() == nest then
						resetNestCache()
						NestAnchorPathCtrl.Refresh(true)
					end
				end)
			end

			table.insert(anchorWatchConns, nest.DescendantAdded:Connect(function(d)
				if HubUnloaded or Library.Unloaded then return end
				local dn = d.Name
				if (dn == "MinesAnchor" and d:IsA("Model") and not table.find(cachedAnchors, d))
				or (dn == "Console" and not cachedConsole and (d:IsA("Model") or d:IsA("BasePart")))
				or ((dn == "Nodes" or (d.Parent and d.Parent.Name == "Nodes")) and #cachedGraphNodes == 0) then
					queueCacheRebuild()
				end
			end))
		end

		local function ensureTunnelGraph(nest: Instance)
			if graphBuilt and cachedNest == nest then
				return
			end
			table.clear(cachedGraphNodes)
			table.clear(cachedGraphAdj)

			local nh = nest:FindFirstChild("_NestHandler")
			local nodesFolder = nh and nh:FindFirstChild("Nodes")
			if nodesFolder then
				for _, ch in ipairs(nodesFolder:GetChildren()) do
					if ch:IsA("BasePart") then
						table.insert(cachedGraphNodes, ch.Position)
					end
				end
			end

			local ladderPairs = {}
			for _, lad in ipairs(cachedLadders) do
				table.insert(cachedGraphNodes, lad.bot + Vector3.new(0, 1.5, 0))
				local idxBot = #cachedGraphNodes
				table.insert(cachedGraphNodes, lad.top + Vector3.new(0, 1.5, 0))
				local idxTop = #cachedGraphNodes
				table.insert(ladderPairs, { idxBot, idxTop })
			end

			local nCount = #cachedGraphNodes
			for i = 1, nCount do
				cachedGraphAdj[i] = {}
			end

			local rp = makeNestRayParams(nest)
			local rayOps = 0
			for i = 1, nCount do
				if HubUnloaded or Library.Unloaded or cachedNest ~= nest then return end
				local pA = cachedGraphNodes[i]
				for j = i + 1, nCount do
					local pB = cachedGraphNodes[j]
					local diff = pB - pA
					if math.abs(diff.Y) <= 22 then
						local distSq = diff:Dot(diff)
						if distSq <= 4225 and distSq > 0.25 then
							rayOps += 1
							if not workspace:Raycast(pA, diff, rp) then
								local dist = math.sqrt(distSq)
								table.insert(cachedGraphAdj[i], { to = j, w = dist })
								table.insert(cachedGraphAdj[j], { to = i, w = dist })
							end
							if (rayOps % 160) == 0 then
								task.wait()
								if HubUnloaded or Library.Unloaded or cachedNest ~= nest then return end
							end
						end
					end
				end
			end

			for _, pair in ipairs(ladderPairs) do
				local a, b = pair[1], pair[2]
				local dist = (cachedGraphNodes[b] - cachedGraphNodes[a]).Magnitude + 5
				table.insert(cachedGraphAdj[a], { to = b, w = dist })
				table.insert(cachedGraphAdj[b], { to = a, w = dist })
			end
			graphBuilt = (#cachedGraphNodes > 0)
		end

		local function pickActiveTarget(hrpPos: Vector3): any
			local activeCode = getActiveAnchorCode()
			local fallbackA: Model? = nil
			local nearest: Model? = nil
			local nearestDist = math.huge
			local hasUnactivated = false

			for _, anchor in ipairs(cachedAnchors) do
				if anchor.Parent and anchor:GetAttribute("Activated") ~= true then
					hasUnactivated = true
					local code = getAnchorLabel(anchor)
					if activeCode and code == activeCode then
						return anchor
					end
					if code == "A" then
						fallbackA = anchor
					end
					local d = (anchor:GetPivot().Position - hrpPos).Magnitude
					if d < nearestDist then
						nearestDist = d
						nearest = anchor
					end
				end
			end
			if hasUnactivated then
				return fallbackA or nearest
			end
			if cachedConsole and cachedConsole.Parent and not consoleDone and not isDrawbridgeLowered() then
				return CONSOLE_KEY
			end
			return nil
		end

		local function tryNavPath(startPos: Vector3, endPos: Vector3, canJump: boolean): { Vector3 }?
			local p = PathfindingService:CreatePath({
				AgentRadius = 1,
				AgentHeight = 2.2,
				AgentCanJump = canJump,
				WaypointSpacing = 6,
			})
			local ok = pcall(p.ComputeAsync, p, startPos, endPos)
			local wps = (ok and p.Status == Enum.PathStatus.Success) and p:GetWaypoints() or nil
			pcall(p.Destroy, p)
			if wps and #wps >= 2 then
				local pts = table.create(#wps)
				for i, wp in ipairs(wps) do
					pts[i] = wp.Position
				end
				return pts
			end
			return nil
		end

		local function solveGraphFallback(nest: Instance, startPos: Vector3, targetPos: Vector3): { { pos: Vector3, lift: number } }?
			ensureTunnelGraph(nest)
			local baseCount = #cachedGraphNodes
			if baseCount == 0 then return nil end

			local startIdx = baseCount + 1
			local goalIdx = baseCount + 2
			local total = goalIdx

			local allPos = table.create(total)
			for i = 1, baseCount do
				allPos[i] = cachedGraphNodes[i]
			end
			allPos[startIdx] = startPos + Vector3.new(0, 1.5, 0)
			allPos[goalIdx] = targetPos + Vector3.new(0, 1.5, 0)

			local rp = makeNestRayParams(nest)
			local extraAdj: { [number]: { { to: number, w: number } } } = {}
			for i = 1, total do
				extraAdj[i] = {}
			end

			local function connectEndpoint(epIdx: number, isStart: boolean)
				local epPos = allPos[epIdx]
				local candidates = {}
				local bestAnyIdx: number? = nil
				local bestAnyDist = math.huge
				for i = 1, baseCount do
					local diff = cachedGraphNodes[i] - epPos
					local d = diff.Magnitude
					if math.abs(diff.Y) <= 24 and d < bestAnyDist then
						bestAnyDist = d
						bestAnyIdx = i
					end
					if math.abs(diff.Y) <= 22 and d <= 75 then
						table.insert(candidates, { idx = i, d = d })
					end
				end
				table.sort(candidates, function(a, b) return a.d < b.d end)
				local added = 0
				for _, c in ipairs(candidates) do
					local diff = cachedGraphNodes[c.idx] - epPos
					if not workspace:Raycast(epPos, diff, rp) then
						if isStart then
							table.insert(extraAdj[epIdx], { to = c.idx, w = c.d })
						else
							table.insert(extraAdj[c.idx], { to = epIdx, w = c.d })
						end
						added += 1
						if added >= 8 then break end
					end
				end
				if added == 0 and bestAnyIdx then
					local w = bestAnyDist + 500
					if isStart then
						table.insert(extraAdj[epIdx], { to = bestAnyIdx, w = w })
					else
						table.insert(extraAdj[bestAnyIdx], { to = epIdx, w = w })
					end
				end
			end

			connectEndpoint(startIdx, true)
			connectEndpoint(goalIdx, false)

			local distArr = table.create(total, math.huge)
			local prevArr = table.create(total, 0)
			local visited = table.create(total, false)
			distArr[startIdx] = 0

			for _ = 1, total do
				local u = 0
				local bestD = math.huge
				for i = 1, total do
					if not visited[i] and distArr[i] < bestD then
						bestD = distArr[i]
						u = i
					end
				end
				if u == 0 or u == goalIdx then break end
				visited[u] = true

				if u <= baseCount then
					for _, edge in ipairs(cachedGraphAdj[u]) do
						local alt = bestD + edge.w
						if alt < distArr[edge.to] then
							distArr[edge.to] = alt
							prevArr[edge.to] = u
						end
					end
				end
				for _, edge in ipairs(extraAdj[u]) do
					local alt = bestD + edge.w
					if alt < distArr[edge.to] then
						distArr[edge.to] = alt
						prevArr[edge.to] = u
					end
				end
			end

			if distArr[goalIdx] == math.huge then
				return nil
			end

			local rev = {}
			local cur = goalIdx
			while cur ~= 0 do
				table.insert(rev, cur)
				if cur == startIdx then break end
				cur = prevArr[cur]
			end
			if rev[#rev] ~= startIdx then return nil end

			local rawOut = {}
			for i = #rev, 1, -1 do
				local idx = rev[i]
				if idx == startIdx then
					table.insert(rawOut, { pos = snapToFloor(startPos + Vector3.new(0, 1, 0), rp), lift = 0 })
				elseif idx == goalIdx then
					table.insert(rawOut, { pos = snapToFloor(targetPos + Vector3.new(0, 1, 0), rp), lift = 0 })
				else
					table.insert(rawOut, { pos = snapToFloor(allPos[idx], rp), lift = 0 })
				end
			end

			local denseOut = {}
			for i = 1, #rawOut do
				local curr = rawOut[i]
				table.insert(denseOut, curr)
				if i < #rawOut then
					local nxt = rawOut[i + 1]
					local diff = nxt.pos - curr.pos
					local dist = diff.Magnitude
					if dist > 11 and math.abs(diff.Y) <= 12 then
						local steps = math.floor(dist / 8)
						for s = 1, steps - 1 do
							local midPos = curr.pos:Lerp(nxt.pos, s / steps)
							table.insert(denseOut, { pos = snapToFloor(midPos, rp), lift = 0 })
						end
					end
				end
			end
			return denseOut
		end

		local function computeTargetRoute(nest: Instance, startPos: Vector3, target: any): { { pos: Vector3, lift: number } }?
			local targets = getTargetCandidates(target)
			if #targets == 0 then return nil end

			for _, jump in ipairs({ false, true }) do
				for idx, tPos in ipairs(targets) do
					if jump and idx > 1 then break end
					local wps = tryNavPath(startPos, tPos, jump)
					if wps then
						local endPt = wps[#wps]
						cachedOpenSpot[target] = endPt + Vector3.new(0, 1, 0)
						local out = table.create(#wps)
						for i, p in ipairs(wps) do
							out[i] = { pos = p, lift = 0.6 }
						end
						return out
					end
				end
			end

			for _, lad in ipairs(cachedLadders) do
				local p1 = tryNavPath(startPos, lad.bot, false) or tryNavPath(startPos, lad.bot, true)
				if p1 then
					for _, tPos in ipairs(targets) do
						local p2 = tryNavPath(lad.top, tPos, false) or tryNavPath(lad.top, tPos, true)
						if p2 then
							cachedOpenSpot[target] = p2[#p2] + Vector3.new(0, 1, 0)
							local out = {}
							for _, p in ipairs(p1) do
								table.insert(out, { pos = p, lift = 0.6 })
							end
							for _, p in ipairs(p2) do
								table.insert(out, { pos = p, lift = 0.6 })
							end
							return out
						end
					end
				end
			end

			local rp = makeNestRayParams(nest)
			local goalSpot = getFallbackOpenSpot(nest, target, rp) or targets[1]
			return solveGraphFallback(nest, startPos, goalSpot)
		end

		local function sliceRouteForPlayer(route: { { pos: Vector3, lift: number } }, hrpPos: Vector3): (number, number)
			local bestIdx = 1
			local bestDist = math.huge
			for i, item in ipairs(route) do
				local d = (item.pos - hrpPos).Magnitude
				if d < bestDist then
					bestDist = d
					bestIdx = i
				end
			end
			if bestIdx < #route and bestIdx > 1 then
				bestIdx = math.min(#route, bestIdx + 1)
			end
			return bestIdx, bestDist
		end

		local function renderRouteFromIdx(nest: Instance, target: any, route: { { pos: Vector3, lift: number } }, startIdx: number, hrpPos: Vector3)
			local sliced = table.create((#route - startIdx) + 2)
			if startIdx > 1 or (route[startIdx].pos - hrpPos).Magnitude > 5 then
				table.insert(sliced, { pos = hrpPos - Vector3.new(0, 1.8, 0), lift = 0.6 })
			end
			for i = startIdx, #route do
				table.insert(sliced, route[i])
			end
			lastRenderedTarget = target
			lastRenderedIdx = startIdx
			renderPoints(nest, sliced)
		end

		local function buildSequenceOrder(firstTarget: any): { any }
			local seq = {}
			local seen = {}
			if firstTarget ~= nil then
				seen[firstTarget] = true
				table.insert(seq, firstTarget)
			end
			for _, anchor in ipairs(cachedAnchors) do
				if anchor.Parent and anchor:GetAttribute("Activated") ~= true and not seen[anchor] then
					seen[anchor] = true
					table.insert(seq, anchor)
				end
			end
			if cachedConsole and cachedConsole.Parent and not consoleDone and not seen[CONSOLE_KEY] then
				table.insert(seq, CONSOLE_KEY)
			end
			return seq
		end

		local function startPrecomputeAll(nest: Instance, hrpPos: Vector3, firstTarget: any)
			if precomputeState == "running" then return end
			precomputeState = "running"
			precomputeToken += 1
			local myTok = precomputeToken

			task.spawn(function()
				pcall(function()
					local seq = buildSequenceOrder(firstTarget)
					if #seq == 0 then
						return
					end

					local rp = makeNestRayParams(nest)
					local curStart = hrpPos

					for idx, target in ipairs(seq) do
						if HubUnloaded or Library.Unloaded or myTok ~= precomputeToken or not nest.Parent then
							return
						end
						if not precomputedRoutes[target] then
							local okPts, pts = pcall(computeTargetRoute, nest, curStart, target)
							if HubUnloaded or Library.Unloaded or myTok ~= precomputeToken or not nest.Parent then
								return
							end
							if okPts and pts and #pts > 0 then
								precomputedRoutes[target] = pts
								local char = LocalPlayer.Character
								local hrp = char and char:FindFirstChild("HumanoidRootPart")
								local curHrpPos = (hrp and hrp:IsA("BasePart")) and hrp.Position or hrpPos
								local activeNow = pickActiveTarget(curHrpPos)
								if activeNow == target and Toggles.ShowPath and Toggles.ShowPath.Value then
									local sIdx, sDist = sliceRouteForPlayer(pts, curHrpPos)
									if sDist <= 35 or lastRenderedTarget ~= target then
										renderRouteFromIdx(nest, target, pts, sIdx, curHrpPos)
									end
								end
							end
						end

						if idx == 1 then
							ensureTunnelGraph(nest)
						end
						curStart = getFallbackOpenSpot(nest, target, rp) or curStart
						task.wait()
					end
				end)

				if myTok == precomputeToken then
					precomputeState = "done"
				end
			end)
		end

		local function bindHintUI()
			local pg = LocalPlayer:FindFirstChild("PlayerGui")
			local mui = pg and pg:FindFirstChild("MainUI")
			local hint = mui and mui:FindFirstChild("AnchorHintFrame")
			if not hint or boundHintInst == hint then return end
			boundHintInst = hint
			table.insert(anchorWatchConns, hint:GetPropertyChangedSignal("Visible"):Connect(function()
				if not HubUnloaded and not Library.Unloaded and Toggles.ShowPath and Toggles.ShowPath.Value then
					lastRenderedTarget = nil
					lastRenderedIdx = -1
					NestAnchorPathCtrl.Refresh(true)
				end
			end))
			local ac = hint:FindFirstChild("AnchorCode")
			if ac and ac:IsA("TextLabel") then
				table.insert(anchorWatchConns, ac:GetPropertyChangedSignal("Text"):Connect(function()
					if not HubUnloaded and not Library.Unloaded and Toggles.ShowPath and Toggles.ShowPath.Value then
						lastRenderedTarget = nil
						lastRenderedIdx = -1
						NestAnchorPathCtrl.Refresh(true)
					end
				end))
			end
		end

		function NestAnchorPathCtrl.Refresh(force: boolean?)
			if HubUnloaded or Library.Unloaded or not (Toggles.ShowPath and Toggles.ShowPath.Value) then
				return
			end
			if Camera and (Camera:FindFirstChild("MinecartRig") or Camera:FindFirstChild("MinecartRigOld")) then
				return
			end
			local nest = findNestRoom()
			if not nest then
				destroyNestFolder()
				if cachedNest then resetNestCache() end
				return
			end
			if nest:GetAttribute("LoadModulesReady") ~= true then
				return
			end

			ensureNestCache(nest)
			bindHintUI()

			local char = LocalPlayer.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if not hrp or not hrp:IsA("BasePart") then return end

			local hrpPos = hrp.Position
			local activeTarget = pickActiveTarget(hrpPos)
			if not activeTarget then
				destroyNestFolder()
				lastRenderedTarget = nil
				lastRenderedIdx = -1
				return
			end

			local cachedRoute = precomputedRoutes[activeTarget]
			if cachedRoute and #cachedRoute > 0 then
				local sIdx, sDist = sliceRouteForPlayer(cachedRoute, hrpPos)
				if sDist <= 28 then
					if force or lastRenderedTarget ~= activeTarget or math.abs(sIdx - lastRenderedIdx) >= 2
					or not (SeekPath and SeekPath:FindFirstChild(FOLDER_NAME)) then
						renderRouteFromIdx(nest, activeTarget, cachedRoute, sIdx, hrpPos)
					end
					return
				end
				if reroutingTarget ~= activeTarget and (force or (os.clock() - lastRerouteFailAt) >= 1.5) then
					if lastRenderedTarget ~= activeTarget or not (SeekPath and SeekPath:FindFirstChild(FOLDER_NAME)) then
						renderRouteFromIdx(nest, activeTarget, cachedRoute, sIdx, hrpPos)
					end
					rerouteToken += 1
					local myReroute = rerouteToken
					reroutingTarget = activeTarget
					task.spawn(function()
						local okPts, pts = pcall(computeTargetRoute, nest, hrpPos, activeTarget)
						if reroutingTarget == activeTarget then
							reroutingTarget = nil
						end
						if HubUnloaded or Library.Unloaded or myReroute ~= rerouteToken or not nest.Parent then return end
						if not (Toggles.ShowPath and Toggles.ShowPath.Value) then return end
						if okPts and pts and #pts > 0 then
							precomputedRoutes[activeTarget] = pts
							local curHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
							local curPos = (curHrp and curHrp:IsA("BasePart")) and curHrp.Position or hrpPos
							if pickActiveTarget(curPos) == activeTarget then
								local newIdx = sliceRouteForPlayer(pts, curPos)
								renderRouteFromIdx(nest, activeTarget, pts, newIdx, curPos)
							end
						else
							lastRerouteFailAt = os.clock()
						end
					end)
				end
				return
			end

			if precomputeState == "idle" then
				startPrecomputeAll(nest, hrpPos, activeTarget)
			elseif precomputeState == "done" and reroutingTarget ~= activeTarget and (force or (os.clock() - lastRerouteFailAt) >= 1.5) then
				rerouteToken += 1
				local myReroute = rerouteToken
				reroutingTarget = activeTarget
				task.spawn(function()
					local okPts, pts = pcall(computeTargetRoute, nest, hrpPos, activeTarget)
					if reroutingTarget == activeTarget then
						reroutingTarget = nil
					end
					if HubUnloaded or Library.Unloaded or myReroute ~= rerouteToken or not nest.Parent then return end
					if not (Toggles.ShowPath and Toggles.ShowPath.Value) then return end
					if okPts and pts and #pts > 0 then
						precomputedRoutes[activeTarget] = pts
						local curHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
						local curPos = (curHrp and curHrp:IsA("BasePart")) and curHrp.Position or hrpPos
						if pickActiveTarget(curPos) == activeTarget then
							renderRouteFromIdx(nest, activeTarget, pts, 1, curPos)
						end
					else
						lastRerouteFailAt = os.clock()
					end
				end)
			end
		end

		function NestAnchorPathCtrl.Clear()
			rerouteToken += 1
			reroutingTarget = nil
			lastRerouteFailAt = 0
			lastRenderedTarget = nil
			lastRenderedIdx = -1
			destroyNestFolder()
		end

		function NestAnchorPathCtrl.Cleanup()
			NestAnchorPathCtrl.Clear()
			resetNestCache()
			for _, c in ipairs(nestConns) do
				pcall(function() c:Disconnect() end)
			end
			table.clear(nestConns)
		end

		table.insert(nestConns, LocalPlayer:GetAttributeChangedSignal("CurrentRoom"):Connect(function()
			if not HubUnloaded and not Library.Unloaded and Toggles.ShowPath and Toggles.ShowPath.Value then
				lastRenderedTarget = nil
				lastRenderedIdx = -1
				NestAnchorPathCtrl.Refresh(true)
			else
				destroyNestFolder()
			end
		end))

		table.insert(nestConns, RunService.Heartbeat:Connect(function()
			if HubUnloaded or Library.Unloaded or not (Toggles.ShowPath and Toggles.ShowPath.Value) then
				return
			end
			local now = os.clock()
			if (now - lastStepAt) < 0.45 then return end
			lastStepAt = now
			NestAnchorPathCtrl.Refresh(false)
		end))
	end

	local function FixBridge(v: Instance)
		if not v or not v.Parent or not v:IsA("Model") or v:FindFirstChild("BridgeBarrier") then
			return
		end
		local function placeFromChildren(): boolean
			if not v.Parent or v:FindFirstChild("BridgeBarrier") then
				return true
			end
			local flatBarrier: BasePart? = nil
			local tiltedBarrier: BasePart? = nil
			for _, i in ipairs(v:GetChildren()) do
				if i:IsA("BasePart") and i.Name == "PlayerBarrier" and i.Size.Y < 5 and i.Size.X > 10 then
					if math.abs(i.CFrame.UpVector.Y) > 0.95 then
						flatBarrier = i
					elseif not tiltedBarrier then
						tiltedBarrier = i
					end
				end
			end
			if not flatBarrier then
				return false
			end

			local topY = flatBarrier.Position.Y + flatBarrier.Size.Y * 0.5
			local mid = flatBarrier.Position
			if tiltedBarrier and (tiltedBarrier.Position - flatBarrier.Position).Magnitude < 20 then
				mid = (flatBarrier.Position + tiltedBarrier.Position) * 0.5
			end

			local rightXZ = Vector3.new(flatBarrier.CFrame.RightVector.X, 0, flatBarrier.CFrame.RightVector.Z)
			rightXZ = (rightXZ.Magnitude > 0.01) and rightXZ.Unit or Vector3.xAxis
			local zAxis = rightXZ:Cross(Vector3.yAxis)

			local Barrier = Instance.new("Part")
			Barrier.Name = "BridgeBarrier"
			Barrier.Size = Vector3.new(15, 0.5, 26)
			Barrier.CFrame = CFrame.fromMatrix(Vector3.new(mid.X, topY - 0.25, mid.Z), rightXZ, Vector3.yAxis, zAxis)
			Barrier.CollisionGroup = "Default"
			Barrier.Transparency = 0.5
			Barrier.Color = Color3.new(0.5, 0, 0.5)
			Barrier.Material = Enum.Material.ForceField
			Barrier.Anchored = true
			Barrier.CanCollide = true
			Barrier.Parent = v
			TrackedState.bridgeBarriers[Barrier] = true
			return true
		end

		if not placeFromChildren() then
			task.spawn(function()
				local waited = 0
				while v.Parent and not HubUnloaded and not Library.Unloaded
				and Toggles.FixBrokenBridge and Toggles.FixBrokenBridge.Value
				and not v:FindFirstChild("BridgeBarrier") and waited < 1.5 do
					waited += task.wait(0.1)
					if placeFromChildren() then
						return
					end
				end
			end)
		end
	end

	local OrigTargetCamDir: ((...any) -> ...any)? = nil
	local HookedMainGameTbl: { [string]: any }? = nil
	local function HookScreechCamera(mgTbl)
		if type(mgTbl) ~= "table" then return end
		task.spawn(function()
			for _ = 1, 50 do
				if HubUnloaded or Library.Unloaded then return end
				if typeof(mgTbl.targetCameraTowardsDirection) == "function" then
					if HookedMainGameTbl == mgTbl then return end
					if HookedMainGameTbl and OrigTargetCamDir then
						HookedMainGameTbl.targetCameraTowardsDirection = OrigTargetCamDir
					end
					HookedMainGameTbl = mgTbl
					local baseFn = mgTbl.targetCameraTowardsDirection
					OrigTargetCamDir = baseFn
					mgTbl.targetCameraTowardsDirection = function(...)
						if not HubUnloaded and not Library.Unloaded and Toggles.Screech and Toggles.Screech.Value then
							local callerSrc = (debug and debug.info) and debug.info(2, "s") or ""
							if type(callerSrc) == "string" and string.find(callerSrc, "Screech", 1, true) then
								return
							end
						end
						return baseFn(...)
					end
					return
				end
				task.wait(0.1)
			end
		end)
	end

	local ClientBypass = {
		hookFunc = ((typeof(hookfunction) == "function" and hookfunction)
		or (typeof(replaceclosure) == "function" and replaceclosure)
		or nil) :: ((...any) -> ...any)?,
		hookedFns = {} :: { [any]: { old: any, mod: Instance } },
		fallbackRenamed = {} :: { [Instance]: string },
		entityTableOrigs = {} :: { [any]: { tbl: { [string]: any }, origStuff: any } },
		disabledRemoteConns = {} :: { [RemoteEvent]: { [any]: boolean } },
		blockedPortraitIds = {} :: { [any]: boolean },
		seenPortraitIds = {} :: { [any]: boolean },
		activeShakeHandles = setmetatable({}, { __mode = "k" }) :: { [any]: boolean },
		origDreadFn = nil :: ((...any) -> ...any)?,
		origHasteFn = nil :: ((...any) -> ...any)?,
		hasteEntityName = nil :: string?,
		hasteChecked = false,
		origPortraitFn = nil :: ((...any) -> ...any)?,
		gimmickLightingTbl = nil :: { [string]: any }?,
		origAlmaAmount = nil :: ((...any) -> ...any)?,
		hookedCamShaker = nil :: { [string]: any }?,
		origShakeOnce = nil :: ((...any) -> ...any)?,
		origStartShake = nil :: ((...any) -> ...any)?,
		origShake = nil :: ((...any) -> ...any)?,
		lastFOV = 70,
		activeSkipCutsceneId = nil :: any,
		cachedEyeMain = nil :: GuiObject?,
		cachedEyeInput = nil :: GuiObject?,
		noopShake = setmetatable({}, {
			__index = function()
				return function() end
			end,
		}),
	}

	do
		local FloorCutsceneModules = {
			MinesFinale = true,
			SeekIntroMines = true,
			SeekIntroMines2 = true,
			GrumbleNestEnd = true,
			SewerSeekDrain = true,
			SewerSeekLower = true,
			EyestalkIntro = true,
			EyestalkOutro = true,
			BrambleIntro = true,
			GardenEnding = true,
			GardenEndingSequel = true,
		}

		table.insert(Connections, ReplicatedStorage.DescendantAdded:Connect(function(d)
			local dn = d.Name
			if dn == "FloorReplicated" or dn == "ClientRemote" or dn == "Haste" or dn == "_Haste" or dn == "EntityModel" then
				ClientBypass.hasteChecked = false
			end
		end))

		function ClientBypass.GetHasteEntityName()
			if ClientBypass.hasteEntityName ~= nil then
				return ClientBypass.hasteEntityName
			end
			if ClientBypass.hasteChecked then
				return nil
			end
			local floorRep = ReplicatedStorage:FindFirstChild("FloorReplicated")
			local cr = floorRep and floorRep:FindFirstChild("ClientRemote")
			if cr then
				ClientBypass.hasteChecked = true
			end
			local hasteMod = cr and (cr:FindFirstChild("Haste") or cr:FindFirstChild("_Haste"))
			local tmpl = hasteMod and hasteMod:FindFirstChild("EntityModel")
			if tmpl and tmpl.Name ~= "" then
				ClientBypass.hasteEntityName = tmpl.Name
				return tmpl.Name
			end
			return nil
		end

		function ClientBypass.PruneDeadHooks()
			for fn, info in pairs(ClientBypass.hookedFns) do
				if info.mod and not info.mod:IsDescendantOf(game) then
					ClientBypass.hookedFns[fn] = nil
				end
			end
			for inst in pairs(ClientBypass.fallbackRenamed) do
				if not inst or not inst.Parent or not inst:IsDescendantOf(game) then
					ClientBypass.fallbackRenamed[inst] = nil
				end
			end
		end

		function ClientBypass.SetRemoteEventBlocked(remote, blocked)
			if not remote or not remote:IsA("RemoteEvent") or not getcons then return end
			if blocked then
				local ok, cons = pcall(getcons, remote.OnClientEvent)
				if not ok or type(cons) ~= "table" then return end
				local saved = ClientBypass.disabledRemoteConns[remote]
				if not saved then
					saved = {}
					ClientBypass.disabledRemoteConns[remote] = saved
				end
				for _, con in ipairs(cons) do
					if con.Enabled ~= false and con.Disable then
						pcall(con.Disable, con)
						saved[con] = true
					end
				end
			else
				local saved = ClientBypass.disabledRemoteConns[remote]
				if saved then
					for con in pairs(saved) do
						if con.Enable then
							pcall(con.Enable, con)
						end
					end
					ClientBypass.disabledRemoteConns[remote] = nil
				end
			end
		end

		function ClientBypass.RestoreAllRemoteConns()
			for _, saved in pairs(ClientBypass.disabledRemoteConns) do
				for con in pairs(saved) do
					if con.Enable then
						pcall(con.Enable, con)
					end
				end
			end
			table.clear(ClientBypass.disabledRemoteConns)
		end

		function ClientBypass.FadeAllActiveShakes()
			for handle in pairs(ClientBypass.activeShakeHandles) do
				if type(handle) == "table" and typeof(handle.StartFadeOut) == "function" then
					pcall(handle.StartFadeOut, handle, 0)
				end
				ClientBypass.activeShakeHandles[handle] = nil
			end
		end

		function ClientBypass.HookCamShaker(mgTbl)
			if type(mgTbl) ~= "table" then return end
			task.spawn(function()
				for _ = 1, 50 do
					if HubUnloaded or Library.Unloaded then return end
					local cs = mgTbl.camShaker
					if type(cs) == "table" and typeof(cs.ShakeOnce) == "function" then
						if ClientBypass.hookedCamShaker == cs then return end
						if ClientBypass.hookedCamShaker then
							if ClientBypass.origShakeOnce then
								ClientBypass.hookedCamShaker.ShakeOnce = ClientBypass.origShakeOnce
							end
							if ClientBypass.origStartShake then
								ClientBypass.hookedCamShaker.StartShake = ClientBypass.origStartShake
							end
							if ClientBypass.origShake then
								ClientBypass.hookedCamShaker.Shake = ClientBypass.origShake
							end
						end
						ClientBypass.hookedCamShaker = cs
						local baseOnce = cs.ShakeOnce
						local baseStart = typeof(cs.StartShake) == "function" and cs.StartShake or nil
						local baseShake = typeof(cs.Shake) == "function" and cs.Shake or nil
						ClientBypass.origShakeOnce = baseOnce
						ClientBypass.origStartShake = baseStart
						ClientBypass.origShake = baseShake

						cs.ShakeOnce = function(...)
							if not HubUnloaded and not Library.Unloaded and Toggles.NoCamShake and Toggles.NoCamShake.Value then
								return ClientBypass.noopShake
							end
							return baseOnce(...)
						end

						if baseStart then
							cs.StartShake = function(...)
								if not HubUnloaded and not Library.Unloaded and Toggles.NoCamShake and Toggles.NoCamShake.Value then
									return ClientBypass.noopShake
								end
								local handle = baseStart(...)
								if handle ~= nil then
									ClientBypass.activeShakeHandles[handle] = true
								end
								return handle
							end
						end

						if baseShake then
							cs.Shake = function(...)
								if not HubUnloaded and not Library.Unloaded and Toggles.NoCamShake and Toggles.NoCamShake.Value then
									return ClientBypass.noopShake
								end
								local handle = baseShake(...)
								if handle ~= nil then
									ClientBypass.activeShakeHandles[handle] = true
								end
								return handle
							end
						end
						return
					end
					task.wait(0.1)
				end
			end)
		end

		function ClientBypass.HookGimmickLighting()
			if ClientBypass.gimmickLightingTbl or not Require then return end
			local floorRep = ReplicatedStorage:FindFirstChild("FloorReplicated")
			local glMod = floorRep and floorRep:FindFirstChild("GimmickLighting")
			if not glMod or not glMod:IsA("ModuleScript") then return end
			local ok, tbl = pcall(Require, glMod)
			if ok and type(tbl) == "table" and typeof(tbl.AlmaAmount) == "function" then
				ClientBypass.gimmickLightingTbl = tbl
				local origAlmaAmount = tbl.AlmaAmount
				ClientBypass.origAlmaAmount = origAlmaAmount
				local wrapper = function(selfRoom, ...)
					if not HubUnloaded and not Library.Unloaded and Toggles.AntiAlma and Toggles.AntiAlma.Value then
						return 0
					end
					return origAlmaAmount(selfRoom, ...)
				end
				local hf = ClientBypass.hookFunc
				if hf then
					local okHook, res = pcall(hf, origAlmaAmount, wrapper)
					if okHook and type(res) == "function" then
						origAlmaAmount = res
						ClientBypass.hookedFns[tbl.AlmaAmount] = { old = origAlmaAmount, mod = glMod }
						return
					end
				end
				tbl.AlmaAmount = wrapper
			end
		end

		function ClientBypass.InstallFnHook(modScript, toggleKey, mode, origName)
			if not modScript or not modScript:IsA("ModuleScript") then
				return false, nil
			end
			local hf = ClientBypass.hookFunc
			if Require and hf then
				local okReq, fn = pcall(Require, modScript)
				if okReq and type(fn) == "function" then
					local existing = ClientBypass.hookedFns[fn]
					if existing then
						return true, existing.old
					end
					local oldFn
					local modLabel = origName or modScript.Name
					local wrapper
					if mode == "dread" then
						wrapper = function(arg1, arg2, ...)
							if not HubUnloaded and not Library.Unloaded and Toggles[toggleKey] and Toggles[toggleKey].Value then
								if arg2 == "clear" then
									return oldFn(arg1, arg2, ...)
								end
								return
							end
							return oldFn(arg1, arg2, ...)
						end
					elseif mode == "haste" then
						wrapper = function(arg1, arg2, ...)
							if not HubUnloaded and not Library.Unloaded and Toggles[toggleKey] and Toggles[toggleKey].Value then
								if arg2 then
									return oldFn(arg1, arg2, ...)
								end
								return
							end
							return oldFn(arg1, arg2, ...)
						end
					elseif mode == "surge" then
						wrapper = function(arg1, arg2, ...)
							if not HubUnloaded and not Library.Unloaded and Toggles[toggleKey] and Toggles[toggleKey].Value and arg2 then
								return
							end
							return oldFn(arg1, arg2, ...)
						end
					elseif mode == "portrait" then
						wrapper = function(arg1, arg2, ...)
							if typeof(arg2) == "table" then
								local op = arg2.op
								local id = arg2.id
								if op == "reset" then
									table.clear(ClientBypass.seenPortraitIds)
								elseif id ~= nil then
									if op == "spawn" or op == "stage" then
										ClientBypass.seenPortraitIds[id] = true
									elseif op == "clear" or op == "retire" then
										ClientBypass.seenPortraitIds[id] = nil
									end
								end
							end
							if not HubUnloaded and not Library.Unloaded and Toggles[toggleKey] and Toggles[toggleKey].Value then
								if typeof(arg2) == "table" then
									local op = arg2.op
									local id = arg2.id
									if op == "reset" then
										table.clear(ClientBypass.blockedPortraitIds)
										return oldFn(arg1, arg2, ...)
									end
									if op == "spawn" and (arg2.kind == "Portrait" or arg2.kind == "Mimic") then
										if id then
											ClientBypass.blockedPortraitIds[id] = true
										end
										return
									end
									if op == "stage" and arg2.name == "Clear" then
										return oldFn(arg1, arg2, ...)
									end
									if id and ClientBypass.blockedPortraitIds[id] then
										if op == "clear" or op == "retire" then
											ClientBypass.blockedPortraitIds[id] = nil
										end
										return
									end
									if op == "stage" and (arg2.name == "Haunt" or arg2.name == "Focus" or arg2.name == "Convert") then
										return
									end
								end
							end
							return oldFn(arg1, arg2, ...)
						end
					elseif mode == "skipcutscene" then
						wrapper = function(arg1, arg2, ...)
							if arg2 == "Open" then
								ClientBypass.activeSkipCutsceneId = (...)
							elseif arg2 == "Skip" or arg2 == "Close" then
								ClientBypass.activeSkipCutsceneId = nil
							end
							local res = table.pack(oldFn(arg1, arg2, ...))
							if not HubUnloaded and not Library.Unloaded and Toggles[toggleKey] and Toggles[toggleKey].Value and arg2 == "Open" then
								local id = ...
								if id ~= nil then
									local remote = modScript:FindFirstChild("Remote")
									if remote and remote:IsA("RemoteEvent") then
										task.defer(pcall, remote.FireServer, remote, id, true)
									end
								end
							end
							return table.unpack(res, 1, res.n)
						end
					elseif mode == "nocutscene" then
						wrapper = function(arg1, ...)
							if not HubUnloaded and not Library.Unloaded and Toggles[toggleKey] and Toggles[toggleKey].Value then
								if modLabel == "EyestalkIntro" then
									local targetChar = ...
									if typeof(targetChar) ~= "Instance" or not targetChar.Parent or not targetChar:IsA("PVInstance") then
										return
									end
									local ec = workspace:FindFirstChild("_EyestalkCutscene", true)
									if ec then
										ec.Parent = nil
									end
									if type(arg1) == "table" and typeof(arg1.targetCameraTowardsDirection) == "function" then
										pcall(arg1.targetCameraTowardsDirection, targetChar:GetPivot().LookVector)
									end
								elseif modLabel == "EyestalkOutro" then
									pcall(function()
										local fr = ReplicatedStorage:FindFirstChild("FloorReplicated")
										local mus = fr and fr:FindFirstChild("Music")
										local ecMus = mus and mus:FindFirstChild("EyestalkChase")
										if ecMus and ecMus:IsA("Sound") then
											ecMus:Stop()
										end
									end)
								end
								if type(arg1) == "table" then
									arg1.stopcam = false
									arg1.freemouse = false
									if modLabel == "SeekIntroMines" or modLabel == "SeekIntroMines2" or modLabel == "EyestalkIntro" then
										arg1.chaseMove = true
										arg1.hideplayers = 1
									else
										arg1.hideplayers = 0
									end
									if modLabel == "EyestalkOutro" or modLabel == "BrambleIntro" or modLabel == "GardenEndingSequel"
									or string.sub(modLabel, 1, 14) == "PreRunCutscene" then
										arg1.fovtarget = ClientBypass.lastFOV or 70
										arg1.fovspring = ClientBypass.lastFOV or 70
									end
									local charInst = arg1.char
									if typeof(charInst) == "Instance" and charInst:IsA("Model") and charInst.PrimaryPart and not charInst:GetAttribute("Climbing") then
										charInst.PrimaryPart.Anchored = false
									end
									if typeof(arg1.crouch) == "function"
									and (modLabel == "GrumbleNestEnd" or modLabel == "SewerSeekDrain" or modLabel == "SewerSeekLower") then
										pcall(arg1.crouch, false)
									end
									if typeof(arg1.update) == "function" then
										pcall(arg1.update)
									end
								end
								if modLabel == "SeekIntroMines2" then
									local sc = workspace:FindFirstChild("_SeekCutscene", true)
									if sc then
										pcall(function()
											local wall = sc:FindFirstChild("Wall")
											if wall and wall:IsA("PVInstance") then wall:PivotTo(wall:GetPivot() + Vector3.new(0, -50, 0)) end
											local wb = sc:FindFirstChild("WallBroken")
											if wb and wb:IsA("PVInstance") then wb:PivotTo(wb:GetPivot() + Vector3.new(0, 50, 0)) end
											local obs = sc:FindFirstChild("Obstruction")
											if obs and obs:IsA("PVInstance") then obs:PivotTo(obs:GetPivot() + Vector3.new(0, 50, 0)) end
										end)
									end
								end
								local pg = LocalPlayer:FindFirstChild("PlayerGui")
								local mui = pg and pg:FindFirstChild("MainUI")
								if mui and mui:IsA("LayerCollector") and not mui.Enabled then
									mui.Enabled = true
								end
								return
							end
							return oldFn(arg1, ...)
						end
					elseif mode == "runnernodes" then
						wrapper = function(arg1, arg2, arg3, arg4, ...)
							local epochBefore = MinecartNodesCtrl.GetDecodeEpoch()
							local res = table.pack(oldFn(arg1, arg2, arg3, arg4, ...))
							if not HubUnloaded and not Library.Unloaded then
								task.defer(MinecartNodesCtrl.OnSendRunnerNodes, arg2, arg3, arg4, epochBefore)
							end
							return table.unpack(res, 1, res.n)
						end
					else
						wrapper = function(...)
							if not HubUnloaded and not Library.Unloaded then
								local blocked = (toggleKey == "A90") and IsA90Bypassed()
								or (Toggles[toggleKey] and Toggles[toggleKey].Value)
								if blocked then
									return
								end
							end
							return oldFn(...)
						end
					end

					local okHook, res = pcall(hf, fn, wrapper)
					if okHook and type(res) == "function" then
						oldFn = res
						ClientBypass.hookedFns[fn] = { old = oldFn, mod = modScript }
						return true, oldFn
					end
				end
			end
			return false, nil
		end

		function ClientBypass.HookSendRunnerNodes()
			if not RemoteListener then return end
			local mods = RemoteListener:FindFirstChild("Modules")
			local modScript = mods and mods:FindFirstChild("SendRunnerNodes")
			if modScript then
				ClientBypass.InstallFnHook(modScript, "ShowPath", "runnernodes", "SendRunnerNodes")
			end
		end

		function ClientBypass.HookSkipCutscene()
			local floorRep = ReplicatedStorage:FindFirstChild("FloorReplicated")
			local cr = floorRep and floorRep:FindFirstChild("ClientRemote")
			local skipMod = cr and cr:FindFirstChild("SkipCutscene")
			if skipMod and skipMod:IsA("ModuleScript") then
				ClientBypass.InstallFnHook(skipMod, "NoScenes", "skipcutscene", "SkipCutscene")
			end
		end

		function ClientBypass.ApplyEntityModule(modName, toggleKey, enabled)
			if not ClientModules then return end
			local em = ClientModules:FindFirstChild("EntityModules")
			if not em then return end
			local modScript = em:FindFirstChild(modName, true) or em:FindFirstChild("_" .. modName, true)
			if not modScript then return end

			if Require and modScript:IsA("ModuleScript") then
				if modScript.Name ~= modName then
					modScript.Name = modName
				end
				local okReq, tbl = pcall(Require, modScript)
				if okReq and type(tbl) == "table" and typeof(tbl.stuff) == "function" then
					ClientBypass.fallbackRenamed[modScript] = nil
					local hf = ClientBypass.hookFunc
					if hf and not ClientBypass.hookedFns[tbl.stuff] and not ClientBypass.entityTableOrigs[tbl] then
						local origStuff = tbl.stuff
						local wrapper = function(self, ...)
							if not HubUnloaded and not Library.Unloaded and Toggles[toggleKey] and Toggles[toggleKey].Value then
								return
							end
							return origStuff(self, ...)
						end
						local okHook, res = pcall(hf, origStuff, wrapper)
						if okHook and type(res) == "function" then
							origStuff = res
							ClientBypass.hookedFns[tbl.stuff] = { old = origStuff, mod = modScript }
						else
							ClientBypass.entityTableOrigs[tbl] = { tbl = tbl, origStuff = origStuff }
							tbl.stuff = wrapper
						end
					elseif not ClientBypass.hookedFns[tbl.stuff] and not ClientBypass.entityTableOrigs[tbl] then
						local origStuff = tbl.stuff
						ClientBypass.entityTableOrigs[tbl] = { tbl = tbl, origStuff = origStuff }
						tbl.stuff = function(self, ...)
							if not HubUnloaded and not Library.Unloaded and Toggles[toggleKey] and Toggles[toggleKey].Value then
								return
							end
							return origStuff(self, ...)
						end
					end

					if modName == "Shade" and enabled then
						local pg = LocalPlayer:FindFirstChild("PlayerGui")
						local mui = pg and pg:FindFirstChild("MainUI")
						local js = mui and mui:FindFirstChild("Jumpscare")
						local jsShade = js and js:FindFirstChild("Jumpscare_Shade")
						local activeShade = (Camera and (Camera:FindFirstChild("Shade") or Camera:FindFirstChild("Ambience_Shade")))
						or (jsShade and jsShade:IsA("GuiObject") and jsShade.Visible)
						local haltCrux = RemotesFolder and RemotesFolder:FindFirstChild("HaltCrucifix")
						local signalled = false
						if activeShade and haltCrux and haltCrux:IsA("RemoteEvent") then
							if typeof(firesignal) == "function" then
								signalled = pcall(firesignal, haltCrux.OnClientEvent)
							elseif getcons then
								local okCons, cons = pcall(getcons, haltCrux.OnClientEvent)
								if okCons and type(cons) == "table" then
									for _, con in ipairs(cons) do
										if con.Fire then
											pcall(con.Fire, con)
											signalled = true
										end
									end
								end
							end
						end
						pcall(function()
							for _, sName in ipairs({ "Music", "Sound", "SoundHurt" }) do
								local s = modScript:FindFirstChild(sName)
								if s and s:IsA("Sound") then s:Stop() end
							end
							if jsShade and jsShade:IsA("GuiObject") then jsShade.Visible = false end
							if activeShade and not signalled then
								if Camera then
									local sh = Camera:FindFirstChild("Shade")
									if sh then sh:Destroy() end
									local amb = Camera:FindFirstChild("Ambience_Shade")
									if amb then amb:Destroy() end
								end
								if RequiredMainGame then
									RequiredMainGame.hideplayers = 0
								end
							end
						end)
					end
					return
				end
			end

			modScript.Name = enabled and ("_" .. modName) or modName
			ClientBypass.fallbackRenamed[modScript] = enabled and modName or nil
		end

		function ClientBypass.ApplyRemoteModule(modName, toggleKey, mode, enabled)
			if not RemoteListener then return nil, nil end
			local mods = RemoteListener:FindFirstChild("Modules")
			if not mods then return nil, nil end
			local modScript = mods:FindFirstChild(modName) or mods:FindFirstChild("_" .. modName)
			if not modScript then return nil, nil end

			local hooked, oldFn = ClientBypass.InstallFnHook(modScript, toggleKey, mode, modName)
			if hooked then
				if modScript.Name ~= modName then
					modScript.Name = modName
				end
				ClientBypass.fallbackRenamed[modScript] = nil
				return oldFn, modScript
			end

			modScript.Name = enabled and ("_" .. modName) or modName
			ClientBypass.fallbackRenamed[modScript] = enabled and modName or nil
			return nil, modScript
		end

		function ClientBypass.ApplySurge(enabled)
			local floorRep = ReplicatedStorage:FindFirstChild("FloorReplicated")
			local cr = floorRep and floorRep:FindFirstChild("ClientRemote")
			local modScript = cr and cr:FindFirstChild("SurgeClient")
			if modScript then
				ClientBypass.InstallFnHook(modScript, "BypassSurgeDamage", "surge", "SurgeClient")
			end
			if enabled then
				pcall(function()
					if Camera then
						local surgeSpawn = Camera:FindFirstChild("SurgeSpawn")
						if surgeSpawn then
							surgeSpawn:Destroy()
						end
					end
					local pg = LocalPlayer:FindFirstChild("PlayerGui")
					local mui = pg and pg:FindFirstChild("MainUI")
					local mf = mui and mui:FindFirstChild("MainFrame")
					local sv = mf and mf:FindFirstChild("SurgeVignetteLive")
					if sv then
						sv:Destroy()
					end
					if modScript then
						local atk = modScript:FindFirstChild("Attack")
						if atk and atk:IsA("Sound") then
							atk:Stop()
							local eq = atk:FindFirstChild("Equalizer")
							if eq and eq:IsA("EqualizerSoundEffect") then
								eq.HighGain = 0
								eq.LowGain = 0
							end
						end
					end
					if RequiredMainGame and RequiredMainGame.surging then
						RequiredMainGame.surging = false
					end
				end)
			end
		end

		function ClientBypass.ApplyHaste(enabled)
			local floorRep = ReplicatedStorage:FindFirstChild("FloorReplicated")
			local cr = floorRep and floorRep:FindFirstChild("ClientRemote")
			local modScript = cr and (cr:FindFirstChild("Haste") or cr:FindFirstChild("_Haste"))
			if not modScript then return end

			local hooked, oldFn = ClientBypass.InstallFnHook(modScript, "AntiHaste", "haste", "Haste")
			if hooked then
				if modScript.Name ~= "Haste" then
					modScript.Name = "Haste"
				end
				ClientBypass.fallbackRenamed[modScript] = nil
				ClientBypass.origHasteFn = oldFn
			else
				modScript.Name = enabled and "_Haste" or "Haste"
				ClientBypass.fallbackRenamed[modScript] = enabled and "Haste" or nil
			end

			if enabled then
				local clearFn = ClientBypass.origHasteFn
				if not clearFn and Require and modScript:IsA("ModuleScript") then
					local okReq, fn = pcall(Require, modScript)
					if okReq and type(fn) == "function" then
						clearFn = fn
					end
				end
				if clearFn and RequiredMainGame then
					task.spawn(pcall, clearFn, RequiredMainGame, true)
				end
				pcall(function()
					for _, sName in ipairs({ "Ambience", "Static" }) do
						local s = modScript:FindFirstChild(sName)
						if s and s:IsA("Sound") then s:Stop() end
					end
					local hasteName = ClientBypass.GetHasteEntityName()
					local liveHaste = hasteName and workspace:FindFirstChild(hasteName)
					if liveHaste then
						liveHaste:Destroy()
					end
					local pg = LocalPlayer:FindFirstChild("PlayerGui")
					local mui = pg and pg:FindFirstChild("MainUI")
					local hs = mui and mui:FindFirstChild("HasteScreen")
					if hs then
						hs:Destroy()
					end
					if (liveHaste or hs) and RequiredMainGame then
						RequiredMainGame.stopcam = false
						if typeof(RequiredMainGame.char) == "Instance" and RequiredMainGame.char:IsA("Model")
						and RequiredMainGame.char.PrimaryPart
						and not RequiredMainGame.char:GetAttribute("Climbing")
						and not (Toggles.Freecam and Toggles.Freecam.Value) then
							RequiredMainGame.char.PrimaryPart.Anchored = false
						end
					end
					local mf = mui and mui:FindFirstChild("MainFrame")
					local dv = mf and mf:FindFirstChild("DreadVignette")
					if dv and dv:IsA("GuiObject") then dv.Visible = false end
					if Camera then
						for _, child in ipairs(Camera:GetChildren()) do
							if child.Name == "LiveSanity" and child:IsA("ColorCorrectionEffect") then
								child.Enabled = false
							end
						end
					end
					local mainSnd = SoundService:FindFirstChild("Main")
					if mainSnd then
						local eq = mainSnd:FindFirstChild("SanityEqualizerLive")
						if eq then eq:Destroy() end
					end
					ClientBypass.FadeAllActiveShakes()
				end)
			end
		end

		function ClientBypass.ApplyDread(enabled)
			local oldFn, modScript = ClientBypass.ApplyRemoteModule("Dread", "Dread", "dread", enabled)
			if oldFn then
				ClientBypass.origDreadFn = oldFn
			end
			local realDread = RemotesFolder and RemotesFolder:FindFirstChild("Dread")
			ClientBypass.SetRemoteEventBlocked(realDread, enabled)
			if enabled then
				local clearFn = ClientBypass.origDreadFn
				if not clearFn and Require and modScript and modScript:IsA("ModuleScript") then
					local okReq, fn = pcall(Require, modScript)
					if okReq and type(fn) == "function" then
						clearFn = fn
					end
				end
				if clearFn and RequiredMainGame then
					task.spawn(pcall, clearFn, RequiredMainGame, "clear")
				end
				pcall(function() RunService:UnbindFromRenderStep("dreadfx") end)
				pcall(function()
					if modScript then
						for _, sName in ipairs({ "Ambience", "AmbienceCold", "AmbienceEnd", "SoundBreath" }) do
							local s = modScript:FindFirstChild(sName)
							if s and s:IsA("Sound") then s:Stop() end
						end
						local cb = modScript:FindFirstChild("ColdBox")
						if cb then
							for _, d in ipairs(cb:GetDescendants()) do
								if d:IsA("ParticleEmitter") then d.Enabled = false end
							end
						end
					end
					if RequiredMainGame and typeof(RequiredMainGame.skybox) == "Instance" then
						local skyCB = RequiredMainGame.skybox:FindFirstChild("ColdBox")
						if skyCB then
							for _, d in ipairs(skyCB:GetDescendants()) do
								if d:IsA("ParticleEmitter") then d.Enabled = false end
							end
						end
					end
					if Camera then
						local camCB = Camera:FindFirstChild("ColdBox")
						if camCB then
							for _, d in ipairs(camCB:GetDescendants()) do
								if d:IsA("ParticleEmitter") then d.Enabled = false end
							end
						end
						local ls = Camera:FindFirstChild("LiveSanity")
						if ls and ls:IsA("ColorCorrectionEffect") then
							ls.Enabled = false
						end
					end
					local mainSnd = SoundService:FindFirstChild("Main")
					if mainSnd then
						local eq = mainSnd:FindFirstChild("SanityEqualizerLive")
						if eq then eq:Destroy() end
					end
					local liveDread = workspace:FindFirstChild("Dread")
					if liveDread then
						liveDread:Destroy()
						if RequiredMainGame then
							RequiredMainGame.stopcam = false
							if typeof(RequiredMainGame.char) == "Instance" and RequiredMainGame.char:IsA("Model")
							and RequiredMainGame.char.PrimaryPart
							and not RequiredMainGame.char:GetAttribute("Climbing")
							and not (Toggles.Freecam and Toggles.Freecam.Value) then
								RequiredMainGame.char.PrimaryPart.Anchored = false
							end
						end
						ClientBypass.FadeAllActiveShakes()
					end
					local pg = LocalPlayer:FindFirstChild("PlayerGui")
					local mui = pg and pg:FindFirstChild("MainUI")
					local mf = mui and mui:FindFirstChild("MainFrame")
					local dv = mf and mf:FindFirstChild("DreadVignette")
					if dv and dv:IsA("GuiObject") then dv.Visible = false end
					local js = mui and mui:FindFirstChild("Jumpscare")
					local jDread = js and js:FindFirstChild("Jumpscare_Dread")
					if jDread and jDread:IsA("GuiObject") then jDread.Visible = false end
				end)
			end
		end

		function ClientBypass.ApplyScreech(enabled)
			local _, modScript = ClientBypass.ApplyRemoteModule("Screech", "Screech", "block", enabled)
			local realScreech
			if RemotesFolder then
				for _, child in ipairs(RemotesFolder:GetChildren()) do
					if child:IsA("RemoteEvent") and not child:GetAttribute("NovaFakeRemote")
					and (child.Name == "Screech" or child.Name == "Screech_") then
						realScreech = child
						break
					end
				end
			end
			ClientBypass.SetRemoteEventBlocked(realScreech, enabled)
			if enabled then
				pcall(function()
					if modScript then
						for _, sName in ipairs({ "Attack", "Caught", "Scary", "Kill", "BlowUp" }) do
							local s = modScript:FindFirstChild(sName)
							if s and s:IsA("Sound") then s:Stop() end
						end
					end
				end)
			end
			if enabled and Camera then
				for _, mName in ipairs({ "Screech", "ScreechRetro" }) do
					local scModel = Camera:FindFirstChild(mName)
					if scModel then
						pcall(function()
							for _, d in ipairs(scModel:GetDescendants()) do
								if d:IsA("BasePart") then
									d.Transparency = 1
									d.LocalTransparencyModifier = 1
								elseif d:IsA("Sound") then
									d.Volume = 0
									d:Stop()
								elseif d:IsA("PointLight") then
									d.Enabled = false
								end
							end
						end)
					end
				end
			end
		end

		function ClientBypass.ApplyA90(enabled)
			local _, modScript = ClientBypass.ApplyRemoteModule("A90", "A90", "block", enabled)
			local realA90
			if RemotesFolder then
				for _, child in ipairs(RemotesFolder:GetChildren()) do
					if child:IsA("RemoteEvent") and not child:GetAttribute("NovaFakeRemote")
					and (child.Name == "A90" or child.Name == "A90_") then
						realA90 = child
						break
					end
				end
			end
			ClientBypass.SetRemoteEventBlocked(realA90, enabled)
			if enabled then
				pcall(function()
					if modScript then
						for _, sName in ipairs({ "Spawn", "Hit" }) do
							local s = modScript:FindFirstChild(sName)
							if s and s:IsA("Sound") then s:Stop() end
						end
					end
					local pg = LocalPlayer:FindFirstChild("PlayerGui")
					local mui = pg and pg:FindFirstChild("MainUI")
					local js = mui and mui:FindFirstChild("Jumpscare")
					local a90 = js and js:FindFirstChild("Jumpscare_A90")
					if a90 and a90:IsA("GuiObject") then
						local wasVisible = a90.Visible
						a90.Visible = false
						a90.BackgroundTransparency = 1
						if wasVisible then
							local face = a90:FindFirstChild("Face")
							if face and face:IsA("GuiObject") then face.Visible = false end
							local faceAngry = a90:FindFirstChild("FaceAngry")
							if faceAngry and faceAngry:IsA("GuiObject") then faceAngry.Visible = false end
							local stopIcon = a90:FindFirstChild("StopIcon")
							if stopIcon and stopIcon:IsA("GuiObject") then stopIcon.Visible = false end
							local s1 = a90:FindFirstChild("Static")
							if s1 and s1:IsA("ImageLabel") then s1.ImageTransparency = 1 end
							local s2 = a90:FindFirstChild("Static2")
							if s2 and s2:IsA("ImageLabel") then s2.ImageTransparency = 1 end
						end
						local mainSnd = SoundService:FindFirstChild("Main")
						if mainSnd then
							if mainSnd:IsA("SoundGroup") and (wasVisible or mainSnd.Volume == 0) then
								mainSnd.Volume = 1
							elseif mainSnd:IsA("Sound") and (wasVisible or mainSnd.Volume == 0) then
								mainSnd.Volume = 1
							end
						end
					end
				end)
			end
		end

		function ClientBypass.ApplyTimothy(enabled)
			local _, modScript = ClientBypass.ApplyRemoteModule("SpiderJumpscare", "AntiTimothy", "block", enabled)
			if enabled then
				pcall(function()
					if modScript then
						for _, child in ipairs(modScript:GetChildren()) do
							if child:IsA("Sound") and (child.Name == "Scare" or child.Name == "ScareClone" or child.Name == "Crucifix") then
								child:Stop()
							end
						end
					end
					if Camera then
						for _, child in ipairs(Camera:GetChildren()) do
							if child.Name == "Spider" then
								for _, d in ipairs(child:GetDescendants()) do
									if d:IsA("BasePart") then
										d.Transparency = 1
										d.LocalTransparencyModifier = 1
									elseif d:IsA("Sound") then
										d.Volume = 0
										d:Stop()
									end
								end
							end
						end
					end
				end)
			end
		end

		function ClientBypass.ApplyHide(enabled)
			ClientBypass.ApplyRemoteModule("HideMonster", "AntiHide", "block", enabled)
			if not enabled then return end
			pcall(function()
				local ce = RequiredMainGame and RequiredMainGame.ce
				if typeof(ce) == "Instance" then
					local stopHb = ce:FindFirstChild("StopHeartbeat")
					if stopHb then
						if stopHb:IsA("BindableEvent") then
							stopHb:Fire()
						elseif stopHb:IsA("RemoteEvent") then
							stopHb:FireServer()
						end
					end
				elseif type(ce) == "table" then
					local stopHb = rawget(ce, "StopHeartbeat") or ce.StopHeartbeat
					if typeof(stopHb) == "Instance" then
						if stopHb:IsA("BindableEvent") then
							stopHb:Fire()
						elseif stopHb:IsA("RemoteEvent") then
							stopHb:FireServer()
						end
					elseif typeof(stopHb) == "function" then
						stopHb()
					end
				end

				local pg = LocalPlayer:FindFirstChild("PlayerGui")
				local mui = pg and pg:FindFirstChild("MainUI")
				local js = mui and mui:FindFirstChild("Jumpscare")
				local jHide = js and js:FindFirstChild("Jumpscare_Hide")
				local mf = mui and mui:FindFirstChild("MainFrame")
				local hb = mf and mf:FindFirstChild("Heartbeat")
				if (jHide and jHide:IsA("GuiObject") and jHide.Visible)
				or (hb and hb:IsA("GuiObject") and hb.Visible) then
					if hb and hb:IsA("GuiObject") then
						hb.Visible = false
					end
					ClientBypass.FadeAllActiveShakes()
				end
			end)
		end

		function ClientBypass.ApplyPortrait(enabled)
			local floorRep = ReplicatedStorage:FindFirstChild("FloorReplicated")
			local cr = floorRep and floorRep:FindFirstChild("ClientRemote")
			local modScript = cr and (cr:FindFirstChild("PortraitClient") or cr:FindFirstChild("_PortraitClient"))
			if not modScript then return end
			task.spawn(function()
				if HubUnloaded or Library.Unloaded then return end
				local hooked, oldFn = ClientBypass.InstallFnHook(modScript, "AntiPortrait", "portrait", "PortraitClient")
				local currentEnabled = (Toggles.AntiPortrait and Toggles.AntiPortrait.Value) == true
				local resetFn = oldFn
				if not resetFn and Require and modScript:IsA("ModuleScript") then
					local okReq, fn = pcall(Require, modScript)
					if okReq and type(fn) == "function" then
						resetFn = fn
					end
				end
				if hooked then
					if modScript.Name ~= "PortraitClient" then
						modScript.Name = "PortraitClient"
					end
					ClientBypass.fallbackRenamed[modScript] = nil
					ClientBypass.origPortraitFn = oldFn
				else
					modScript.Name = currentEnabled and "_PortraitClient" or "PortraitClient"
					ClientBypass.fallbackRenamed[modScript] = currentEnabled and "PortraitClient" or nil
				end

				if currentEnabled and not HubUnloaded and not Library.Unloaded then
					table.clear(ClientBypass.blockedPortraitIds)
					if resetFn then
						for seenId in pairs(ClientBypass.seenPortraitIds) do
							pcall(resetFn, RequiredMainGame or {}, { op = "stage", id = seenId, name = "Clear" })
						end
						pcall(resetFn, RequiredMainGame or {}, { op = "reset" })
					end
					table.clear(ClientBypass.seenPortraitIds)
					pcall(function()
						local jitter = modScript:FindFirstChild("ActionJitterScale")
						if jitter and jitter:IsA("NumberValue") then
							jitter.Value = 1
						end
						local hauntSnd = modScript:FindFirstChild("Haunt")
						if hauntSnd and hauntSnd:IsA("Sound") then
							hauntSnd:Stop()
						end
						local flatFolder = modScript:FindFirstChild("PortraitFlat")
						if flatFolder then
							for _, snd in ipairs(flatFolder:GetChildren()) do
								if snd:IsA("Sound") then
									snd:Stop()
									snd:Destroy()
								end
							end
						end
						for _, child in ipairs(workspace:GetChildren()) do
							if child:IsA("Attachment") and child.Name == "PortraitEmitter" then
								child:Destroy()
							end
						end
						local mainSnd = SoundService:FindFirstChild("Main")
						if mainSnd and (mainSnd:GetAttribute("MuteCount") or 0) <= 0 then
							if mainSnd:IsA("SoundGroup") and mainSnd.Volume > 0 and mainSnd.Volume < 1 then
								mainSnd.Volume = 1
							elseif mainSnd:IsA("Sound") and mainSnd.Volume > 0 and mainSnd.Volume < 1 then
								mainSnd.Volume = 1
							end
						end
						local pg = LocalPlayer:FindFirstChild("PlayerGui")
						local mui = pg and pg:FindFirstChild("MainUI")
						local mf = mui and mui:FindFirstChild("MainFrame")
						local wv = mf and mf:FindFirstChild("WeirdVignetteLive")
						if wv then wv:Destroy() end
						if pg then
							for _, sg in ipairs(pg:GetChildren()) do
								if sg:IsA("SurfaceGui") and sg.Adornee and sg.Adornee.Name == "crack" then
									sg:Destroy()
								end
							end
						end
						if Camera then
							for _, child in ipairs(Camera:GetChildren()) do
								if child.Name == "crack" or child.Name == "CrucifixSetup"
								or string.sub(child.Name, 1, 18) == "MirrorRig_Portrait"
								or string.sub(child.Name, 1, 15) == "MirrorRig_Mimic"
								or string.sub(child.Name, 1, 13) == "MirrorShadow_" then
									child:Destroy()
								end
							end
						end
						ClientBypass.FadeAllActiveShakes()
						local hp = RemotesFolder and RemotesFolder:FindFirstChild("HidePrompts")
						if hp and hp:IsA("BindableEvent") then
							hp:Fire(false)
						end
					end)
				end
			end)
		end

		function ClientBypass.ApplyNoScenes(enabled)
			if RemoteListener then
				local Cutscene = RemoteListener:FindFirstChild("Cutscenes") or RemoteListener:FindFirstChild("Cutscenes_")
				if Cutscene then
					for _, sub in ipairs(Cutscene:GetChildren()) do
						if sub:IsA("ModuleScript") then
							ClientBypass.InstallFnHook(sub, "NoScenes", "nocutscene", sub.Name)
						end
					end
					Cutscene.Name = enabled and "Cutscenes_" or "Cutscenes"
				end
			end
			local floorRep = ReplicatedStorage:FindFirstChild("FloorReplicated")
			if floorRep then
				for _, child in ipairs(floorRep:GetChildren()) do
					if child:IsA("ModuleScript") then
						local origName = (string.sub(child.Name, 1, 1) == "_") and string.sub(child.Name, 2) or child.Name
						if string.sub(origName, 1, 14) == "PreRunCutscene" or FloorCutsceneModules[origName] then
							local hooked = ClientBypass.InstallFnHook(child, "NoScenes", "nocutscene", origName)
							if hooked then
								if child.Name ~= origName then
									child.Name = origName
								end
								ClientBypass.fallbackRenamed[child] = nil
							else
								child.Name = enabled and ("_" .. origName) or origName
								ClientBypass.fallbackRenamed[child] = enabled and origName or nil
							end
							if enabled then
								for _, sub in ipairs(child:GetChildren()) do
									if sub:IsA("Sound") then
										pcall(sub.Stop, sub)
									end
								end
							end
						end
					end
				end
				local cr = floorRep:FindFirstChild("ClientRemote")
				local skipMod = cr and cr:FindFirstChild("SkipCutscene")
				if skipMod and skipMod:IsA("ModuleScript") then
					ClientBypass.InstallFnHook(skipMod, "NoScenes", "skipcutscene", "SkipCutscene")
					if enabled and ClientBypass.activeSkipCutsceneId ~= nil then
						local remote = skipMod:FindFirstChild("Remote")
						if remote and remote:IsA("RemoteEvent") then
							pcall(remote.FireServer, remote, ClientBypass.activeSkipCutsceneId, true)
						end
					end
				end
			end
			if enabled then
				local targetFOV = ClientBypass.lastFOV or 70
				if RequiredMainGame then
					RequiredMainGame.stopcam = false
					RequiredMainGame.freemouse = false
					RequiredMainGame.hideplayers = 0
					RequiredMainGame.fovtarget = targetFOV
					RequiredMainGame.fovspring = targetFOV
					if not (Toggles.Freecam and Toggles.Freecam.Value) then
						local charInst = LocalPlayer.Character
						local pp = charInst and charInst.PrimaryPart
						if pp and pp.Anchored and not charInst:GetAttribute("Climbing") then
							pp.Anchored = false
						end
					end
					if typeof(RequiredMainGame.update) == "function" then
						pcall(RequiredMainGame.update)
					end
				end
				ClientBypass.FadeAllActiveShakes()
				pcall(function()
					if Camera then
						local tempCC = Camera:FindFirstChild("TempCC")
						if tempCC and tempCC:IsA("ColorCorrectionEffect") then tempCC:Destroy() end
						local cm = Camera:FindFirstChild("CutsceneModel")
						if cm then cm:Destroy() end
						Camera.FieldOfView = targetFOV
					end
					local pg = LocalPlayer:FindFirstChild("PlayerGui")
					local bo = pg and pg:FindFirstChild("BrightOverlay")
					if bo then bo:Destroy() end
					local mui = pg and pg:FindFirstChild("MainUI")
					if mui and mui:IsA("LayerCollector") and not mui.Enabled then
						mui.Enabled = true
					end
				end)
			end
		end
	end

	local WaterBypass = {}
	do
		local disabledWaterParts = setmetatable({}, { __mode = "k" })
		local waterTbl: { [string]: any }? = nil
		local origWaterUpdate: ((...any) -> ...any)? = nil
		local hookedUpdate = false
		local hookedWithHF = false

		local function stripTag(inst)
			if not inst then return end
			if CollectionService:HasTag(inst, "TerrainWater") then
				disabledWaterParts[inst] = true
				CollectionService:RemoveTag(inst, "TerrainWater")
			end
		end

		local function ensureHooked()
			if hookedUpdate or not Require then return end
			local floorRep = ReplicatedStorage:FindFirstChild("FloorReplicated")
			local cum = floorRep and floorRep:FindFirstChild("ClientUpdatedModules")
			local wsMod = cum and cum:FindFirstChild("WaterStuff")
			if wsMod and wsMod:IsA("ModuleScript") then
				local ok, tbl = pcall(Require, wsMod)
				if ok and type(tbl) == "table" and typeof(tbl.update) == "function" then
					waterTbl = tbl
					local baseUpdate = tbl.update
					origWaterUpdate = baseUpdate
					hookedUpdate = true
					local wrapper = function(self, ...)
						if not HubUnloaded and not Library.Unloaded and Toggles.AntiSeekFlood and Toggles.AntiSeekFlood.Value then
							for _, tagged in ipairs(CollectionService:GetTagged("TerrainWater")) do
								stripTag(tagged)
							end
						end
						return baseUpdate(self, ...)
					end
					local hf = ClientBypass.hookFunc
					if hf then
						local okHook, res = pcall(hf, baseUpdate, wrapper)
						if okHook and type(res) == "function" then
							baseUpdate = res
							origWaterUpdate = res
							hookedWithHF = true
							return
						end
					end
					tbl.update = wrapper
				end
			end
		end

		table.insert(Connections, CollectionService:GetInstanceAddedSignal("TerrainWater"):Connect(function(inst)
			if HubUnloaded or Library.Unloaded then return end
			if Toggles.AntiSeekFlood and Toggles.AntiSeekFlood.Value then
				stripTag(inst)
				ensureHooked()
				if waterTbl and typeof(waterTbl.update) == "function" then
					task.defer(pcall, waterTbl.update, waterTbl)
				end
			end
		end))

		function WaterBypass.SetEnabled(enabled)
			ensureHooked()
			if enabled then
				for _, tagged in ipairs(CollectionService:GetTagged("TerrainWater")) do
					stripTag(tagged)
				end
				if waterTbl and typeof(waterTbl.update) == "function" then
					pcall(waterTbl.update, waterTbl)
				end
			else
				for part in pairs(disabledWaterParts) do
					if part and part.Parent and not CollectionService:HasTag(part, "TerrainWater") then
						CollectionService:AddTag(part, "TerrainWater")
					end
				end
				table.clear(disabledWaterParts)
				if waterTbl and typeof(waterTbl.update) == "function" then
					pcall(waterTbl.update, waterTbl)
				end
			end
		end

		function WaterBypass.Cleanup()
			for part in pairs(disabledWaterParts) do
				if part and part.Parent and not CollectionService:HasTag(part, "TerrainWater") then
					CollectionService:AddTag(part, "TerrainWater")
				end
			end
			table.clear(disabledWaterParts)
			if waterTbl and origWaterUpdate then
				if hookedWithHF and ClientBypass.hookFunc then
					pcall(ClientBypass.hookFunc, waterTbl.update, origWaterUpdate)
				else
					waterTbl.update = origWaterUpdate
				end
				pcall(origWaterUpdate, waterTbl)
			end
			waterTbl = nil
			origWaterUpdate = nil
			hookedUpdate = false
			hookedWithHF = false
		end
	end

	local HeartbeatSolver = {}
	do
		local halfSides = setmetatable({}, { __mode = "k" })
		local halfHitAt = setmetatable({}, { __mode = "k" })
		local cachedHB: GuiObject? = nil
		local cachedHeart: GuiObject? = nil
		local cachedLeftBtn: Instance? = nil
		local cachedRightBtn: Instance? = nil

		local function fireTap(btn, side)
			if btn then
				if getcons then
					local okCons, cons = pcall(getcons, btn.MouseButton1Down)
					if okCons and type(cons) == "table" then
						local hasCons = (#cons > 0)
						if hasCons and typeof(firesignal) == "function" then
							if pcall(firesignal, btn.MouseButton1Down) then
								return
							end
						end
						local fired = false
						for _, con in ipairs(cons) do
							if con.Enabled ~= false and con.State ~= false then
								if con.Fire then
									pcall(con.Fire, con)
									fired = true
								elseif con.Function then
									task.spawn(pcall, con.Function)
									fired = true
								end
							end
						end
						if fired then return end
					end
				elseif typeof(firesignal) == "function" then
					if pcall(firesignal, btn.MouseButton1Down) then
						return
					end
				end
			end
			if UserInputService:GetFocusedTextBox() == nil then
				pcall(function()
					local vim = game:GetService("VirtualInputManager")
					local kc = (side == "left") and Enum.KeyCode.Q or Enum.KeyCode.E
					vim:SendKeyEvent(true, kc, false, game)
					vim:SendKeyEvent(false, kc, false, game)
				end)
			end
		end

		function HeartbeatSolver.Reset()
			table.clear(halfSides)
			table.clear(halfHitAt)
			cachedHB = nil
			cachedHeart = nil
			cachedLeftBtn = nil
			cachedRightBtn = nil
		end

		function HeartbeatSolver.Step(now)
			local hb = cachedHB
			local heart = cachedHeart
			if not (hb and heart and hb:IsDescendantOf(LocalPlayer) and heart:IsDescendantOf(hb)) then
				local pg = LocalPlayer:FindFirstChild("PlayerGui")
				local mui = pg and pg:FindFirstChild("MainUI")
				local mf = mui and mui:FindFirstChild("MainFrame")
				local foundHB = mf and mf:FindFirstChild("Heartbeat")
				local foundHeart = foundHB and foundHB:FindFirstChild("Heart")
				if foundHB and foundHB:IsA("GuiObject") and foundHeart and foundHeart:IsA("GuiObject") then
					cachedHB = foundHB
					cachedHeart = foundHeart
					cachedLeftBtn = foundHB:FindFirstChild("ButtonTapLeft")
					cachedRightBtn = foundHB:FindFirstChild("ButtonTapRight")
					hb, heart = foundHB, foundHeart
				else
					cachedHB, cachedHeart = nil, nil
					return
				end
			end
			if not (hb.Visible and heart.Visible) then
				return
			end

			local heartCenterX = heart.AbsolutePosition.X
			local closest: GuiObject? = nil
			local closestDist = math.huge

			for _, child in ipairs(heart:GetChildren()) do
				if child.Name == "LiveHalf" and child:IsA("GuiObject") then
					if halfSides[child] == nil then
						local sx = child.Position.X.Scale
						if sx < 0.49 then
							halfSides[child] = "left"
						elseif sx > 0.51 then
							halfSides[child] = "right"
						elseif child.AbsolutePosition.X < heartCenterX then
							halfSides[child] = "left"
						elseif child.AbsolutePosition.X > heartCenterX then
							halfSides[child] = "right"
						end
					end
					local dist = math.abs(child.AbsolutePosition.X - heartCenterX)
					if dist < closestDist then
						closestDist = dist
						closest = child
					end
				end
			end

			if not closest then return end
			local side = halfSides[closest]
			if not side then return end

			if math.abs(closest.Position.X.Scale - 0.5) <= 0.22 then
				local last = halfHitAt[closest]
				if not last or (now - last) >= 0.08 then
					halfHitAt[closest] = now
					local btn = (side == "left") and cachedLeftBtn or cachedRightBtn
					if not btn or not btn.Parent then
						btn = hb:FindFirstChild((side == "left") and "ButtonTapLeft" or "ButtonTapRight")
						if side == "left" then cachedLeftBtn = btn else cachedRightBtn = btn end
					end
					fireTap(btn, side)
				end
			end
		end
	end

	local ArchivesCtrl = {}

	if Require then
		pcall(function() RequiredMainGame = Require(MainGame) end)
		HookScreechCamera(RequiredMainGame)
		ClientBypass.HookCamShaker(RequiredMainGame)
		ClientBypass.HookSendRunnerNodes()
		ClientBypass.HookSkipCutscene()
		ClientBypass.HookGimmickLighting()
	end

	if getcons then
		for _, con: any in pairs(getcons(LocalPlayer.Idled) :: { any }) do
			if con.Disable then
				pcall(con.Disable, con)
			end
		end
	end

	local GodmodeBaseline = {
		hipHeight = nil :: number?,
		colSize = nil :: Vector3?,
		crouchSize = nil :: Vector3?,
		colPartCollide = nil :: boolean?,
		rootMotor = nil :: Motor6D?,
		rootOrigC0 = nil :: CFrame?,
		autoCrouch = false,
		autoNoClip = false,
	}

	local function CaptureGodmodeBaseline(char: Model?)
		if not char then return end
		if GodmodeBaseline.hipHeight == nil then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum and hum.HipHeight > 0 then
				GodmodeBaseline.hipHeight = hum.HipHeight
			end
		end
		local col = char:FindFirstChild("Collision")
		if col and col:IsA("BasePart") then
			if GodmodeBaseline.colSize == nil and (col.Size - Vector3.new(1, 1, 1)).Magnitude > 0.1 then
				GodmodeBaseline.colSize = col.Size
			end
			if GodmodeBaseline.crouchSize == nil then
				local crouch = col:FindFirstChild("CollisionCrouch")
				if crouch and crouch:IsA("BasePart") and (crouch.Size - Vector3.new(1, 0.2, 1)).Magnitude > 0.1 then
					GodmodeBaseline.crouchSize = crouch.Size
				end
			end
		end
		if GodmodeBaseline.colPartCollide == nil then
			local cp = char:FindFirstChild("CollisionPart")
			if cp and cp:IsA("BasePart") then GodmodeBaseline.colPartCollide = cp.CanCollide end
		end
		if GodmodeBaseline.rootMotor and not GodmodeBaseline.rootMotor.Parent then
			GodmodeBaseline.rootMotor = nil
			GodmodeBaseline.rootOrigC0 = nil
		end
		if GodmodeBaseline.rootMotor == nil then
			local lowerTorso = char:FindFirstChild("LowerTorso")
			local root = lowerTorso and lowerTorso:FindFirstChild("Root")
			if not (root and root:IsA("Motor6D")) then
				local hrp = char:FindFirstChild("HumanoidRootPart")
				root = hrp and hrp:FindFirstChild("RootJoint")
			end
			if root and root:IsA("Motor6D") then
				GodmodeBaseline.rootMotor = root
				GodmodeBaseline.rootOrigC0 = root.C0
			end
		end
	end

	local function ResetGodmodeBaseline()
		GodmodeBaseline.hipHeight = nil
		GodmodeBaseline.colSize = nil
		GodmodeBaseline.crouchSize = nil
		GodmodeBaseline.colPartCollide = nil
		GodmodeBaseline.rootMotor = nil
		GodmodeBaseline.rootOrigC0 = nil
		GodmodeBaseline.autoCrouch = false
		GodmodeBaseline.autoNoClip = false
	end

	local function RestoreGodmodeState(char: Model?)
		if not char then return end
		local hum = char:FindFirstChildOfClass("Humanoid")
		local col = char:FindFirstChild("Collision")
		local colPart = char:FindFirstChild("CollisionPart")
		local hrp = char:FindFirstChild("HumanoidRootPart")

		if GodmodeBaseline.rootMotor and GodmodeBaseline.rootMotor.Parent and GodmodeBaseline.rootOrigC0 then
			GodmodeBaseline.rootMotor.C0 = GodmodeBaseline.rootOrigC0
		end

		if RemotesFolder and RemotesFolder.Name == "RemotesFolder" then
			local prevHip = hum and hum.HipHeight or -1.5
			local targetHip = (GodmodeBaseline.hipHeight and GodmodeBaseline.hipHeight > 0) and GodmodeBaseline.hipHeight or 2
			local crouch = (col and col:IsA("BasePart")) and col:FindFirstChild("CollisionCrouch") or nil

			if col and col:IsA("BasePart") then
				col.CanCollide = false
			end
			if crouch and crouch:IsA("BasePart") then
				crouch.CanCollide = false
			end
			if colPart and colPart:IsA("BasePart") then
				colPart.CanCollide = false
			end

			if hum then
				hum.HipHeight = targetHip
			end

			if hrp and hrp:IsA("BasePart") and targetHip > prevHip then
				local rp = RaycastParams.new()
				rp.FilterType = Enum.RaycastFilterType.Exclude
				rp.RespectCanCollide = true
				rp.FilterDescendantsInstances = { char }

				local probeOrigin = hrp.Position + Vector3.new(0, math.max(1.2, -prevHip + 0.5), 0)
				local ceilHit = workspace:Raycast(probeOrigin, Vector3.new(0, 4.5, 0), rp)
				local downStartY = ceilHit and (ceilHit.Position.Y - 0.2) or (probeOrigin.Y + 4.5)
				local maxSafeY = ceilHit and (ceilHit.Position.Y - 1.0) or math.huge

				local floorHit = workspace:Raycast(
					Vector3.new(hrp.Position.X, downStartY, hrp.Position.Z),
					Vector3.new(0, -10, 0),
					rp
				)
				local liftY: number
				if floorHit then
					local desiredY = math.min(maxSafeY, floorHit.Position.Y + (hrp.Size.Y * 0.5) + targetHip + 0.2)
					liftY = math.max(0, desiredY - hrp.Position.Y)
				else
					liftY = (targetHip - prevHip) + 0.35
					if ceilHit then
						liftY = math.min(liftY, math.max(0, (ceilHit.Position.Y - 1.0) - hrp.Position.Y))
					end
				end

				if liftY > 0.05 then
					char:PivotTo(char:GetPivot() + Vector3.new(0, liftY, 0))
				end
				local vel = hrp.AssemblyLinearVelocity
				if vel.Y < 0 then
					hrp.AssemblyLinearVelocity = Vector3.new(vel.X, 0, vel.Z)
				end
			end

			if col and col:IsA("BasePart") then
				if GodmodeBaseline.colSize ~= nil then
					col.Size = GodmodeBaseline.colSize
				end
				local isCrouching = (col.CollisionGroup == "PlayerCrouching")
				if crouch and crouch:IsA("BasePart") then
					if GodmodeBaseline.crouchSize ~= nil then
						crouch.Size = GodmodeBaseline.crouchSize
					end
					crouch.CanCollide = isCrouching
				end
				col.CanCollide = not isCrouching
			end
			if colPart and colPart:IsA("BasePart") and GodmodeBaseline.colPartCollide ~= nil then
				colPart.CanCollide = GodmodeBaseline.colPartCollide
			end
		elseif col and col:IsA("BasePart") and hrp and hrp:IsA("BasePart") then
			col.CFrame = hrp.CFrame
		end

		if GodmodeBaseline.autoNoClip then
			GodmodeBaseline.autoNoClip = false
			if Toggles.NoClip and Toggles.NoClip.Value then
				Toggles.NoClip:SetValue(false)
			end
		end

		if GodmodeBaseline.autoCrouch then
			GodmodeBaseline.autoCrouch = false
			if Toggles.FigureHearing and Toggles.FigureHearing.Value then
				Toggles.FigureHearing:SetValue(false)
			elseif RemotesFolder then
				local crouchEv = RemotesFolder:FindFirstChild("Crouch")
				if crouchEv and crouchEv:IsA("RemoteEvent") then
					crouchEv:FireServer(false)
				end
			end
		end
	end

	local CharNoClipParts: { [BasePart]: boolean } = {}
	local CharHeadParts: { [BasePart]: boolean } = {}
	local CharPartConns: { RBXScriptConnection } = {}

	local function ClearCharPartCaches()
		for _, c in ipairs(CharPartConns) do
			pcall(function() c:Disconnect() end)
		end
		table.clear(CharPartConns)
		table.clear(CharNoClipParts)
		table.clear(CharHeadParts)
	end

	local function RegisterCharPart(v: Instance)
		if not v:IsA("BasePart") then return end
		if v.Name ~= "CollisionClone" then
			CharNoClipParts[v] = true
		end
		if v.Name == "Head" or v.Name == "FakeHead" or (v.Parent and v.Parent:IsA("Accessory") and v.Name == "Handle") then
			CharHeadParts[v] = true
		end
	end

	local function TrackCharParts(char: Model?)
		ClearCharPartCaches()
		if not char then return end
		for _, v in ipairs(char:GetDescendants()) do
			RegisterCharPart(v)
		end
		table.insert(CharPartConns, char.DescendantAdded:Connect(RegisterCharPart))
		table.insert(CharPartConns, char.DescendantRemoving:Connect(function(v)
			if v:IsA("BasePart") then
				CharNoClipParts[v] = nil
				CharHeadParts[v] = nil
			end
		end))
	end

	local function EnsureCollisionClone(char: Model?): BasePart?
		if not char then return nil end
		local existing = char:FindFirstChild("CollisionClone")
		if existing and existing:IsA("BasePart") then
			CollisionClone = existing
			return existing
		end
		local colPart = char:FindFirstChild("CollisionPart")
		if colPart and colPart:IsA("BasePart") then
			local clone = colPart:Clone()
			clone.Name = "CollisionClone"
			clone.RootPriority = 127
			clone.Anchored = false
			clone.CanCollide = false
			local crouch = clone:FindFirstChild("CollisionCrouch")
			if crouch then crouch:Destroy() end
			clone.Parent = char
			CollisionClone = clone
			return clone
		end
		return nil
	end

	local function RestoreNoClipState(char: Model?)
		if not char then return end
		for v in pairs(CharNoClipParts) do
			if v.Parent then
				local orig = v:GetAttribute("NovaOrigCanCollide")
				if orig ~= nil then
					if v.Name == "Collision" then
						v.CanCollide = (v.CollisionGroup ~= "PlayerCrouching")
					elseif v.Name == "CollisionCrouch" then
						local col = char:FindFirstChild("Collision")
						v.CanCollide = (col and col:IsA("BasePart") and col.CollisionGroup == "PlayerCrouching") or false
					else
						v.CanCollide = (orig == true)
					end
					v:SetAttribute("NovaOrigCanCollide", nil)
				end
			end
		end
	end

	local function RestoreThirdPersonVisuals(char: Model?)
		if not char then return end
		for v in pairs(CharHeadParts) do
			if v.Parent then
				local origTrans = v:GetAttribute("NovaOrigTrans")
				if type(origTrans) == "number" then
					v.Transparency = origTrans
					v:SetAttribute("NovaOrigTrans", nil)
				end
			end
		end
	end

	local LastJumpAt = 0
	local jumpStateConn: RBXScriptConnection? = nil
	local function BindJumpTracker(char: Model?)
		if jumpStateConn then
			pcall(function() jumpStateConn:Disconnect() end)
			jumpStateConn = nil
		end
		if not char then return end
		local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
		if hum and hum:IsA("Humanoid") then
			jumpStateConn = hum.StateChanged:Connect(function(_, newState)
				if newState == Enum.HumanoidStateType.Jumping then
					LastJumpAt = os.clock()
				end
			end)
		end
	end

	local ClimbCtrl = {
		preClimbWalkSpeed = nil :: number?,
		conn = nil :: RBXScriptConnection?,
	}
	function ClimbCtrl.Bind(char: Model?)
		if ClimbCtrl.conn then
			pcall(function() ClimbCtrl.conn:Disconnect() end)
			ClimbCtrl.conn = nil
		end
		ClimbCtrl.preClimbWalkSpeed = nil
		if not char then return end
		local function onClimbingChanged()
			if HubUnloaded or Library.Unloaded then return end
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not hum then return end
			if char:GetAttribute("Climbing") == true then
				if Toggles.EnableClimbingSpeed and Toggles.EnableClimbingSpeed.Value and Options.ClimbingSpeed then
					if ClimbCtrl.preClimbWalkSpeed == nil then
						ClimbCtrl.preClimbWalkSpeed = hum.WalkSpeed
					end
					hum.WalkSpeed = Options.ClimbingSpeed.Value
				end
			else
				if Toggles.EnableMovementSpeed and Toggles.EnableMovementSpeed.Value and Options.MovementSpeed then
					hum.WalkSpeed = Options.MovementSpeed.Value
				elseif Toggles.EnableClimbingSpeed and Toggles.EnableClimbingSpeed.Value and ClimbCtrl.preClimbWalkSpeed ~= nil then
					hum.WalkSpeed = ClimbCtrl.preClimbWalkSpeed
				end
				ClimbCtrl.preClimbWalkSpeed = nil
			end
		end
		ClimbCtrl.conn = char:GetAttributeChangedSignal("Climbing"):Connect(onClimbingChanged)
	end

	local OldAccel: PhysicalProperties? = nil

	local Tabs = {
		Main = Window:AddTab("Player", "star"),
		Bypass = Window:AddTab("Bypass", "ban"),
		Visuals = Window:AddTab("Visuals", "eye"),
		Floor = Window:AddTab("Floor", "sparkles"),
		Settings = Window:AddTab("Settings", "settings"),
	}

	local PlayerBox = Tabs.Main:AddLeftGroupbox("Player")
	local GameBox = Tabs.Main:AddLeftGroupbox("Game Management")
	local HotelFloor = Tabs.Floor:AddLeftGroupbox("Hotel")
	local MinesFloor = Tabs.Floor:AddRightGroupbox("Mines")
	local FoolsFloor = Tabs.Floor:AddRightGroupbox("Fools")
	local RoomsFloor = Tabs.Floor:AddLeftGroupbox("Rooms")
	local RetroFloor = Tabs.Floor:AddLeftGroupbox("Retro")
	local ArchivesFloor = Tabs.Floor:AddRightGroupbox("Archives")
	local AutoBox = Tabs.Main:AddRightGroupbox("Auto")
	local ReachBox = Tabs.Main:AddRightGroupbox("Reach")
	local CameraBox = Tabs.Visuals:AddLeftGroupbox("Camera")
	local LightingBox = Tabs.Visuals:AddLeftGroupbox("Lighting")
	local ESPBox = Tabs.Visuals:AddRightGroupbox("ESP")
	local ESPSettings = Tabs.Visuals:AddRightGroupbox("Settings")
	local NotifyBox = Tabs.Visuals:AddRightGroupbox("Notifying")
	local BypassEntityBox = Tabs.Bypass:AddLeftGroupbox("Bypass Entities")
	local BypassBox = Tabs.Bypass:AddRightGroupbox("Bypass")

	RetroFloor:AddToggle("AntiLava", {
		Text = "Anti Lava",
		Default = false,
		Callback = function(Value)
			if Value then
				local rooms = workspace:FindFirstChild("CurrentRooms")
				if not rooms then return end
				for _, v in ipairs(rooms:GetDescendants()) do
					if v.Name == "Lava" and v:IsA("BasePart") then
						SetPartCanTouch(v, false)
					end
				end
			else
				for v in pairs(TrackedState.touchParts) do
					if v.Parent and v.Name == "Lava" then
						SetPartCanTouch(v, true)
					end
				end
			end
		end,
	})

	FoolsFloor:AddToggle("AntiBanana", {
		Text = "Anti Banana",
		Default = false,
		Callback = function(Value)
			for _, v in ipairs(workspace:GetChildren()) do
				if v.Name == "BananaPeel" and v:IsA("BasePart") then
					SetPartCanTouch(v, not Value)
				end
			end
		end,
	})

	local jeffToken = 0
	local function HandleJeff(v: Instance?)
		if not v or not v.Parent then return end
		jeffToken += 1
		local myToken = jeffToken
		task.spawn(function()
			local start = os.clock()
			while v.Parent and (os.clock() - start) < 10 and myToken == jeffToken and not Library.Unloaded do
				if v:IsA("Model") and v.PrimaryPart then
					if not IsNetworkOwner then break end
					local ok, owned = pcall(IsNetworkOwner, v.PrimaryPart)
					if ok and owned then break end
				end
				task.wait(0.05)
			end
			if not v.Parent or myToken ~= jeffToken or Library.Unloaded then return end
			local active = Toggles.AntiJeff and Toggles.AntiJeff.Value or false
			for _, i in ipairs(v:GetChildren()) do
				if i:IsA("BasePart") then
					SetPartCanTouch(i, not active)
				end
			end
			local hum = v:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.Health = active and 0 or 100
			end
		end)
	end

	FoolsFloor:AddToggle("AntiJeff", {
		Text = "Anti Jeff",
		Default = false,
		Callback = function()
			local v = workspace:FindFirstChild("JeffTheKiller")
			if v then
				HandleJeff(v)
			end
		end,
	})

	GameBox:AddButton({
		Text = "Revive",
		DoubleClick = true,
		Func = function()
			local rev = RemotesFolder and RemotesFolder:FindFirstChild("Revive")
			if rev and rev:IsA("RemoteEvent") then
				rev:FireServer()
			end
		end,
	})

	GameBox:AddButton({
		Text = "Play Again",
		DoubleClick = true,
		Func = function()
			local pa = RemotesFolder and RemotesFolder:FindFirstChild("PlayAgain")
			if pa and pa:IsA("RemoteEvent") then
				pa:FireServer()
			end
		end,
	})

	local Pressed = false
	GameBox:AddButton({
		Text = "Reset",
		DoubleClick = true,
		Func = function()
			Pressed = not Pressed
			local underwater = RemotesFolder and RemotesFolder:FindFirstChild("Underwater")
			if not Pressed then
				if underwater and underwater:IsA("RemoteEvent") then underwater:FireServer(false) end
				return
			end
			if ReplicateSignal and pcall(ReplicateSignal, LocalPlayer.Kill) then
				Pressed = false
				return
			end
			Notify("Double Click to stop", 5)
			task.spawn(function()
				while Pressed and not Library.Unloaded and LocalPlayer:GetAttribute("Alive") ~= false do
					if underwater and underwater:IsA("RemoteEvent") then
						underwater:FireServer(true)
					end
					task.wait()
				end
				if underwater and underwater:IsA("RemoteEvent") then
					underwater:FireServer(false)
				end
				Pressed = false
			end)
		end,
	})

	GameBox:AddButton({
		Text = "Lobby",
		DoubleClick = true,
		Func = function()
			local lob = RemotesFolder and RemotesFolder:FindFirstChild("Lobby")
			if lob and lob:IsA("RemoteEvent") then
				lob:FireServer()
			end
		end,
	})

	FoolsFloor:AddToggle("InfRevive", {
		Text = "Infinite Revive",
		Default = false,
	})

	FoolsFloor:AddToggle("DeleteSeekFE", {
		Text = "Delete Seek (FE)",
		Default = false,
		Callback = function(Value)
			if not Value then return end
			if not FireTouch then
				Notify("Executor lacks firetouchinterest", 3)
				return
			end
			local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
			local rooms = workspace:FindFirstChild("CurrentRooms")
			if not hrp or not hrp:IsA("BasePart") or not rooms then return end
			for _, v in ipairs(rooms:GetDescendants()) do
				if v.Name == "TriggerEventCollision" then
					Notify("Deleting Seek", 3)
					for _, i in ipairs(v:GetChildren()) do
						if i.Name == "Collision" and i:IsA("BasePart") then
							FireTouch(hrp, i, 0)
							task.wait()
							FireTouch(hrp, i, 1)
						end
					end
					task.wait(0.5)
					if v:FindFirstChild("Collision") then
						Notify("Failed to remove Seek", 3)
					else
						Notify("Deleted Seek Successfully", 3)
					end
				end
			end
		end,
	})

	RetroFloor:AddToggle("AntiWall", {
		Text = "Anti SeekWall",
		Default = false,
		Callback = function(Value)
			if Value then
				local rooms = workspace:FindFirstChild("CurrentRooms")
				if not rooms then return end
				for _, v in ipairs(rooms:GetDescendants()) do
					if v.Name == "ScaryWall" then
						for _, i in ipairs(v:GetChildren()) do
							if i:IsA("BasePart") then
								SetPartCanTouch(i, false)
							end
						end
					end
				end
			else
				for v in pairs(TrackedState.touchParts) do
					if v.Parent and v.Parent.Name == "ScaryWall" then
						SetPartCanTouch(v, true)
					end
				end
			end
		end,
	})

	RetroFloor:AddToggle("RealBridge", {
		Text = "Show Real Bridge",
		Default = false,
		Callback = function(Value)
			local rooms = workspace:FindFirstChild("CurrentRooms")
			if not rooms then return end
			for _, v in ipairs(rooms:GetDescendants()) do
				if v.Name == "Bridge" and v:IsA("BasePart") and v.CanCollide == false then
					v.Transparency = Value and 1 or 0
				end
			end
		end,
	})

	local Figures: { [Instance]: boolean } = {}
	MinesFloor:AddToggle("DeleteFigureFE", {
		Text = "Delete Figure (FE)",
		Default = false,
		Callback = function(Value)
			table.clear(Figures)
			if Value then
				local rooms = workspace:FindFirstChild("CurrentRooms")
				if not rooms then return end
				for _, v in ipairs(rooms:GetDescendants()) do
					if v.Name == "FigureRig" or v.Name == "FigureRagdoll" then
						Figures[v] = true
					end
				end
			end
		end,
	})

	MinesFloor:AddToggle("ShowPath", {
		Text = "Show Path (Seek / Halt / Nest)",
		Default = false,
		Callback = function(Value)
			if Value then
				MinecartNodesCtrl.Refresh()
				HaltPathCtrl.Refresh()
				NestAnchorPathCtrl.Refresh(true)
				local rooms = workspace:FindFirstChild("CurrentRooms")
				if rooms then
					for _, v in ipairs(rooms:GetDescendants()) do
						if v.Name == "SeekGuidingLight" and v:IsA("BasePart") then
							ShowSeekPath(v)
						end
					end
				end
			else
				MinecartNodesCtrl.Clear()
				HaltPathCtrl.Clear()
				NestAnchorPathCtrl.Clear()
				SeekPath:ClearAllChildren()
			end
		end,
	})

	MinesFloor:AddToggle("FixBrokenBridge", {
		Text = "Fix Broken Bridge",
		Default = false,
		Callback = function(Value)
			if Value then
				local rooms = workspace:FindFirstChild("CurrentRooms")
				if not rooms then return end
				for _, v in ipairs(rooms:GetDescendants()) do
					if v.Name == "Bridge" then
						FixBridge(v)
					end
				end
			else
				for b in pairs(TrackedState.bridgeBarriers) do
					if b.Parent then
						b:Destroy()
					end
				end
				table.clear(TrackedState.bridgeBarriers)
			end
		end,
	})

	local DuckBoards: { [Instance]: boolean } = {}
	local Nodes: { [Instance]: boolean } = {}

	local AutoMinecartCtrl = {}
	do
		local notifiedRide = false
		local lastCrouchState = false

		local function setCartCrouch(wantCrouch: boolean)
			if RequiredMainGame then
				RequiredMainGame.crouching = wantCrouch
				if wantCrouch ~= lastCrouchState and typeof(RequiredMainGame.crouch) == "function" then
					lastCrouchState = wantCrouch
					pcall(RequiredMainGame.crouch, wantCrouch)
				end
			end
			lastCrouchState = wantCrouch
		end

		function AutoMinecartCtrl.Stop()
			ControlsMoveOverride.SetMinecart(nil)
			if lastCrouchState or (RequiredMainGame and RequiredMainGame.crouching) then
				setCartCrouch(false)
			end
			lastCrouchState = false
		end

		function AutoMinecartCtrl.Reset()
			notifiedRide = false
			AutoMinecartCtrl.Stop()
		end

		function AutoMinecartCtrl.Step(char: Model, hrp: BasePart)
			local rig = Camera and (Camera:FindFirstChild("MinecartRig") or Camera:FindFirstChild("MinecartRigOld"))
			if not rig or char:GetAttribute("Minecarting") == false then
				if notifiedRide and LatestRoom.Value >= 49 then
					notifiedRide = false
					LocalPlayer:SetAttribute("NotifyMinecart", false)
					Notify("[Auto Minecart] YOU CAN MOVE", 5)
					AutoMinecartCtrl.Stop()
					if Toggles.AutoMinecart and Toggles.AutoMinecart.Value then
						Toggles.AutoMinecart:SetValue(false)
					end
					return
				end
				AutoMinecartCtrl.Stop()
				return
			end

			if not notifiedRide then
				notifiedRide = true
				LocalPlayer:SetAttribute("NotifyMinecart", true)
				Notify("[Auto Minecart] DONT MOVE", 5)
			end

			local rootPart = rig:FindFirstChild("Root")
			local refPart: BasePart = (rootPart and rootPart:IsA("BasePart")) and rootPart or hrp
			local refPos = refPart.Position
			local refCF = refPart.CFrame
			local refLook = refCF.LookVector

			local chains = MinecartNodesCtrl.GetAllChains()
			local bestChain: { any }? = nil
			local bestIdx = 0
			local bestDistSq = math.huge

			for _, chain in ipairs(chains) do
				for idx, nodeObj in ipairs(chain) do
					local p = rawget(nodeObj, "_part")
					if typeof(p) == "Instance" and p:IsA("BasePart") and p.Parent then
						local d = p.Position - refPos
						local dSq = d:Dot(d)
						if dSq < bestDistSq then
							bestDistSq = dSq
							bestChain = chain
							bestIdx = idx
						end
					end
				end
			end

			local wantDir = "None"
			local shouldCrouch = false

			if bestChain and bestIdx > 0 then
				local chainLen = #bestChain

				local inZone = false
				for k = math.max(1, bestIdx - 25), bestIdx do
					local p = rawget(bestChain[k], "_part")
					if typeof(p) == "Instance" then
						local ev = p:GetAttribute("MinecartNodeEvent")
						if ev == "CrouchBegin" then
							inZone = true
						elseif ev == "CrouchEnd" then
							inZone = false
						end
					end
				end
				if inZone then
					shouldCrouch = true
				end

				if not shouldCrouch then
					for k = math.max(1, bestIdx - 2), math.min(chainLen, bestIdx + 5) do
						local p = rawget(bestChain[k], "_part")
						if typeof(p) == "Instance" and p:IsA("BasePart") and p.Parent then
							local ev = p:GetAttribute("MinecartNodeEvent")
							if ev == "CrouchObstacle" or ev == "CrouchBegin" then
								local delta = p.Position - refPos
								if delta.Magnitude <= 52 and (k >= bestIdx or delta:Dot(refLook) > -18) then
									shouldCrouch = true
									break
								end
							end
						end
					end
				end

				for k = bestIdx, math.min(chainLen - 1, bestIdx + 5) do
					local curNode = bestChain[k]
					local nextWin = bestChain[k + 1]
					local curPart = rawget(curNode, "_part")
					if typeof(curPart) == "Instance" and curPart:IsA("BasePart") and curPart.Parent then
						local delta = curPart.Position - refPos
						local ahead = (k > bestIdx) or (delta:Dot(refLook) > -2)
						if ahead and delta.Magnitude <= 60 then
							local straight = rawget(curNode, "StraightNode")
							local left = rawget(curNode, "LeftNode")
							local right = rawget(curNode, "RightNode")
							if (left ~= straight) or (right ~= straight) or (curPart:GetAttribute("ForceConnect") ~= nil) then
								if straight and nextWin == straight then
									wantDir = "None"
								elseif left and nextWin == left then
									wantDir = "Left"
								elseif right and nextWin == right then
									wantDir = "Right"
								else
									wantDir = "None"
								end
								break
							end
						end
					end
				end
			end

			if not shouldCrouch then
				for v in pairs(DuckBoards) do
					if not v.Parent then
						DuckBoards[v] = nil
					elseif v:IsA("PVInstance") then
						local delta = v:GetPivot().Position - refPos
						if delta.Magnitude <= 45 and delta:Dot(refLook) > -14 then
							shouldCrouch = true
							break
						end
					end
				end
			end

			setCartCrouch(shouldCrouch)

			if wantDir == "None" then
				ControlsMoveOverride.SetMinecart(Vector3.zero)
			else
				local targetAttach = (wantDir == "Left") and refPart:FindFirstChild("IdleLeft") or refPart:FindFirstChild("IdleRight")
				local worldDir: Vector3
				if targetAttach and targetAttach:IsA("Attachment") then
					worldDir = (targetAttach.WorldPosition - refPos) * Vector3.new(1, 0, 1)
				else
					worldDir = ((wantDir == "Left") and -refCF.RightVector or refCF.RightVector) * Vector3.new(1, 0, 1)
				end
				if worldDir.Magnitude < 0.001 then
					ControlsMoveOverride.SetMinecart(Vector3.new(wantDir == "Left" and -1 or 1, 0, 0))
				else
					local ax = (RequiredMainGame and tonumber(RequiredMainGame.ax)) or 0
					local camLookFlat = ((refCF * CFrame.Angles(0, math.rad(ax), 0)).LookVector) * Vector3.new(1, 0, 1)
					if camLookFlat.Magnitude < 0.001 then
						camLookFlat = refLook * Vector3.new(1, 0, 1)
					end
					local camCF = CFrame.lookAt(Vector3.zero, camLookFlat.Unit)
					local localVec = camCF:VectorToObjectSpace(worldDir.Unit)
					local flatLocal = Vector3.new(localVec.X, 0, localVec.Z)
					ControlsMoveOverride.SetMinecart(flatLocal.Magnitude > 0.001 and flatLocal.Unit or Vector3.new(wantDir == "Left" and -1 or 1, 0, 0))
				end
			end
		end
	end

	MinesFloor:AddToggle("AutoMinecart", {
		Text = "Auto Minecart",
		Risky = true,
		Default = false,
		Callback = function(Value)
			table.clear(Nodes)
			table.clear(DuckBoards)
			if Value then
				local rooms = workspace:FindFirstChild("CurrentRooms")
				if rooms then
					for _, v in ipairs(rooms:GetDescendants()) do
						if v.Name == "DuckBoard" then
							DuckBoards[v] = true
						end
					end
				end
			else
				AutoMinecartCtrl.Reset()
			end
		end,
	})

	local Anchors: { [Instance]: boolean } = {}
	local AnchorCooldowns = setmetatable({}, { __mode = "k" })
	local AnchorAttemptIdx = setmetatable({}, { __mode = "k" })
	local RefreshNamecallGuard = function() end

	MinesFloor:AddToggle("AutoAnchorSolver", {
		Text = "Auto Anchor Solver",
		Default = false,
		Callback = function(Value)
			table.clear(Anchors)
			table.clear(AnchorAttemptIdx)
			if Value then
				local rooms = workspace:FindFirstChild("CurrentRooms")
				if not rooms then return end
				for _, v in ipairs(rooms:GetDescendants()) do
					if v.Name == "MinesAnchor" then
						Anchors[v] = true
					end
				end
			end
		end,
	})

	MinesFloor:AddToggle("AntiSeekFlood", {
		Text = "Anti Water / Flood",
		Default = false,
		Tooltip = "Disables underwater immersion/damage (WaterStuff) and Seek flood triggers",
		Callback = function(Value)
			RefreshNamecallGuard()
			WaterBypass.SetEnabled(Value)
			if Value then
				local rooms = workspace:FindFirstChild("CurrentRooms")
				if not rooms then return end
				for _, v in ipairs(rooms:GetDescendants()) do
					if v.Name == "SeekFloodline" and v:IsA("BasePart") then
						v.CanCollide = true
						TrackedState.floodlines[v] = true
					end
				end
			else
				for v in pairs(TrackedState.floodlines) do
					if v.Parent then
						v.CanCollide = false
					end
				end
				table.clear(TrackedState.floodlines)
			end
		end,
	})

	do
		local TrackedTerminals: { [Instance]: boolean } = {}
		local TrackedLaptops: { [Instance]: boolean } = {}
		local TerminalCooldowns = setmetatable({}, { __mode = "k" })
		local LaptopCooldowns = setmetatable({}, { __mode = "k" })
		local SolvingTerminals = setmetatable({}, { __mode = "k" })
		local ClockESPLabels = setmetatable({}, { __mode = "k" })
		local ClockColor = Color3.fromRGB(143, 201, 255)
		local FMNESPLabels = setmetatable({}, { __mode = "k" })
		local FMNSafeColor = Color3.fromRGB(80, 255, 120)
		local FMNTrapColor = Color3.fromRGB(255, 75, 75)
		local CachedFMNBaseRoom: Instance? = nil
		local CachedFMNBaseBuckets: { [string]: { any } } = {}
		local FMNPersonalSeenAt = setmetatable({}, { __mode = "k" })
		local SecretLaptopHooked = false
		local MinigameWasOpen = false
		local LastMinigameClosedAt = 0
		local LastClockObserveAt = 0
		local LastClockESPAt = 0
		local LastFMNESPAt = 0
		local LastTerminalScanAt = 0
		local LastLaptopScanAt = 0

		local function triggerPrompt(prompt: ProximityPrompt)
			local fireppFunc = Firepp or fireproximityprompt
			if fireppFunc and pcall(fireppFunc, prompt) then
				return true
			end
			if pcall(function()
				prompt:InputHoldBegin()
				prompt:InputHoldEnd()
			end) then
				return true
			end
			if getcons then
				local okList, signalConns = pcall(getcons, prompt.Triggered)
				if okList and type(signalConns) == "table" then
					for _, conn in ipairs(signalConns) do
						if conn.Enabled ~= false and conn.State ~= false and conn.Fire then
							task.spawn(pcall, conn.Fire, conn, LocalPlayer)
							return true
						end
					end
				end
			end
			return false
		end

		local function getClockESPTarget(clock: Instance): Instance?
			if not clock or not clock.Parent then return nil end
			if clock:IsA("BasePart") or (clock:IsA("Model") and clock.PrimaryPart) then
				return clock
			end
			return clock:FindFirstChild("Base") or clock:FindFirstChildWhichIsA("BasePart")
		end

		function ArchivesCtrl.ClearClockESP()
			for target in pairs(ClockESPLabels) do
				ESPLibrary:RemoveESP(target)
			end
			table.clear(ClockESPLabels)
		end

		function ArchivesCtrl.RefreshClockESP()
			if HubUnloaded or Library.Unloaded or not (Toggles.ArchivesClockESP and Toggles.ArchivesClockESP.Value) then
				return
			end
			local activeTargets = {}
			local currentRoomNum = tonumber(LocalPlayer:GetAttribute("CurrentRoom")) or 0
			local rooms = workspace:FindFirstChild("CurrentRooms")
			local curRoom = rooms and rooms:FindFirstChild(tostring(currentRoomNum))
			local nextRoom = rooms and rooms:FindFirstChild(tostring(currentRoomNum + 1))
			local gd = ReplicatedStorage:FindFirstChild("GameData")
			local obsVal = gd and gd:FindFirstChild("ArchivesClockObservation")
			local isObs = (obsVal and obsVal:IsA("BoolValue") and obsVal.Value == true)
			for _, clock in ipairs(CollectionService:GetTagged("ArchivesClock")) do
				local inAllowedRoom = (curRoom ~= nil and clock:IsDescendantOf(curRoom))
				or (nextRoom ~= nil and clock:IsDescendantOf(nextRoom))
				if inAllowedRoom then
					local target = getClockESPTarget(clock)
					if target then
						activeTargets[target] = true
						local timeFolder = clock:FindFirstChild("Time")
						local timeLbl = timeFolder and timeFolder:FindFirstChild("TextLabel")
						local timeStr = (timeLbl and timeLbl:IsA("TextLabel") and timeLbl.Text ~= "") and (" " .. timeLbl.Text) or ""
						local txt = "Clock" .. timeStr .. (isObs and " [OBS]" or "")
						local prevTxt = ClockESPLabels[target]
						if prevTxt ~= txt then
							ClockESPLabels[target] = txt
							if prevTxt ~= nil and typeof(ESPLibrary.UpdateESP) == "function" then
								ESPLibrary:UpdateESP(target, txt, ClockColor)
							else
								AddESP(target, txt, ClockColor)
							end
						end
					end
				end
			end
			for target in pairs(ClockESPLabels) do
				if not activeTargets[target] then
					ClockESPLabels[target] = nil
					ESPLibrary:RemoveESP(target)
				end
			end
		end

		function ArchivesCtrl.SetClockESPColor(color)
			ClockColor = color
			if Toggles.ArchivesClockESP and Toggles.ArchivesClockESP.Value then
				for target in pairs(ClockESPLabels) do
					if typeof(ESPLibrary.UpdateESP) == "function" then
						ESPLibrary:UpdateESP(target, nil, ClockColor)
					end
				end
				ArchivesCtrl.RefreshClockESP()
			end
		end

		local FMN_ROOM_WHITELIST = {
			Animated = true,
			Assets = true,
			BeforeLights = true,
			EntranceVoid = true,
			ExitVoid = true,
			ForgetMeNotVineDoors = true,
			NodeGraph = true,
			Parts = true,
			RoomEntrance = true,
			RoomExit = true,
			Door = true,
			ForgetMeNots = true,
			ArchivesLightingLogic = true,
		}

		local function hasFMNGreenTint(c: Color3): boolean
			return c.G > 0.2 and c.G > (c.R * 1.45) and c.G > (c.B * 1.45)
		end

		local function getFMNCanonicalFrame(root: Instance?): CFrame?
			if not root then return nil end
			local entV = root:FindFirstChild("EntranceVoid")
			local exitV = root:FindFirstChild("ExitVoid")
			if entV and exitV and entV:IsA("PVInstance") and exitV:IsA("PVInstance") then
				local p1 = entV:GetPivot().Position
				local p2 = exitV:GetPivot().Position
				local flat2 = Vector3.new(p2.X, p1.Y, p2.Z)
				if (flat2 - p1).Magnitude > 1 then
					return CFrame.lookAt(p1, flat2, Vector3.yAxis)
				end
			end
			return nil
		end

		local function collectFMNSignatures(root: Instance, frame: CFrame): { [string]: { any } }
			local buckets: { [string]: { any } } = {}
			local function fmtV3(v: Vector3): string
				return string.format("%.2f,%.2f,%.2f", v.X, v.Y, v.Z)
			end
			local function fmtC3(c: Color3): string
				return string.format("%d,%d,%d", math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255))
			end

			local function walk(inst: Instance, relPath: string)
				if inst:IsA("WeldConstraint") or inst:IsA("ManualWeld") or inst:IsA("Weld")
				or inst:IsA("Motor6D") or inst:IsA("PathfindingModifier")
				or inst:IsA("UIPadding") or inst:IsA("UIStroke")
				or inst:IsA("Highlight") or inst:IsA("BillboardGui") then
					return
				end
				if inst:IsA("Model") and Players:GetPlayerFromCharacter(inst) ~= nil then
					return
				end

				local p = relPath .. "/" .. inst.Name
				local pos: Vector3? = nil
				local look: Vector3? = nil
				local up: Vector3? = nil
				local extra = ""

				if inst:IsA("BasePart") then
					pos = frame:PointToObjectSpace(inst.Position)
					look = frame:VectorToObjectSpace(inst.CFrame.LookVector)
					up = frame:VectorToObjectSpace(inst.CFrame.UpVector)
					local savedMat = inst:GetAttribute("Mat")
					local matName = (typeof(savedMat) == "EnumItem" and savedMat.Name)
					or (savedMat ~= nil and tostring(savedMat))
					or inst.Material.Name
					extra = string.format("%s|%s|%s:%s|%.2f|%s",
						fmtV3(inst.Size), fmtC3(inst.Color), matName, inst.MaterialVariant, inst.Transparency, tostring(inst.CanCollide))
					if inst:IsA("MeshPart") then
						pcall(function()
							if inst.MeshId ~= "" then extra ..= "|M=" .. inst.MeshId end
							if inst.TextureID ~= "" then extra ..= "|T=" .. inst.TextureID end
						end)
					end
				elseif inst:IsA("Model") then
					local cf = inst:GetPivot()
					pos = frame:PointToObjectSpace(cf.Position)
					look = frame:VectorToObjectSpace(cf.LookVector)
					up = frame:VectorToObjectSpace(cf.UpVector)
				elseif inst:IsA("Attachment") then
					pos = frame:PointToObjectSpace(inst.WorldPosition)
				elseif inst:IsA("Light") or inst:IsA("Decal") or inst:IsA("Texture")
				or inst:IsA("SpecialMesh") or inst:IsA("SurfaceAppearance")
				or inst:IsA("SurfaceGui") or inst:IsA("TextLabel")
				or inst:IsA("ImageLabel") or inst:IsA("Sound") or inst:IsA("ParticleEmitter") then
					local par = inst.Parent
					pos = (par and par:IsA("BasePart") and frame:PointToObjectSpace(par.Position))
					or (par and par:IsA("Attachment") and frame:PointToObjectSpace(par.WorldPosition))
					or Vector3.zero
					if inst:IsA("PointLight") or inst:IsA("SpotLight") or inst:IsA("SurfaceLight") then
						local lt: any = inst
						extra = string.format("%s|%.1f|%.1f|%s", tostring(lt.Enabled), tonumber(lt.Brightness) or 0, tonumber(lt.Range) or 0, fmtC3(lt.Color))
					elseif inst:IsA("Texture") then
						extra = string.format("%s|%.2f|%s|%.2f,%.2f", tostring(inst.Texture), inst.Transparency, fmtC3(inst.Color3), inst.StudsPerTileU, inst.StudsPerTileV)
					elseif inst:IsA("Decal") then
						extra = string.format("%s|%.2f|%s", tostring(inst.Texture), inst.Transparency, fmtC3(inst.Color3))
					elseif inst:IsA("SpecialMesh") then
						local mId, tId = "", ""
						pcall(function() mId = inst.MeshId; tId = inst.TextureId end)
						extra = string.format("%s|%s|%s|%s", inst.MeshType.Name, fmtV3(inst.Scale), mId, tId)
					elseif inst:IsA("SurfaceAppearance") then
						local cm, rm = "", ""
						pcall(function() cm = inst.ColorMap; rm = inst.RoughnessMap end)
						extra = cm .. "|" .. rm
					elseif inst:IsA("SurfaceGui") then
						extra = tostring(inst.Enabled)
					elseif inst:IsA("TextLabel") then
						extra = string.format("%s|%s|%s", tostring(inst.Visible), inst.Text, fmtC3(inst.TextColor3))
					elseif inst:IsA("ImageLabel") then
						extra = string.format("%s|%s|%s", tostring(inst.Visible), tostring(inst.Image), fmtC3(inst.ImageColor3))
					elseif inst:IsA("Sound") then
						extra = string.format("%s|%s|%.2f", tostring(inst.SoundId), tostring(inst.Playing), inst.Volume)
					elseif inst:IsA("ParticleEmitter") then
						extra = string.format("%s|%.1f|%s", tostring(inst.Enabled), inst.Rate, tostring(inst.Texture))
					end
				end

				if pos then
					local key = p .. " [" .. inst.ClassName .. "]"
					local bucket = buckets[key]
					if not bucket then
						bucket = {}
						buckets[key] = bucket
					end
					table.insert(bucket, { name = inst.Name, pos = pos, look = look, up = up, extra = extra })
				end

				for _, ch in ipairs(inst:GetChildren()) do
					walk(ch, p)
				end
			end

			for _, top in ipairs({ "Assets", "Parts", "Animated", "EntranceVoid", "ExitVoid" }) do
				local f = root:FindFirstChild(top)
				if f then
					if top == "EntranceVoid" or top == "ExitVoid" then
						walk(f, "Root")
					else
						for _, ch in ipairs(f:GetChildren()) do
							walk(ch, top)
						end
					end
				end
			end
			return buckets
		end

		local function detectFMNAnomaly(curRoom: Instance, personalRoom: Instance): (boolean, string)
			for _, ch in ipairs(personalRoom:GetChildren()) do
				if not FMN_ROOM_WHITELIST[ch.Name] and ch.Name ~= curRoom.Name then
					if not (ch:IsA("Model") and Players:GetPlayerFromCharacter(ch) ~= nil) then
						return true, "Extra: " .. ch.Name
					end
				end
			end

			if hasFMNGreenTint(Lighting.FogColor) then
				return true, "GreenFog"
			end
			for _, ch in ipairs(Lighting:GetChildren()) do
				if ch:IsA("Atmosphere") and (hasFMNGreenTint(ch.Color) or hasFMNGreenTint(ch.Decay)) then
					return true, "GreenFog"
				elseif ch:IsA("ColorCorrectionEffect") and ch.Name ~= "DailyRunColorCorrection"
				and (ch.Enabled or ch:GetAttribute("OldCCEnabled") == true)
				and hasFMNGreenTint(ch.TintColor) then
					return true, "GreenFog"
				end
			end
			if Camera then
				for _, ch in ipairs(Camera:GetChildren()) do
					if ch:IsA("Atmosphere") and (hasFMNGreenTint(ch.Color) or hasFMNGreenTint(ch.Decay)) then
						return true, "GreenFog"
					elseif ch:IsA("ColorCorrectionEffect")
					and (ch.Enabled or ch:GetAttribute("OldCCEnabled") == true)
					and hasFMNGreenTint(ch.TintColor) then
						return true, "GreenFog"
					end
				end
			end

			if CachedFMNBaseRoom ~= curRoom then
				local baseF = getFMNCanonicalFrame(curRoom)
				if not baseF then
					return false, "NoBaseFrame"
				end
				CachedFMNBaseRoom = curRoom
				CachedFMNBaseBuckets = collectFMNSignatures(curRoom, baseF)
			end

			local persF = getFMNCanonicalFrame(personalRoom)
			if not persF then
				return true, "VoidChanged"
			end

			local pBuckets = collectFMNSignatures(personalRoom, persF)
			local reason: string? = nil
			local diffCount = 0

			for k, bList in pairs(CachedFMNBaseBuckets) do
				local pList = pBuckets[k]
				if not pList then
					diffCount += #bList
					if not reason then
						reason = "Missing: " .. bList[1].name
					end
				elseif #bList == 1 and #pList == 1 then
					local bItem = bList[1]
					local pItem = pList[1]
					local d = (bItem.pos - pItem.pos).Magnitude
					if d <= 1.2 then
						if d > 0.25 then
							diffCount += 1
							if not reason then reason = "Moved: " .. bItem.name end
						elseif bItem.look and pItem.look and bItem.look:Dot(pItem.look) < 0.992 then
							diffCount += 1
							if not reason then reason = "Rotated: " .. bItem.name end
						elseif bItem.up and pItem.up and bItem.up:Dot(pItem.up) < 0.992 then
							diffCount += 1
							if not reason then reason = "Tilted: " .. bItem.name end
						elseif bItem.extra ~= pItem.extra then
							diffCount += 1
							if not reason then reason = "Changed: " .. bItem.name end
						end
					else
						diffCount += 1
						if not reason then reason = "Missing: " .. bItem.name end
					end
				else
					local usedP = {}
					for _, bItem in ipairs(bList) do
						local bestIdx, bestDist = nil, 999999
						for j, pItem in ipairs(pList) do
							if not usedP[j] then
								local d = (bItem.pos - pItem.pos).Magnitude
								if d < bestDist then
									bestDist = d
									bestIdx = j
								end
							end
						end
						if bestIdx and bestDist <= 1.2 then
							usedP[bestIdx] = true
							local pItem = pList[bestIdx]
							if bestDist > 0.25 then
								diffCount += 1
								if not reason then reason = "Moved: " .. bItem.name end
							elseif bItem.look and pItem.look and bItem.look:Dot(pItem.look) < 0.992 then
								diffCount += 1
								if not reason then reason = "Rotated: " .. bItem.name end
							elseif bItem.up and pItem.up and bItem.up:Dot(pItem.up) < 0.992 then
								diffCount += 1
								if not reason then reason = "Tilted: " .. bItem.name end
							elseif bItem.extra ~= pItem.extra then
								diffCount += 1
								if not reason then reason = "Changed: " .. bItem.name end
							end
						else
							diffCount += 1
							if not reason then reason = "Missing: " .. bItem.name end
						end
					end
					if #pList > #bList then
						diffCount += (#pList - #bList)
						if not reason then
							reason = "Extra: " .. pList[1].name
						end
					end
				end
			end

			for k, pList in pairs(pBuckets) do
				if not CachedFMNBaseBuckets[k] then
					diffCount += #pList
					if not reason then
						reason = "Extra: " .. pList[1].name
					end
				end
			end

			if diffCount > 0 then
				if diffCount > 15 and reason and string.sub(reason, 1, 8) == "Changed:" then
					return true, string.format("RoomAltered x%d", diffCount)
				end
				return true, reason or ("Diff x" .. tostring(diffCount))
			end
			return false, "Clear"
		end

		function ArchivesCtrl.ClearFMNESP()
			for target in pairs(FMNESPLabels) do
				ESPLibrary:RemoveESP(target)
			end
			table.clear(FMNESPLabels)
		end

		function ArchivesCtrl.RefreshFMNESP(forceNow: boolean?)
			if HubUnloaded or Library.Unloaded or not (Toggles.ArchivesFMNESP and Toggles.ArchivesFMNESP.Value) then
				return
			end
			for target in pairs(FMNESPLabels) do
				if not target.Parent or not target:IsDescendantOf(workspace) then
					FMNESPLabels[target] = nil
					ESPLibrary:RemoveESP(target)
				end
			end

			local activeTargets = {}
			local currentRoomNum = tonumber(LocalPlayer:GetAttribute("CurrentRoom"))
			local rooms = workspace:FindFirstChild("CurrentRooms")
			local curRoom = (rooms and currentRoomNum ~= nil) and rooms:FindFirstChild(tostring(currentRoomNum)) or nil
			local personalRoom = (curRoom and curRoom:GetAttribute("LoadModulesReady") == true)
			and curRoom:FindFirstChild(LocalPlayer.Name)
			or nil

			if not personalRoom and CachedFMNBaseRoom and CachedFMNBaseRoom ~= curRoom then
				CachedFMNBaseRoom = nil
				table.clear(CachedFMNBaseBuckets)
			end

			if curRoom and personalRoom then
				if forceNow then
					FMNPersonalSeenAt[personalRoom] = os.clock() - 1
				elseif FMNPersonalSeenAt[personalRoom] == nil then
					FMNPersonalSeenAt[personalRoom] = os.clock()
				end
				if (os.clock() - FMNPersonalSeenAt[personalRoom]) < 0.4 then
					return
				end

				local vineDoors = {}
				for _, ch in ipairs(personalRoom:GetChildren()) do
					if ch.Name == "ForgetMeNotVineDoors" and ch:IsA("Model") then
						table.insert(vineDoors, ch)
					end
				end

				if #vineDoors > 0 then
					local hasAnomaly, reason = detectFMNAnomaly(curRoom, personalRoom)
					local entDoorPart: BasePart? = nil
					for _, d in ipairs(personalRoom:GetDescendants()) do
						if d:IsA("BasePart") and CollectionService:HasTag(d, "EntranceFMN") then
							entDoorPart = d
							break
						end
					end
					local persF = getFMNCanonicalFrame(personalRoom)

					for _, vd in ipairs(vineDoors) do
						local base = vd:FindFirstChild("Base")
						local pos = (base and base:IsA("BasePart")) and base.Position or vd:GetPivot().Position
						local isBack = false
						if entDoorPart and (pos - entDoorPart.Position).Magnitude < 6 then
							isBack = true
						elseif base and base:GetAttribute("BaseDirection") ~= nil then
							isBack = true
						elseif persF and persF:PointToObjectSpace(pos).Z > -25 then
							isBack = true
						end

						local isSafe = (hasAnomaly and isBack) or (not hasAnomaly and not isBack)
						local dirTag = isBack and "BACK" or "FWD"
						local txt = isSafe
						and string.format("SAFE [%s] (%s)", dirTag, reason)
						or string.format("TRAP [%s]", dirTag)
						local col = isSafe and FMNSafeColor or FMNTrapColor

						activeTargets[vd] = true
						local prev = FMNESPLabels[vd]
						if not prev or prev.txt ~= txt or prev.col ~= col then
							FMNESPLabels[vd] = { txt = txt, col = col }
							if prev ~= nil and typeof(ESPLibrary.UpdateESP) == "function" then
								ESPLibrary:UpdateESP(vd, txt, col)
							else
								AddESP(vd, txt, col)
							end
						end
					end
				end
			end

			for target in pairs(FMNESPLabels) do
				if not activeTargets[target] then
					FMNESPLabels[target] = nil
					ESPLibrary:RemoveESP(target)
				end
			end
		end

		function ArchivesCtrl.SetFMNColors(safeCol, trapCol)
			if safeCol then FMNSafeColor = safeCol end
			if trapCol then FMNTrapColor = trapCol end
			if Toggles.ArchivesFMNESP and Toggles.ArchivesFMNESP.Value then
				ArchivesCtrl.RefreshFMNESP(true)
			end
		end

		function ArchivesCtrl.IsInMinigameOrCutscene()
			local pg = LocalPlayer:FindFirstChild("PlayerGui")
			local mui = pg and pg:FindFirstChild("MainUI")
			local backout = mui and mui:FindFirstChild("MinigameBackout")
			if backout and backout:IsA("GuiObject") and backout.Visible then
				return true
			end
			if RequiredMainGame and (RequiredMainGame.stopcam == true or RequiredMainGame.freemouse == true) then
				return true
			end
			return false
		end

		function ArchivesCtrl.IsPromptBlocked(prompt, now)
			if not prompt or not prompt.Parent then return true end
			local n = prompt.Name
			if n == "ActivateEventPrompt" then
				local term = prompt.Parent
				if term:FindFirstChild("TerminalRemote") then
					if term:GetAttribute("Activated") == true or term:GetAttribute("Occupied") == true then
						return true
					end
					if (now - LastMinigameClosedAt) < 2.0 then
						return true
					end
				end
			elseif n == "LaptopPrompt" then
				local lap = prompt.Parent
				if lap:FindFirstChild("LaptopRemote") then
					if lap:GetAttribute("Ejected") == true then
						return true
					end
					if (now - LastMinigameClosedAt) < 2.0 then
						return true
					end
				end
			end
			return false
		end

		function ArchivesCtrl.SolveDoorShut(termInst, sendRelease)
			if HubUnloaded or Library.Unloaded or not termInst or not termInst.Parent or SolvingTerminals[termInst] then
				return
			end
			if termInst:GetAttribute("Activated") then
				return
			end
			local remote = termInst:FindFirstChild("TerminalRemote")
			if not remote or not remote:IsA("RemoteFunction") then
				return
			end

			SolvingTerminals[termInst] = true
			local okSolved = false
			pcall(function()
				local fetched = remote:InvokeServer("Fetch")
				if type(fetched) ~= "table" or fetched.done then
					return
				end
				for _ = 1, 4 do
					if HubUnloaded or Library.Unloaded or not termInst.Parent or termInst:GetAttribute("Activated") then
						return
					end
					if remote:InvokeServer("Begin") then
						break
					end
					task.wait(0.12)
				end
				task.wait(0.72)
				for _ = 1, 4 do
					if HubUnloaded or Library.Unloaded or not termInst.Parent or termInst:GetAttribute("Activated") then
						okSolved = true
						return
					end
					if remote:InvokeServer("Complete") then
						okSolved = true
						break
					end
					task.wait(0.2)
				end
			end)
			if sendRelease then
				pcall(remote.InvokeServer, remote, "Release")
			end
			SolvingTerminals[termInst] = nil
			if okSolved and not HubUnloaded and not Library.Unloaded then
				Notify("Solved Door Shut Terminal", 2)
			end
		end

		function ArchivesCtrl.InstallHooks()
			local hf = ClientBypass.hookFunc
			if HubUnloaded or Library.Unloaded or not Require or not hf then
				return
			end
			local floorRep = ReplicatedStorage:FindFirstChild("FloorReplicated")
			local minigames = floorRep and floorRep:FindFirstChild("Minigames")
			if not minigames then return end

			local termMod = minigames:FindFirstChild("ArchivesTerminal")
			if termMod and termMod:IsA("ModuleScript") then
				local okReq, fn = pcall(Require, termMod)
				if okReq and type(fn) == "function" then
					if not ClientBypass.hookedFns[fn] then
						local oldFn
						local wrapper = function(mgArg, termInst, ...)
							if not HubUnloaded and not Library.Unloaded and Toggles.AutoDoorShut and Toggles.AutoDoorShut.Value then
								if typeof(termInst) == "Instance" and (termInst:GetAttribute("Type") or "ElevatorLock") == "DoorShut" then
									task.spawn(ArchivesCtrl.SolveDoorShut, termInst, true)
									return
								end
							end
							return oldFn(mgArg, termInst, ...)
						end
						local okHook, res = pcall(hf, fn, wrapper)
						if okHook and type(res) == "function" then
							oldFn = res
							ClientBypass.hookedFns[fn] = { old = oldFn, mod = termMod }
						end
					end
				end

				local typesFolder = termMod:FindFirstChild("Types")
				local dsMod = typesFolder and typesFolder:FindFirstChild("DoorShut")
				if dsMod and dsMod:IsA("ModuleScript") then
					local okDS, dsFn = pcall(Require, dsMod)
					if okDS and type(dsFn) == "function" then
						if not ClientBypass.hookedFns[dsFn] then
							local oldDS
							local wrapper = function(ctx, ...)
								if not HubUnloaded and not Library.Unloaded and Toggles.AutoDoorShut and Toggles.AutoDoorShut.Value and type(ctx) == "table" then
									task.spawn(function()
										ArchivesCtrl.SolveDoorShut(ctx.anchor, false)
										if typeof(ctx.back) == "function" then
											pcall(ctx.back)
										end
									end)
									return { keyIcons = {} }
								end
								return oldDS(ctx, ...)
							end
							local okHook, res = pcall(hf, dsFn, wrapper)
							if okHook and type(res) == "function" then
								oldDS = res
								ClientBypass.hookedFns[dsFn] = { old = oldDS, mod = dsMod }
							end
						end
					end
				end
			end

			local lapMod = minigames:FindFirstChild("SecretLaptop")
			if lapMod and lapMod:IsA("ModuleScript") then
				local okReq, fn = pcall(Require, lapMod)
				if okReq and type(fn) == "function" then
					if not ClientBypass.hookedFns[fn] then
						local oldFn
						local wrapper = function(mgArg, laptopInst, ...)
							if not HubUnloaded and not Library.Unloaded and Toggles.AutoEjectLaptop and Toggles.AutoEjectLaptop.Value then
								if typeof(laptopInst) == "Instance" and not laptopInst:GetAttribute("Ejected") then
									local lr = laptopInst:FindFirstChild("LaptopRemote")
									if lr and lr:IsA("RemoteEvent") then
										lr:FireServer("Eject")
										Notify("Ejected Secret Laptop", 2)
										return
									end
								end
							end
							return oldFn(mgArg, laptopInst, ...)
						end
						local okHook, res = pcall(hf, fn, wrapper)
						if okHook and type(res) == "function" then
							oldFn = res
							ClientBypass.hookedFns[fn] = { old = oldFn, mod = lapMod }
							SecretLaptopHooked = true
						end
					else
						SecretLaptopHooked = true
					end
				end
			end
		end

		function ArchivesCtrl.OnPromptAdded(v)
			local n = v.Name
			if n == "ActivateEventPrompt" and v.Parent and v.Parent:FindFirstChild("TerminalRemote") then
				TrackedTerminals[v.Parent] = true
			elseif n == "LaptopPrompt" and v.Parent and v.Parent:FindFirstChild("LaptopRemote") then
				TrackedLaptops[v.Parent] = true
			end
		end

		function ArchivesCtrl.OnWatchedAdded(v, n)
			if n == "TerminalRemote" and v:IsA("RemoteFunction") and v.Parent then
				TrackedTerminals[v.Parent] = true
			elseif n == "LaptopRemote" and v:IsA("RemoteEvent") and v.Parent then
				TrackedLaptops[v.Parent] = true
			end
		end

		function ArchivesCtrl.OnRemoved(v)
			TrackedTerminals[v] = nil
			TrackedLaptops[v] = nil
			SolvingTerminals[v] = nil
			if ClockESPLabels[v] ~= nil then
				ClockESPLabels[v] = nil
				ESPLibrary:RemoveESP(v)
			end
			if FMNESPLabels[v] ~= nil then
				FMNESPLabels[v] = nil
				ESPLibrary:RemoveESP(v)
			end
		end

		function ArchivesCtrl.Init()
			ArchivesCtrl.InstallHooks()
			local rooms = workspace:FindFirstChild("CurrentRooms")
			if rooms then
				for _, v in ipairs(rooms:GetDescendants()) do
					if v:IsA("ProximityPrompt") then
						ArchivesCtrl.OnPromptAdded(v)
					elseif v.Name == "TerminalRemote" or v.Name == "LaptopRemote" then
						ArchivesCtrl.OnWatchedAdded(v, v.Name)
					end
				end
			end
		end

		function ArchivesCtrl.Step(now, hrp)
			local wantDoorShut = Toggles.AutoDoorShut and Toggles.AutoDoorShut.Value
			local wantLaptop = Toggles.AutoEjectLaptop and Toggles.AutoEjectLaptop.Value
			local wantObserve = Toggles.AutoObserveClocks and Toggles.AutoObserveClocks.Value
			and not (Toggles.AntiClockObserve and Toggles.AntiClockObserve.Value)
			local wantClockESP = Toggles.ArchivesClockESP and Toggles.ArchivesClockESP.Value
			local wantFMNESP = Toggles.ArchivesFMNESP and Toggles.ArchivesFMNESP.Value
			if not (wantDoorShut or wantLaptop or wantObserve or wantClockESP or wantFMNESP) then
				return
			end

			local inMinigame = ArchivesCtrl.IsInMinigameOrCutscene()
			if MinigameWasOpen and not inMinigame then
				LastMinigameClosedAt = now
			end
			MinigameWasOpen = inMinigame

			if wantDoorShut and next(TrackedTerminals) ~= nil and (now - LastTerminalScanAt) >= 0.2 then
				LastTerminalScanAt = now
				for termInst in pairs(TrackedTerminals) do
					if not termInst.Parent then
						TrackedTerminals[termInst] = nil
					elseif (termInst:GetAttribute("Type") or "ElevatorLock") == "DoorShut"
					and not termInst:GetAttribute("Activated")
					and not SolvingTerminals[termInst] then
						if termInst:GetAttribute("Occupied") then
							local screenUI = termInst:FindFirstChild("ScreenUI")
							local frame = screenUI and screenUI:FindFirstChild("Frame")
							local games = frame and frame:FindFirstChild("Games")
							local holdShut = games and games:FindFirstChild("HoldShut")
							if holdShut and holdShut:IsA("GuiObject") and holdShut.Visible then
								task.spawn(ArchivesCtrl.SolveDoorShut, termInst, false)
							end
						elseif hrp and hrp:IsA("BasePart") and not inMinigame then
							local prompt = termInst:FindFirstChild("ActivateEventPrompt")
							if prompt and prompt:IsA("ProximityPrompt") and prompt.Enabled then
								local pos = GetPromptPosition(prompt)
								if pos and (hrp.Position - pos).Magnitude <= prompt.MaxActivationDistance then
									if (now - (TerminalCooldowns[termInst] or 0)) >= 2.5 then
										TerminalCooldowns[termInst] = now
										triggerPrompt(prompt)
									end
								end
							end
						end
					end
				end
			end

			if wantLaptop and next(TrackedLaptops) ~= nil and hrp and hrp:IsA("BasePart") and (now - LastLaptopScanAt) >= 0.2 then
				LastLaptopScanAt = now
				for laptopInst in pairs(TrackedLaptops) do
					if not laptopInst.Parent then
						TrackedLaptops[laptopInst] = nil
					elseif not laptopInst:GetAttribute("Ejected") then
						local prompt = laptopInst:FindFirstChild("LaptopPrompt")
						local lr = laptopInst:FindFirstChild("LaptopRemote")
						if prompt and prompt:IsA("ProximityPrompt") and lr and lr:IsA("RemoteEvent") then
							local pos = GetPromptPosition(prompt)
							if pos and (hrp.Position - pos).Magnitude <= prompt.MaxActivationDistance then
								if (now - (LaptopCooldowns[laptopInst] or 0)) >= 2.5 then
									if SecretLaptopHooked and prompt.Enabled and not inMinigame then
										LaptopCooldowns[laptopInst] = now
										triggerPrompt(prompt)
									elseif not SecretLaptopHooked then
										LaptopCooldowns[laptopInst] = now
										lr:FireServer("Eject")
									end
								end
							end
						end
					end
				end
			end

			if wantObserve and (now - LastClockObserveAt) >= 0.5 then
				LastClockObserveAt = now
				local origin = (Camera and Camera.CFrame.Position) or (hrp and hrp:IsA("BasePart") and hrp.Position)
				if origin then
					for _, clock in ipairs(CollectionService:GetTagged("ArchivesClock")) do
						if clock:IsDescendantOf(workspace) then
							local pos = GetInstancePosition(clock)
							local remote = clock:FindFirstChild("LookedAtRemote")
							if pos and remote and remote:IsA("RemoteEvent") and (origin - pos).Magnitude <= 100 then
								remote:FireServer()
							end
						end
					end
				end
			end

			if wantClockESP and (now - LastClockESPAt) >= 0.5 then
				LastClockESPAt = now
				ArchivesCtrl.RefreshClockESP()
			end

			if wantFMNESP and (now - LastFMNESPAt) >= 0.55 then
				LastFMNESPAt = now
				ArchivesCtrl.RefreshFMNESP()
			end
		end

		function ArchivesCtrl.Cleanup()
			ArchivesCtrl.ClearClockESP()
			ArchivesCtrl.ClearFMNESP()
			CachedFMNBaseRoom = nil
			table.clear(CachedFMNBaseBuckets)
			table.clear(FMNPersonalSeenAt)
			table.clear(TrackedTerminals)
			table.clear(TrackedLaptops)
			table.clear(TerminalCooldowns)
			table.clear(LaptopCooldowns)
			table.clear(SolvingTerminals)
			SecretLaptopHooked = false
		end

		ArchivesCtrl.Init()
	end

	ArchivesFloor:AddToggle("AutoDoorShut", {
		Text = "Auto Door Shut",
		Default = false,
		Tooltip = "Automatically completes DoorShut terminals in The Archives",
		Callback = function(Value)
			if Value then
				ArchivesCtrl.InstallHooks()
			end
		end,
	})

	ArchivesFloor:AddToggle("AutoEjectLaptop", {
		Text = "Auto Eject Laptop",
		Default = false,
		Tooltip = "Automatically ejects Secret Laptop discs when nearby or opened",
		Callback = function(Value)
			if Value then
				ArchivesCtrl.InstallHooks()
			end
		end,
	})

	ArchivesFloor:AddDivider()

	ArchivesFloor:AddToggle("AutoObserveClocks", {
		Text = "Auto Observe Clocks",
		Default = false,
		Tooltip = "Automatically sends clock observation within 100 studs",
		Callback = function(Value)
			if Value and Toggles.AntiClockObserve and Toggles.AntiClockObserve.Value then
				Toggles.AntiClockObserve:SetValue(false)
			end
		end,
	})

	ArchivesFloor:AddToggle("AntiClockObserve", {
		Text = "Anti Clock Observation",
		Default = false,
		Tooltip = "Blocks automatic camera clock observation (LookedAtRemote)",
		Callback = function(Value)
			if Value and Toggles.AutoObserveClocks and Toggles.AutoObserveClocks.Value then
				Toggles.AutoObserveClocks:SetValue(false)
			end
			RefreshNamecallGuard()
		end,
	})

	ArchivesFloor:AddToggle("ArchivesClockESP", {
		Text = "Clock ESP",
		Default = false,
		Tooltip = "Highlights ArchivesClock locations and shows clock time",
		Callback = function(Value)
			if Value then
				ArchivesCtrl.RefreshClockESP()
			else
				ArchivesCtrl.ClearClockESP()
			end
		end,
	}):AddColorPicker("ColorPickerArchivesClock", {
		Default = Color3.fromRGB(143, 201, 255),
		Title = "Archives Clock ESP Color",
		Callback = function(Value)
			ArchivesCtrl.SetClockESPColor(Value)
		end,
	})

	local fmnESPToggle = ArchivesFloor:AddToggle("ArchivesFMNESP", {
		Text = "Forget-Me-Not Door ESP",
		Default = false,
		Tooltip = "Detects anomalies in Archives_ForgetMeNotRoom and highlights Safe vs Trap doors",
		Callback = function(Value)
			if Value then
				ArchivesCtrl.RefreshFMNESP(true)
			else
				ArchivesCtrl.ClearFMNESP()
			end
		end,
	})
	fmnESPToggle:AddColorPicker("ColorPickerArchivesFMNSafe", {
		Default = Color3.fromRGB(80, 255, 120),
		Title = "FMN Safe Door ESP Color",
		Callback = function(Value)
			ArchivesCtrl.SetFMNColors(Value, nil)
		end,
	})
	fmnESPToggle:AddColorPicker("ColorPickerArchivesFMNTrap", {
		Default = Color3.fromRGB(255, 75, 75),
		Title = "FMN Trap Door ESP Color",
		Callback = function(Value)
			ArchivesCtrl.SetFMNColors(nil, Value)
		end,
	})

	local HidingPlaces = {
		["Wardrobe"] = "Closet",
		["Rooms_Locker"] = "Locker",
		["Rooms_Locker_Fridge"] = "Fridge",
		["Locker_Large"] = "Locker",
		["Backdoor_Wardrobe"] = "Closet",
		["Bed"] = "Bed",
		["Double_Bed"] = "Double Bed",
		["Toolshed"] = "Closet",
		["RetroWardrobe"] = "Closet",
		["CircularVent"] = "Vent",
	}
	local Closets: { [Instance]: boolean } = {}
	local GoldPrompts: { [ProximityPrompt]: boolean } = {}
	local GoldCooldowns = setmetatable({}, { __mode = "k" })
	local lastGoldCollectAt = 0

	local function IsGoldPrompt(v: Instance): boolean
		return v:IsA("ProximityPrompt")
			and v.Parent ~= nil
			and (v.Parent.Name == "GoldPile" or v.Parent:GetAttribute("GoldValue") ~= nil)
	end

	local function TriggerRoomsPrompt(prompt: ProximityPrompt)
		if Firepp and pcall(Firepp, prompt) then
			return
		end
		if getcons then
			local ok, cons = pcall(getcons, prompt.Triggered)
			if ok and type(cons) == "table" then
				for _, c in ipairs(cons) do
					if c.Enabled ~= false and c.State ~= false and c.Fire then
						pcall(c.Fire, c, LocalPlayer)
						return
					end
				end
			end
		end
		local hold = tonumber(prompt.HoldDuration) or 0
		pcall(function()
			prompt:InputHoldBegin()
			if hold <= 0 then
				prompt:InputHoldEnd()
			else
				task.delay(hold + 0.03, function()
					pcall(prompt.InputHoldEnd, prompt)
				end)
			end
		end)
	end

	local function AutoCollectGoldStep(char: Model, hrp: BasePart)
		if not (Toggles.AutoCollectGold and Toggles.AutoCollectGold.Value) then return end
		if Floor.Value == "Fools" then return end
		if AutoRoomsCtrl.IsFrozenForA90 and AutoRoomsCtrl.IsFrozenForA90() then return end
		if ArchivesCtrl.IsInMinigameOrCutscene and ArchivesCtrl.IsInMinigameOrCutscene() then return end

		local cp = char:FindFirstChild("CollisionPart")
		local isHiding = (char:GetAttribute("Hiding") == true) or (cp and cp:IsA("BasePart") and cp.Anchored == true)
		if isHiding then return end

		local now = os.clock()
		if (now - lastGoldCollectAt) < 0.08 then return end
		lastGoldCollectAt = now

		for pr in pairs(GoldPrompts) do
			if not pr.Parent or not pr:IsDescendantOf(workspace) then
				GoldPrompts[pr] = nil
			elseif pr.Enabled and (GoldCooldowns[pr] or 0) <= now then
				local pPos = GetPromptPosition(pr)
				if pPos and (pPos - hrp.Position).Magnitude <= pr.MaxActivationDistance then
					GoldCooldowns[pr] = now + 0.4
					TriggerRoomsPrompt(pr)
				end
			end
		end
	end

	do
		local initRooms = workspace:FindFirstChild("CurrentRooms")
		for _, v in ipairs(workspace:GetDescendants()) do
			if v:IsA("ProximityPrompt") then
				TrackedState.prompts[v] = true
				if initRooms and v:IsDescendantOf(initRooms) and IsGoldPrompt(v) then
					GoldPrompts[v] = true
				end
			elseif HidingPlaces[v.Name] and initRooms and v:IsDescendantOf(initRooms) then
				Closets[v] = true
			end
		end
	end

	local AutoRoomsEnabledNoAcc = false

	do
		local ROOMS_COL_SIZE = Vector3.new(1, 1, 3)
		local PATH_CONFIGS = {
			{ r = 2.0, j = false },
			{ r = 1.5, j = false },
			{ r = 1.0, j = false },
			{ r = 1.0, j = true },
		}
		local closetMetaCache = setmetatable({}, { __mode = "k" })
		local cachedA90Gui: GuiObject? = nil
		local waypoints: { PathWaypoint } = {}
		local wpIdx = 1
		local targetType: string? = nil
		local targetInst: Instance? = nil
		local targetGoal: Vector3? = nil
		local cachedGoal: Vector3? = nil
		local desiredWorldDir: Vector3? = nil
		local lastClosetPathTry = 0
		local lastDoorPathTry = 0
		local lastDoorPathInst: Instance? = nil
		local lastDoorOpenAt = 0
		local lastPromptAt = 0
		local lastExitAt = 0
		local progressPos: Vector3? = nil
		local progressAt = 0
		local unstuckUntil = 0
		local unstuckDir = Vector3.zero
		local notifiedA1000 = false
		local prevHiding = false
		local prevHide = false
		local pendingExitTurn = false
		local exitArmedAt = 0
		local lockerCooldown = setmetatable({}, { __mode = "k" })
		local pendingLocker: Instance? = nil
		local pendingLockerAt = 0

		local a90Frozen = false
		local a90UnfreezeAt = 0
		local a90CamCF: CFrame? = nil
		local a90Ax: number? = nil
		local a90AxT: number? = nil
		local a90Ay: number? = nil
		local a90AyT: number? = nil

		local function clearPath()
			table.clear(waypoints)
			wpIdx = 1
			targetType = nil
			targetInst = nil
			targetGoal = nil
			cachedGoal = nil
			desiredWorldDir = nil
			pendingLocker = nil
			lastDoorPathTry = 0
			lastDoorPathInst = nil
		end

		local function isA90Visible(): boolean
			if cachedA90Gui and cachedA90Gui:IsDescendantOf(LocalPlayer) then
				return cachedA90Gui.Visible
			end
			local pg = LocalPlayer:FindFirstChild("PlayerGui")
			local mui = pg and pg:FindFirstChild("MainUI")
			local js = mui and mui:FindFirstChild("Jumpscare")
			local a90 = js and js:FindFirstChild("Jumpscare_A90")
			if a90 and a90:IsA("GuiObject") then
				cachedA90Gui = a90
				return a90.Visible
			end
			cachedA90Gui = nil
			return false
		end

		local function isEntityThreat(name: string, playerY: number): boolean
			local ent = workspace:FindFirstChild(name)
			if not ent then
				local live = workspace:FindFirstChild("LiveEntities")
				ent = live and live:FindFirstChild(name)
			end
			if not ent or not ent.Parent then return false end
			local pos = GetInstancePosition(ent)
			return pos ~= nil and pos.Y > (playerY - 12)
		end

		local function getRoomNumberOf(inst: Instance, roomsFolder: Instance): number?
			local cur: Instance? = inst
			while cur and cur ~= roomsFolder and cur ~= workspace do
				if cur.Parent == roomsFolder then
					return tonumber(cur.Name)
				end
				cur = cur.Parent
			end
			return nil
		end

		local function computePath(fromPos: Vector3, toPos: Vector3): { PathWaypoint }?
			for _, cfg in ipairs(PATH_CONFIGS) do
				local p = PathfindingService:CreatePath({
					AgentRadius = cfg.r,
					AgentHeight = 4,
					AgentCanJump = cfg.j,
					WaypointSpacing = 3.5,
				})
				local ok = pcall(p.ComputeAsync, p, fromPos, toPos)
				local wps = (ok and p.Status == Enum.PathStatus.Success) and p:GetWaypoints() or nil
				pcall(p.Destroy, p)
				if wps and #wps > 0 then
					return wps
				end
			end
			return nil
		end

		local function pathLength(wps: { PathWaypoint }): number
			local len = 0
			for i = 2, #wps do
				len += (wps[i].Position - wps[i - 1].Position).Magnitude
			end
			return len
		end

		local function hasClearLOS(char: Model, modelExclude: Instance?, fromPos: Vector3, toPos: Vector3): boolean
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.RespectCanCollide = true
			rp.FilterDescendantsInstances = modelExclude and { char, modelExclude } or { char }
			return workspace:Raycast(fromPos, toPos - fromPos, rp) == nil
		end

		local function hasFloorAt(char: Model, doorModel: Instance?, checkPos: Vector3): boolean
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.RespectCanCollide = true
			rp.FilterDescendantsInstances = doorModel and { char, doorModel } or { char }
			return workspace:Raycast(checkPos + Vector3.new(0, 4, 0), Vector3.new(0, -20, 0), rp) ~= nil
		end

		local function isLockerOccupiedByOther(lockerModel: Instance, basePos: Vector3): boolean
			if lockerModel:GetAttribute("Occupied") == true then
				return true
			end
			local hp = lockerModel:FindFirstChild("HiddenPlayer")
			if hp then
				if hp:IsA("ObjectValue") then
					if hp.Value ~= nil then return true end
				elseif hp:IsA("BoolValue") then
					if hp.Value == true then return true end
				elseif hp:IsA("StringValue") then
					if hp.Value ~= "" then return true end
				else
					return true
				end
			end
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= LocalPlayer and plr.Character then
					local oHrp = plr.Character:FindFirstChild("HumanoidRootPart")
					if oHrp and oHrp:IsA("BasePart") then
						local d = (oHrp.Position - basePos).Magnitude
						if d < 4.5 or (plr.Character:GetAttribute("Hiding") == true and d < 6.0) then
							return true
						end
					end
				end
			end
			return false
		end

		local function snapCardinal(v: Vector3): Vector3
			local ax, az = math.abs(v.X), math.abs(v.Z)
			if math.max(ax, az) < 0.001 then return Vector3.new(0, 0, -1) end
			if math.max(ax, az) > math.min(ax, az) * 2 then
				if ax >= az then return Vector3.new(v.X >= 0 and 1 or -1, 0, 0) end
				return Vector3.new(0, 0, v.Z >= 0 and 1 or -1)
			end
			return Vector3.new(v.X, 0, v.Z).Unit
		end

		local function getTargetDoorInfo(rooms: Instance?): (Instance?, Instance?, Instance?, Vector3?, number)
			if not rooms then return nil, nil, nil, nil, LatestRoom.Value end
			local cur = tonumber(LocalPlayer:GetAttribute("CurrentRoom")) or LatestRoom.Value
			local tRoom: Instance? = nil
			local tNum = LatestRoom.Value
			for rNum = math.min(cur, LatestRoom.Value), math.max(cur, LatestRoom.Value) do
				local r = rooms:FindFirstChild(tostring(rNum))
				local d = r and r:FindFirstChild("Door")
				if d and d:GetAttribute("Opened") ~= true then
					tRoom, tNum = r, rNum
					break
				end
			end
			if not tRoom then
				local fallbackNum = (LatestRoom.Value >= 1000 and cur < 1000) and cur or LatestRoom.Value
				tRoom = rooms:FindFirstChild(tostring(fallbackNum))
				tNum = fallbackNum
			end
			local door = tRoom and tRoom:FindFirstChild("Door")
			local doorPart = door and door:FindFirstChild("Door")
			return tRoom, door, doorPart, GetInstancePosition(doorPart), tNum
		end

		local function getCorridorForward(rooms: Instance?, tRoom: Instance?, tNum: number, doorPos: Vector3?, fallbackLook: Vector3?): Vector3
			if tRoom and doorPos then
				local ent = tRoom:FindFirstChild("RoomEntrance")
				local entPos = GetInstancePosition(ent)
				if not entPos and rooms then
					local prev = rooms:FindFirstChild(tostring(tNum - 1))
					local prevD = prev and prev:FindFirstChild("Door")
					entPos = GetInstancePosition(prevD and prevD:FindFirstChild("Door"))
				end
				if entPos then
					local d = (doorPos - entPos) * Vector3.new(1, 0, 1)
					if d.Magnitude > 0.5 then return snapCardinal(d) end
				end
			end
			return snapCardinal(fallbackLook or Vector3.new(0, 0, -1))
		end

		local function worldDirToLocalMove(worldDir: Vector3): Vector3
			if not Camera then return Vector3.new(0, 0, -1) end
			local flatLook = Camera.CFrame.LookVector * Vector3.new(1, 0, 1)
			if flatLook.Magnitude < 0.001 then
				flatLook = Camera.CFrame.UpVector * Vector3.new(1, 0, 1) * math.sign(-Camera.CFrame.LookVector.Y)
			end
			if flatLook.Magnitude < 0.001 then
				return Vector3.new(0, 0, -1)
			end
			local camFlat = CFrame.lookAt(Vector3.zero, flatLook.Unit)
			local localVec = camFlat:VectorToObjectSpace(worldDir)
			local flatLocal = Vector3.new(localVec.X, 0, localVec.Z)
			return flatLocal.Magnitude > 0.001 and flatLocal.Unit or Vector3.new(0, 0, -1)
		end

		function AutoRoomsCtrl.IsFrozenForA90(): boolean
			if not AutoRoomsActive or IsA90Bypassed() then
				return false
			end
			return a90Frozen or isA90Visible()
		end

		function AutoRoomsCtrl.ResetPath()
			clearPath()
			cachedA90Gui = nil
			progressPos = nil
			progressAt = 0
			unstuckUntil = 0
			prevHiding = false
			prevHide = false
			pendingExitTurn = false
			lastClosetPathTry = 0
		end

		function AutoRoomsCtrl.Stop()
			AutoRoomsCtrl.ResetPath()
			notifiedA1000 = false
			a90Frozen = false
			a90UnfreezeAt = 0
			a90CamCF = nil
			ControlsMoveOverride.SetRooms(nil)
			local char = LocalPlayer.Character
			if char then
				if not (Toggles.Godmode and Toggles.Godmode.Value) then
					local col = char:FindFirstChild("Collision")
					if col and col:IsA("BasePart") then
						col.Size = GodmodeBaseline.colSize or Vector3.new(5.5, 3, 3)
					end
				end
				local hum = char:FindFirstChildOfClass("Humanoid")
				if hum then
					hum:Move(Vector3.zero, false)
				end
			end
			if SyncA90Bypass then
				SyncA90Bypass()
			end
		end

		function AutoRoomsCtrl.RenderStep(char: Model, hrp: BasePart, hum: Humanoid)
			if not AutoRoomsActive then return end

			if not IsA90Bypassed() then
				if isA90Visible() then
					a90Frozen = true
					a90UnfreezeAt = os.clock() + 0.15
					pendingExitTurn = false
					if not a90CamCF and Camera then
						a90CamCF = Camera.CFrame
						if RequiredMainGame then
							a90Ax = RequiredMainGame.ax
							a90AxT = RequiredMainGame.ax_t
							a90Ay = RequiredMainGame.ay
							a90AyT = RequiredMainGame.ay_t
						end
					end
					if Camera and a90CamCF then
						Camera.CFrame = a90CamCF
					end
					if RequiredMainGame and a90Ax ~= nil then
						RequiredMainGame.ax = a90Ax
						RequiredMainGame.ax_t = a90AxT
						RequiredMainGame.ay = a90Ay
						RequiredMainGame.ay_t = a90AyT
					end
					local vel = hrp.AssemblyLinearVelocity
					hrp.AssemblyLinearVelocity = Vector3.new(0, vel.Y, 0)
					ControlsMoveOverride.SetRooms(Vector3.zero)
					hum:Move(Vector3.zero, false)
					return
				elseif a90Frozen then
					if os.clock() < a90UnfreezeAt then
						local vel = hrp.AssemblyLinearVelocity
						hrp.AssemblyLinearVelocity = Vector3.new(0, vel.Y, 0)
						ControlsMoveOverride.SetRooms(Vector3.zero)
						hum:Move(Vector3.zero, false)
						return
					end
					a90Frozen = false
					a90CamCF = nil
				end
			else
				a90Frozen = false
				a90CamCF = nil
			end

			if pendingExitTurn then
				local now = os.clock()
				if UserInputService:GetMouseDelta().Magnitude > 2.5
					or (now - exitArmedAt) > 1.2
					or (Toggles.Freecam and Toggles.Freecam.Value)
					or (not IsA90Bypassed() and isA90Visible()) then
					pendingExitTurn = false
				elseif (now - exitArmedAt) >= 0.08
					and char:GetAttribute("Hiding") ~= true
					and char:GetAttribute("AnimatingClient") ~= true
					and not (RequiredMainGame and (RequiredMainGame.camlock or RequiredMainGame.stopcam)) then
					local rooms = workspace:FindFirstChild("CurrentRooms")
					local tRoom, _, _, dPos, tNum = getTargetDoorInfo(rooms)
					local fwd = getCorridorForward(rooms, tRoom, tNum, dPos, hrp.CFrame.LookVector)
					if RequiredMainGame and typeof(RequiredMainGame.targetCameraTowardsDirection) == "function" then
						pcall(RequiredMainGame.targetCameraTowardsDirection, Vector3.new(fwd.X, -0.04, fwd.Z).Unit)
					end
					pendingExitTurn = false
				end
			end

			local cp = char:FindFirstChild("CollisionPart")
			local isHiding = (char:GetAttribute("Hiding") == true) or (cp and cp:IsA("BasePart") and cp.Anchored == true)
			if isHiding then
				if targetType == "Exit" then
					ControlsMoveOverride.SetRooms(Vector3.new(0, 0, -1))
				else
					ControlsMoveOverride.SetRooms(Vector3.zero)
				end
				return
			end

			if desiredWorldDir and desiredWorldDir.Magnitude > 0.001 then
				ControlsMoveOverride.SetRooms(worldDirToLocalMove(desiredWorldDir))
			else
				ControlsMoveOverride.SetRooms(Vector3.zero)
			end
		end

		function AutoRoomsCtrl.HeartbeatStep(char: Model, hrp: BasePart, hum: Humanoid)
			if not AutoRoomsActive then return end

			if AutoRoomsCtrl.IsFrozenForA90() then
				local vel = hrp.AssemblyLinearVelocity
				hrp.AssemblyLinearVelocity = Vector3.new(0, vel.Y, 0)
				ControlsMoveOverride.SetRooms(Vector3.zero)
				hum:Move(Vector3.zero, false)
				return
			end

			local now = os.clock()
			local ignoreA60 = Toggles.IgnoreA60 and Toggles.IgnoreA60.Value
			if ignoreA60 and Toggles.Godmode and not Toggles.Godmode.Value then
				Toggles.Godmode:SetValue(true)
				Notify("Godmode Enabled Automatically For Ignore A-60", 5)
			end

			if not (Toggles.Godmode and Toggles.Godmode.Value) then
				CaptureGodmodeBaseline(char)
				local col = char:FindFirstChild("Collision")
				if col and col:IsA("BasePart") and col.Size ~= ROOMS_COL_SIZE then
					col.Size = ROOMS_COL_SIZE
				end
			end

			local playerY = hrp.Position.Y
			local shouldHide = isEntityThreat("A120", playerY)
				or isEntityThreat("GlitchRush", playerY)
				or isEntityThreat("GlitchAmbush", playerY)
			if not shouldHide and not ignoreA60 then
				shouldHide = isEntityThreat("A60", playerY)
			end

			local cp = char:FindFirstChild("CollisionPart")
			local isHiding = (char:GetAttribute("Hiding") == true) or (cp and cp:IsA("BasePart") and cp.Anchored == true)

			if prevHiding and not isHiding then
				table.clear(waypoints)
				cachedGoal = nil
				targetGoal = nil
				pendingLocker = nil
				pendingExitTurn = true
				exitArmedAt = now
			end
			prevHiding = isHiding

			if shouldHide ~= prevHide then
				prevHide = shouldHide
				table.clear(waypoints)
				cachedGoal = nil
				targetGoal = nil
				pendingLocker = nil
				lastClosetPathTry = 0
				lastDoorPathTry = 0
				lastDoorPathInst = nil
				if shouldHide or not isHiding then
					targetType, targetInst = nil, nil
				end
			end

			local function follow(goalPos: Vector3, allowDirectFallback: boolean): boolean
				local flat = Vector3.new(goalPos.X - hrp.Position.X, 0, goalPos.Z - hrp.Position.Z)
				if flat.Magnitude <= 2.0 then
					desiredWorldDir = nil
					return false
				end
				if #waypoints == 0 then
					desiredWorldDir = allowDirectFallback and flat.Unit or nil
					return false
				end

				local reachRadius = math.clamp(hum.WalkSpeed * 0.09, 2.2, 5.5)
				while wpIdx <= #waypoints do
					local wp = waypoints[wpIdx]
					local d = Vector3.new(wp.Position.X - hrp.Position.X, 0, wp.Position.Z - hrp.Position.Z).Magnitude
					if d <= (wpIdx == #waypoints and math.min(reachRadius, 2.2) or reachRadius) then
						wpIdx += 1
					elseif wpIdx < #waypoints then
						local nxt = waypoints[wpIdx + 1]
						local seg = Vector3.new(nxt.Position.X - wp.Position.X, 0, nxt.Position.Z - wp.Position.Z)
						local toHrp = Vector3.new(hrp.Position.X - wp.Position.X, 0, hrp.Position.Z - wp.Position.Z)
						if seg:Dot(toHrp) > 0 and Vector3.new(nxt.Position.X - hrp.Position.X, 0, nxt.Position.Z - hrp.Position.Z).Magnitude < d then
							wpIdx += 1
						else
							break
						end
					else
						break
					end
				end

				if wpIdx > #waypoints then
					desiredWorldDir = allowDirectFallback and flat.Unit or nil
					return true
				end

				local curWp = waypoints[wpIdx]
				if curWp.Action == Enum.PathWaypointAction.Jump and hum.FloorMaterial ~= Enum.Material.Air then
					hum.Jump = true
				end

				if now < unstuckUntil then
					desiredWorldDir = unstuckDir
					return false
				end

				if not progressPos or (hrp.Position - progressPos).Magnitude >= 1.2 then
					progressPos = hrp.Position
					progressAt = now
				elseif (now - progressAt) >= 0.55 then
					progressPos = hrp.Position
					progressAt = now
					table.clear(waypoints)
					local pushDir: Vector3? = nil
					if desiredWorldDir then
						local rp = RaycastParams.new()
						rp.FilterType = Enum.RaycastFilterType.Exclude
						rp.RespectCanCollide = true
						rp.FilterDescendantsInstances = { char }
						local hit = workspace:Raycast(hrp.Position, desiredWorldDir * 3.5, rp)
						if hit then
							local n = hit.Normal * Vector3.new(1, 0, 1)
							local side = Vector3.new(-n.Z, 0, n.X) * ((math.random(0, 1) == 0) and 1 or -1)
							local combo = n + side * 0.7
							if combo.Magnitude > 0.05 then
								pushDir = combo.Unit
							end
						end
					end
					if not pushDir then
						local rightVec = hrp.CFrame.RightVector * ((math.random(0, 1) == 0) and 1 or -1)
						pushDir = (rightVec * Vector3.new(1, 0, 1)).Unit
					end
					unstuckDir = pushDir
					unstuckUntil = now + 0.25
					desiredWorldDir = unstuckDir
					return false
				end

				local stepFlat = Vector3.new(curWp.Position.X - hrp.Position.X, 0, curWp.Position.Z - hrp.Position.Z)
				desiredWorldDir = (stepFlat.Magnitude > 0.05) and stepFlat.Unit or nil
				return false
			end

			local rooms = workspace:FindFirstChild("CurrentRooms")
			if not rooms then return end

			if shouldHide then
				if isHiding then
					clearPath()
					ControlsMoveOverride.SetRooms(Vector3.zero)
					return
				end

				if next(Closets) == nil then
					for _, d in ipairs(rooms:GetDescendants()) do
						if HidingPlaces[d.Name] then
							Closets[d] = true
						end
					end
				end

				local candidates = {}
				local maxRoomAllowed = LatestRoom.Value
				for closet in pairs(Closets) do
					if not closet.Parent then
						Closets[closet] = nil
						closetMetaCache[closet] = nil
					elseif (lockerCooldown[closet] or 0) <= now then
						local rNum = getRoomNumberOf(closet, rooms)
						local prevRoom = rNum and rooms:FindFirstChild(tostring(rNum - 1))
						local prevDoor = prevRoom and prevRoom:FindFirstChild("Door")
						if rNum and (rNum <= maxRoomAllowed or (prevDoor and prevDoor:GetAttribute("Opened") == true)) then
							local meta = closetMetaCache[closet]
							local base = meta and meta.base
							local hidePrompt = meta and meta.prompt
							if not (base and base.Parent and hidePrompt and hidePrompt.Parent) then
								base = closet:FindFirstChild("Base")
									or (closet:IsA("Model") and closet.PrimaryPart)
									or closet:FindFirstChildWhichIsA("BasePart")
								hidePrompt = closet:FindFirstChild("HidePrompt", true)
								if base and hidePrompt then
									closetMetaCache[closet] = { base = base, prompt = hidePrompt }
								end
							end
							if base and base:IsA("BasePart") and hidePrompt and hidePrompt:IsA("ProximityPrompt") and hidePrompt.Enabled and not isLockerOccupiedByOther(closet, base.Position) then
								table.insert(candidates, {
									closet = closet,
									base = base,
									prompt = hidePrompt,
									dist = (base.Position - hrp.Position).Magnitude,
								})
							end
						end
					end
				end

				table.sort(candidates, function(a, b) return a.dist < b.dist end)
				if #candidates == 0 then
					desiredWorldDir = nil
					return
				end

				if (targetType ~= "Closet" or not targetInst or not targetInst.Parent or #waypoints == 0) and (now - lastClosetPathTry) >= 0.25 then
					lastClosetPathTry = now
					local bestC, bestWps, bestGoal, bestLen = nil, nil, nil, math.huge
					for i = 1, math.min(5, #candidates) do
						local c = candidates[i]
						local b = c.base
						local pts = {
							b.Position + b.CFrame.LookVector * 2.5,
							b.Position + b.CFrame.RightVector * 2.8 + b.CFrame.LookVector * 0.8,
							b.Position - b.CFrame.RightVector * 2.8 + b.CFrame.LookVector * 0.8,
							b.Position - b.CFrame.LookVector * 2.5,
						}
						for _, pt in ipairs(pts) do
							local cwps = computePath(hrp.Position, pt)
							if cwps then
								local plen = pathLength(cwps)
								if plen < bestLen then
									bestC, bestWps, bestGoal, bestLen = c, cwps, pt, plen
								end
								break
							end
						end
					end
					if bestC and bestWps and bestGoal then
						targetType, targetInst, targetGoal, waypoints, wpIdx = "Closet", bestC.closet, bestGoal, bestWps, 1
					else
						local first = candidates[1]
						targetType = "Closet"
						targetInst = first.closet
						targetGoal = first.base.Position + first.base.CFrame.LookVector * 2.5
						table.clear(waypoints)
					end
				end

				local active = nil
				for _, c in ipairs(candidates) do
					if c.closet == targetInst then
						active = c
						break
					end
				end
				if not active then
					active = candidates[1]
					targetType = "Closet"
					targetInst = active.closet
					targetGoal = active.base.Position + active.base.CFrame.LookVector * 2.5
					table.clear(waypoints)
					lastClosetPathTry = 0
				end

				local lookDot = (hrp.Position - active.base.Position):Dot(active.base.CFrame.LookVector)
				local rayFrom = hrp.Position + Vector3.new(0, 1, 0)
				local rayTo = active.base.Position + active.base.CFrame.LookVector * 1.5 + Vector3.new(0, 1, 0)
				local clearFront = (lookDot > -0.5) and hasClearLOS(char, active.closet, rayFrom, rayTo)
				local promptDist = math.min(active.prompt.MaxActivationDistance - 0.4, 8.2)
				local canInteract = clearFront or (active.dist <= promptDist and hasClearLOS(char, active.closet, rayFrom, active.base.Position + Vector3.new(0, 1, 0)))

				if canInteract and active.dist <= promptDist then
					desiredWorldDir = nil
					ControlsMoveOverride.SetRooms(Vector3.zero)
					local vel = hrp.AssemblyLinearVelocity
					hrp.AssemblyLinearVelocity = Vector3.new(0, vel.Y, 0)
					if pendingLocker ~= active.closet then
						pendingLocker = active.closet
						pendingLockerAt = now
					elseif (now - pendingLockerAt) >= 0.45 then
						lockerCooldown[active.closet] = now + 3.0
						pendingLocker = nil
						targetInst, targetGoal = nil, nil
						table.clear(waypoints)
						lastClosetPathTry = 0
						return
					end
					if (now - lastPromptAt) >= 0.2 then
						lastPromptAt = now
						TriggerRoomsPrompt(active.prompt)
					end
					return
				end

				pendingLocker = nil
				local goal = targetGoal or (active.base.Position + active.base.CFrame.LookVector * 2.5)
				local directLOS = clearFront or hasClearLOS(char, active.closet, rayFrom, goal + Vector3.new(0, 1, 0))
				local reachedEnd = follow(goal, directLOS)
				if reachedEnd then
					table.clear(waypoints)
					targetGoal = active.base.Position
					lastClosetPathTry = 0
				end
				return
			end

			pendingLocker = nil
			if isHiding then
				targetType, targetInst, targetGoal, desiredWorldDir = "Exit", nil, nil, nil
				table.clear(waypoints)
				ControlsMoveOverride.SetRooms(Vector3.new(0, 0, -1))
				if (now - lastExitAt) >= 0.35 then
					lastExitAt = now
					if RemotesFolder then
						local gooh = RemotesFolder:FindFirstChild("GetOutOfHiding")
						if gooh and gooh:IsA("RemoteEvent") then
							gooh:FireServer()
						end
						local camLock = RemotesFolder:FindFirstChild("CamLock")
						if camLock and camLock:IsA("RemoteEvent") then
							camLock:FireServer()
						end
					end
				end
				return
			elseif targetType == "Exit" then
				targetType = nil
			end

			local curRoomNum = tonumber(LocalPlayer:GetAttribute("CurrentRoom")) or LatestRoom.Value
			if LatestRoom.Value >= 1000 then
				local passed1000 = (curRoomNum >= 1000)
				if not passed1000 then
					local r999 = rooms:FindFirstChild("999")
					local d999 = r999 and r999:FindFirstChild("Door")
					local dp999 = d999 and d999:FindFirstChild("Door")
					local pos999 = GetInstancePosition(dp999)
					if pos999 and d999 and d999:GetAttribute("Opened") == true then
						local fwd999 = getCorridorForward(rooms, r999, 999, pos999, hrp.CFrame.LookVector)
						if (hrp.Position - pos999):Dot(fwd999) > 3.5 then
							passed1000 = true
						end
					end
				end
				if passed1000 then
					if not notifiedA1000 then
						notifiedA1000 = true
						Notify("Reached A-1000!", 6)
					end
					if Toggles.AutoRooms and Toggles.AutoRooms.Value then
						Toggles.AutoRooms:SetValue(false)
					end
					return
				end
			end

			local tRoom, door, doorPart, doorPos, tNum = getTargetDoorInfo(rooms)
			if not door or not doorPos then
				desiredWorldDir = nil
				return
			end

			local fwd = getCorridorForward(rooms, tRoom, tNum, doorPos, hrp.CFrame.LookVector)
			local dist = (hrp.Position - doorPos).Magnitude
			local doorOpenState = (door:GetAttribute("Opened") == true) or (doorPart and doorPart:IsA("BasePart") and not doorPart.CanCollide)

			if dist <= math.max(25, hum.WalkSpeed * 0.85) and not doorOpenState and (now - lastDoorOpenAt) >= 0.15 then
				lastDoorOpenAt = now
				local clientOpen = door:FindFirstChild("ClientOpen")
				if clientOpen and clientOpen:IsA("RemoteEvent") then
					clientOpen:FireServer()
				end
			end

			local nextRoom = rooms:FindFirstChild(tostring(tNum + 1))
			local floorAhead = nextRoom ~= nil and hasFloorAt(char, door, doorPos + fwd * 5)
			local goal: Vector3
			if doorOpenState then
				goal = floorAhead and (doorPos + fwd * 5) or (doorPos - fwd * 2.5)
			else
				goal = doorPos - fwd * 1.5
			end

			local goalMoved = (not cachedGoal) or (cachedGoal - goal).Magnitude > 4
			local needImmediatePath = (targetType ~= "Door") or (targetInst ~= door) or goalMoved
			if needImmediatePath or (#waypoints == 0 and ((now - lastDoorPathTry) >= 0.25 or lastDoorPathInst ~= door)) then
				targetType, targetInst, cachedGoal = "Door", door, goal
				lastDoorPathTry = now
				lastDoorPathInst = door
				waypoints = computePath(hrp.Position, goal) or {}
				wpIdx = 1
			end
			follow(goal, floorAhead or (not doorOpenState and hasClearLOS(char, door, hrp.Position + Vector3.new(0, 1, 0), goal + Vector3.new(0, 1, 0))))
		end
	end

	RoomsFloor:AddToggle("AutoRooms", {
		Text = "Auto A-1000",
		Default = false,
		Callback = function(Value)
			AutoRoomsActive = Value
			if Value then
				if Toggles.NoAcc and not Toggles.NoAcc.Value then
					AutoRoomsEnabledNoAcc = true
					Toggles.NoAcc:SetValue(true)
					Notify("No Slipping Enabled Automatically For Auto A-1000", 3)
				else
					AutoRoomsEnabledNoAcc = false
				end
				if next(Closets) == nil then
					local rooms = workspace:FindFirstChild("CurrentRooms")
					if rooms then
						for _, v in ipairs(rooms:GetDescendants()) do
							if HidingPlaces[v.Name] then
								Closets[v] = true
							end
						end
					end
				end
			else
				AutoRoomsCtrl.Stop()
				table.clear(Closets)
				if AutoRoomsEnabledNoAcc and not HubUnloaded and not Library.Unloaded then
					AutoRoomsEnabledNoAcc = false
					if Toggles.NoAcc and Toggles.NoAcc.Value then
						Toggles.NoAcc:SetValue(false)
					end
				end
			end
			if SyncA90Bypass then
				SyncA90Bypass()
			end
		end,
	})

	RoomsFloor:AddToggle("IgnoreA60", {
		Text = "Ignore A-60",
		Default = false,
	})

	RoomsFloor:AddToggle("IgnoreA90", {
		Text = "Ignore A-90",
		Default = false,
		Tooltip = "If ON, ignores A-90 during Auto A-1000. If OFF, freezes movement/camera/clicks on A-90",
		Callback = function()
			if SyncA90Bypass then
				SyncA90Bypass()
			end
		end,
	})

	RoomsFloor:AddToggle("AutoCollectGold", {
		Text = "Auto Collect Gold",
		Default = false,
		Tooltip = "Automatically collects nearby Gold piles (works alongside Auto Interact and Auto A-1000)",
		Callback = function(Value)
			if Value then
				local rooms = workspace:FindFirstChild("CurrentRooms")
				if not rooms then return end
				for pr in pairs(TrackedState.prompts) do
					if pr.Parent and pr:IsDescendantOf(rooms) and IsGoldPrompt(pr) then
						GoldPrompts[pr] = true
					end
				end
			end
		end,
	})

	ESPSettings:AddToggle("ShowDistance", {
		Text = "Show ESP Distance",
		Default = true,
		Callback = function(Value)
			ESPLibrary:SetShowDistance(Value)
		end,
	})
	ESPSettings:AddToggle("ShowTracers", {
		Text = "Show ESP Tracers",
		Default = false,
		Callback = function(Value)
			ESPLibrary:SetTracers(Value)
		end,
	})
	ESPSettings:AddToggle("ShowRainbow", {
		Text = "Show ESP Rainbow",
		Default = false,
		Callback = function(Value)
			ESPLibrary:SetRainbow(Value)
		end,
	})
	ESPSettings:AddDropdown("SetESPMode", {
		Text = "Set ESP Mode",
		Values = { "Highlight/Text", "Text", "Highlight" },
		Default = 1,
		Multi = false,
		Callback = function(Value)
			if Value then
				ESPLibrary:SetESPMode(Value)
			end
		end,
	})
	ESPSettings:AddDropdown("SetFont", {
		Text = "Set Font",
		Values = {
			"Legacy", "Arial", "ArialBold", "SourceSans", "SourceSansBold",
			"SourceSansLight", "SourceSansItalic", "Bodoni", "Garamond",
			"Cartoon", "Code", "Highway", "SciFi", "Arcade", "Fantasy",
			"Antique", "Gotham", "GothamMedium", "GothamBold", "GothamBlack",
			"AmaticSC", "Bangers", "Creepster", "DenkOne", "FredokaOne",
			"IndieFlower", "LuckiestGuy", "Michroma", "Nunito", "Oswald",
			"PatrickHand", "PermanentMarker", "Roboto", "RobotoCondensed",
			"RobotoMono", "Sarpanch", "SpecialElite", "TitilliumWeb", "Ubuntu",
		},
		Default = "Legacy",
		Multi = false,
		Callback = function(Value)
			if Value then
				ESPLibrary:SetFont(Value)
			end
		end,
	})

	task.spawn(function()
		task.wait(0.1)
		if Library.Unloaded then return end
		ESPLibrary:SetTracers(false)
		ESPLibrary:SetFont("Legacy")
	end)

	PlayerBox:AddSlider("MovementSpeed", {
		Text = "Movement Speed",
		Default = 15,
		Min = 15,
		Max = 21,
		Rounding = 1,
		Compact = false,
		Tooltip = "Walking Speed",
	})
	PlayerBox:AddToggle("EnableMovementSpeed", {
		Text = "Enable Movement Speed",
		Default = false,
		Callback = function(Value)
			local char = LocalPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not Value and hum and char and not char:GetAttribute("Climbing") then
				hum.WalkSpeed = 15
			end
		end,
	})

	PlayerBox:AddSlider("ClimbingSpeed", {
		Text = "Climbing Speed",
		Default = 15,
		Min = 15,
		Max = 30,
		Rounding = 1,
		Compact = false,
		Tooltip = "Climbing Speed (ClimbLadder uses Humanoid.WalkSpeed / 15)",
	})
	PlayerBox:AddToggle("EnableClimbingSpeed", {
		Text = "Enable Climbing Speed",
		Default = false,
		Callback = function(Value)
			local char = LocalPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not hum or not char then return end
			if Value then
				if char:GetAttribute("Climbing") == true and Options.ClimbingSpeed then
					if ClimbCtrl.preClimbWalkSpeed == nil then
						ClimbCtrl.preClimbWalkSpeed = hum.WalkSpeed
					end
					hum.WalkSpeed = Options.ClimbingSpeed.Value
				end
			else
				if char:GetAttribute("Climbing") == true then
					hum.WalkSpeed = ClimbCtrl.preClimbWalkSpeed or 15
				end
				ClimbCtrl.preClimbWalkSpeed = nil
			end
		end,
	})
	PlayerBox:AddDivider()

	PlayerBox:AddToggle("NoAcc", {
		Text = "No Slipping",
		Default = false,
		Callback = function(Value)
			if not Value and AutoRoomsActive and not HubUnloaded and not Library.Unloaded then
				Notify("No Slipping cannot be disabled while Auto A-1000 is ON", 3)
				Toggles.NoAcc:SetValue(true)
				return
			end
			local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
			if not hrp or not hrp:IsA("BasePart") then return end
			if Value then
				if not TrackedState.oldAccelSaved then
					OldAccel = hrp.CustomPhysicalProperties
					TrackedState.oldAccelSaved = true
				end
			else
				if TrackedState.oldAccelSaved then
					hrp.CustomPhysicalProperties = OldAccel
					OldAccel = nil
					TrackedState.oldAccelSaved = false
				end
			end
		end,
	})

	PlayerBox:AddToggle("NoClip", {
		Text = "No Clip",
		Default = false,
		Tooltip = "You Can Move Through Wall",
		Callback = function(Value)
			if not Value then
				RestoreNoClipState(LocalPlayer.Character)
			end
		end,
	}):AddKeyPicker("NoclipKeybind", {
		Default = "N",
		SyncToggleState = true,
		Mode = "Toggle",
		Text = "No Clip",
		NoUI = false,
	})

	table.insert(Connections, RunService.Stepped:Connect(function()
		if Library.Unloaded or not (Toggles.NoClip and Toggles.NoClip.Value) then
			return
		end
		if not LocalPlayer.Character then return end
		for v in pairs(CharNoClipParts) do
			if v.Parent and v.CanCollide then
				if v:GetAttribute("NovaOrigCanCollide") == nil then
					v:SetAttribute("NovaOrigCanCollide", true)
				end
				v.CanCollide = false
			end
		end
	end))

	PlayerBox:AddToggle("Flight", {
		Text = "Flight",
		Default = false,
		Callback = function(Value)
			local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
			if not Value and hrp then
				local fv = hrp:FindFirstChild("FlightVelocity")
				if fv then fv:Destroy() end
			end
		end,
	}):AddKeyPicker("FlightKeybind", {
		Default = "F",
		SyncToggleState = true,
		Mode = "Toggle",
		Text = "Flight",
		NoUI = false,
	})

	PlayerBox:AddSlider("FlightSpeed", {
		Text = "Flight Speed",
		Default = 15,
		Min = 15,
		Max = 21,
		Rounding = 1,
		Compact = false,
		Tooltip = "Flight Speed",
	})

	PlayerBox:AddToggle("EnableJump", {
		Text = "Enable Jumping",
		Default = false,
		Tooltip = "You Can Move Jump",
		Callback = function(Value)
			if not Value and LocalPlayer.Character then
				LocalPlayer.Character:SetAttribute("CanJump", false)
			end
		end,
	})

	PlayerBox:AddToggle("InstaInteract", {
		Text = "Instant Interact",
		Default = false,
		Tooltip = "Interactions are Instantly",
		Callback = function(Value)
			for v in pairs(TrackedState.prompts) do
				if v.Parent then
					if Value then
						if v:GetAttribute("Duration") == nil then
							v:SetAttribute("Duration", v.HoldDuration)
						end
						v.HoldDuration = 0
					else
						local oldDur = v:GetAttribute("Duration")
						if type(oldDur) == "number" then
							v.HoldDuration = oldDur
							v:SetAttribute("Duration", nil)
						end
					end
				end
			end
		end,
	})

	PlayerBox:AddToggle("InfJump", {
		Text = "Infinite Jump",
		Default = false,
	})

	if UserInputService.KeyboardEnabled then
		local jumpCooldown = false
		table.insert(Connections, UserInputService.JumpRequest:Connect(function()
			local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
			if Toggles.InfJump.Value and not jumpCooldown and hum then
				jumpCooldown = true
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
				task.wait(0.1)
				jumpCooldown = false
			end
		end))
	end

	if UserInputService.TouchEnabled then
		local hookedJumpButtons = setmetatable({}, { __mode = "k" })
		local function HookMobileJump()
			local pg = LocalPlayer:FindFirstChild("PlayerGui")
			local mui = pg and pg:FindFirstChild("MainUI")
			local mf = mui and mui:FindFirstChild("MainFrame")
			local mb = mf and mf:FindFirstChild("MobileButtons")
			local jb = mb and mb:FindFirstChild("JumpButton")
			if jb and jb:IsA("GuiButton") and not hookedJumpButtons[jb] then
				hookedJumpButtons[jb] = true
				table.insert(Connections, jb.MouseButton1Click:Connect(function()
					local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
					if Toggles.InfJump.Value and hum then
						hum:ChangeState(Enum.HumanoidStateType.Jumping)
					end
				end))
			end
		end
		table.insert(Connections, LocalPlayer.CharacterAdded:Connect(function()
			task.wait(1)
			HookMobileJump()
		end))
		HookMobileJump()
	end

	PlayerBox:AddToggle("Godmode", {
		Text = "Godmode",
		Default = false,
		Tooltip = "Can Lagback you or not work",
		Risky = true,
		Callback = function(Value)
			local char = LocalPlayer.Character
			if not char or not RemotesFolder then return end
			local col = char:FindFirstChild("Collision")

			if Value then
				CaptureGodmodeBaseline(char)
				if RemotesFolder.Name ~= "RemotesFolder" and col and col:IsA("BasePart") then
					col.Position -= Vector3.new(0, 4, 0)
				end
			else
				RestoreGodmodeState(char)
			end
		end,
	}):AddKeyPicker("GodmodeKeybind", {
		Default = "G",
		SyncToggleState = true,
		Mode = "Toggle",
		Text = "Godmode",
		NoUI = false,
	})

	local AutoInteractController = {}
	do
		local PROMPT_COOLDOWN = 0.35

		local PromptIgnore = {
			HidePrompt = true,
			ClimbPrompt = true,
			PropPrompt = true,
			InteractPrompt = true,
			RiftPrompt = true,
			StarRiftPrompt = true,
			PortraitDupePrompt = true,
			NoHidingLilBro = true,
			AnimatePrompt = true,
			RevivePrompt = true,
			SeatPrompt = true,
			CartPrompt = true,
			CartNudgePrompt = true,
			HintPrompt = true,
		}

		local IgnoreNames = {
			Bed = true,
			BedPart = true,
			Wardrobe = true,
			Cabinet = true,
			Closet = true,
			Regal_Chair = true,
			ArchivesOfficeChair = true,
			ArchivesWaitingSeats = true,
			SeatPart = true,
			SeatPrompt = true,
			Padlock = true,
			KeyObtainFake = true,
			Mandrake = true,
		}

		local trackedPrompts: { [ProximityPrompt]: boolean } = {}
		local pendingAdd: { [ProximityPrompt]: boolean } = {}
		local pendingRemove: { [ProximityPrompt]: boolean } = {}
		local lastTriggeredAt = setmetatable({}, { __mode = "k" })
		local heartbeatConn: RBXScriptConnection? = nil
		local isScanning = false
		local lastScanTime = 0
		local cleanedUp = false
		local initialized = false

		local function isIgnoredObject(prompt: ProximityPrompt, now: number): boolean
			if PromptIgnore[prompt.Name] then
				return true
			end
			if ArchivesCtrl.IsPromptBlocked and ArchivesCtrl.IsPromptBlocked(prompt, now) then
				return true
			end
			if prompt:GetAttribute("InfItems") and prompt.Name ~= "InfPrompt" then
				return true
			end
			if prompt.Name == "ActivateEventPrompt" and prompt.ObjectText == "Drawer" then
				local interactionsCount = prompt:GetAttribute("Interactions")
				if (type(interactionsCount) == "number" and interactionsCount > 0)
				or prompt.ActionText == "Close"
				or prompt.ActionText == "Open" then
					return true
				end
			end

			local parent = prompt.Parent
			if not parent then
				return true
			end
			if parent.Name == "GoldPile" or parent:GetAttribute("GoldValue") ~= nil then
				if (Floor and Floor.Value == "Fools") or (Toggles.AutoCollectGold and Toggles.AutoCollectGold.Value) then
					return true
				end
			end
			if parent:GetAttribute("JeffShop") then
				return true
			end
			if parent:IsA("Attachment") and parent.Parent and parent.Parent:GetAttribute("JeffShop") then
				return true
			end
			if parent.Parent and parent.Parent.Parent and parent.Parent.Parent.Name == "ItemSpawns" then
				return true
			end

			local current: Instance? = prompt
			while current and current ~= workspace do
				if IgnoreNames[current.Name]
				or current:IsA("Seat")
				or current:IsA("VehicleSeat")
				or CollectionService:HasTag(current, "Seat")
				or CollectionService:HasTag(current, "CartProp")
				or current:GetAttribute("SeatTipThreshold") ~= nil
				or current:GetAttribute("SeatCamYaw") ~= nil
				or current:GetAttribute("SeatCamPitch") ~= nil then
					return true
				end
				current = current.Parent
			end
			return false
		end

		local function triggerPrompt(prompt: ProximityPrompt)
			local fireppFunc = (typeof(Firepp) == "function" and Firepp)
			or (typeof(fireproximityprompt) == "function" and fireproximityprompt)
			or nil
			local triggered = false

			if fireppFunc then
				local ok = pcall(fireppFunc, prompt)
				if ok then
					triggered = true
				end
			end

			if not triggered and getcons then
				local okList, signalConns = pcall(getcons, prompt.Triggered)
				if okList and type(signalConns) == "table" then
					for _, conn in ipairs(signalConns) do
						local isActive = (conn.Enabled ~= false) and (conn.State ~= false)
						if isActive and conn.Fire then
							triggered = true
							task.spawn(pcall, conn.Fire, conn, LocalPlayer)
						end
					end
				end
			end

			if not triggered then
				pcall(function()
					prompt:InputHoldBegin()
					prompt:InputHoldEnd()
				end)
			end
		end

		local function runScanStep()
			if cleanedUp or Library.Unloaded or not (Toggles.AutoInteract and Toggles.AutoInteract.Value) then
				return
			end
			if not ProximityPromptService.Enabled then
				return
			end
			if UserInputService:GetFocusedTextBox() ~= nil then
				return
			end
			if LocalPlayer:GetAttribute("Alive") == false then
				return
			end
			if ArchivesCtrl.IsInMinigameOrCutscene and ArchivesCtrl.IsInMinigameOrCutscene() then
				return
			end
			if AutoRoomsCtrl.IsFrozenForA90 and AutoRoomsCtrl.IsFrozenForA90() then
				return
			end

			local char = LocalPlayer.Character
			if not char then return end
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health <= 0 then return end
			local hrp = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
			if not hrp or not hrp:IsA("BasePart") then return end

			local now = os.clock()
			local hrpPos = hrp.Position
			local reachDist = math.clamp(tonumber(Options.AutoInteractreach and Options.AutoInteractreach.Value) or 12, 7, 12)
			local maxDistSq = reachDist * reachDist
			local stalePrompts: { ProximityPrompt }? = nil

			for prompt in pairs(trackedPrompts) do
				if cleanedUp or Library.Unloaded or not (Toggles.AutoInteract and Toggles.AutoInteract.Value) then
					break
				end

				if not prompt.Parent or not prompt:IsDescendantOf(workspace) then
					if not stalePrompts then stalePrompts = {} end
					table.insert(stalePrompts, prompt)
				elseif prompt.Enabled then
					local lastTime = lastTriggeredAt[prompt]
					if not lastTime or (now - lastTime) >= PROMPT_COOLDOWN then
						local targetPos = GetPromptPosition(prompt)
						if targetPos then
							local offset = targetPos - hrpPos
							if offset:Dot(offset) <= maxDistSq and not isIgnoredObject(prompt, now) then
								lastTriggeredAt[prompt] = now
								triggerPrompt(prompt)
							end
						end
					end
				end
			end

			if stalePrompts then
				for _, prompt in ipairs(stalePrompts) do
					trackedPrompts[prompt] = nil
					lastTriggeredAt[prompt] = nil
				end
			end
		end

		local function flushPending()
			if next(pendingRemove) ~= nil then
				for prompt in pairs(pendingRemove) do
					trackedPrompts[prompt] = nil
					lastTriggeredAt[prompt] = nil
				end
				table.clear(pendingRemove)
			end
			if next(pendingAdd) ~= nil then
				for prompt in pairs(pendingAdd) do
					if prompt.Parent and prompt:IsDescendantOf(workspace) then
						trackedPrompts[prompt] = true
					end
				end
				table.clear(pendingAdd)
			end
		end

		local function scanAndInteract()
			if cleanedUp or Library.Unloaded or isScanning or not (Toggles.AutoInteract and Toggles.AutoInteract.Value) then
				return
			end

			local delayInterval = math.clamp(tonumber(Options.AutoInteractDelay and Options.AutoInteractDelay.Value) or 0.05, 0, 0.2)
			local now = os.clock()
			if (now - lastScanTime) < delayInterval then
				return
			end
			lastScanTime = now

			isScanning = true
			local ok, err = pcall(runScanStep)
			isScanning = false

			flushPending()

			if not ok then
				warn("[Nova Hub AutoInteract] Scan error:", err)
			end
		end

		local function ensureInitialized()
			if initialized or cleanedUp then return end
			initialized = true
			for obj in pairs(TrackedState.prompts) do
				if obj.Parent then
					trackedPrompts[obj] = true
				end
			end
		end

		local function stopLoop()
			lastScanTime = 0
			table.clear(lastTriggeredAt)
			if heartbeatConn then
				heartbeatConn:Disconnect()
				heartbeatConn = nil
			end
		end

		local function startLoop()
			if cleanedUp or Library.Unloaded or heartbeatConn then
				return
			end
			ensureInitialized()
			lastScanTime = 0
			scanAndInteract()
			if not cleanedUp and not Library.Unloaded and Toggles.AutoInteract and Toggles.AutoInteract.Value and not heartbeatConn then
				heartbeatConn = RunService.Heartbeat:Connect(scanAndInteract)
			end
		end

		local function trackPrompt(instance: Instance)
			if cleanedUp or not initialized or not instance or not instance:IsA("ProximityPrompt") then
				return
			end
			if isScanning then
				pendingRemove[instance] = nil
				pendingAdd[instance] = true
			else
				trackedPrompts[instance] = true
			end
		end

		local function untrackPrompt(instance: Instance)
			if cleanedUp or not initialized or not instance or not instance:IsA("ProximityPrompt") then
				return
			end
			if isScanning then
				pendingAdd[instance] = nil
				if trackedPrompts[instance] then
					pendingRemove[instance] = true
				end
			else
				if trackedPrompts[instance] then
					trackedPrompts[instance] = nil
					lastTriggeredAt[instance] = nil
				end
			end
		end

		local function releaseHold()
			if Options.AutoInteractKeybind and Options.AutoInteractKeybind.Mode == "Hold" then
				if Toggles.AutoInteract and Toggles.AutoInteract.Value then
					Toggles.AutoInteract:SetValue(false)
				end
			end
		end

		local function getBoundHoldKeyName(): string?
			local kp = Options.AutoInteractKeybind
			if not kp or kp.Mode ~= "Hold" then
				return nil
			end
			local val = kp.Value
			if typeof(val) == "EnumItem" then
				return val.Name
			elseif type(val) == "string" and val ~= "" then
				return val
			end
			return "R"
		end

		table.insert(Connections, UserInputService.InputBegan:Connect(function(input, gameProcessed)
			if gameProcessed or cleanedUp or Library.Unloaded or Library.Toggled then
				return
			end
			if input.UserInputType == Enum.UserInputType.Keyboard then
				local boundName = getBoundHoldKeyName()
				if boundName and input.KeyCode.Name == boundName then
					if Toggles.AutoInteract and not Toggles.AutoInteract.Value then
						Toggles.AutoInteract:SetValue(true)
					end
				end
			end
		end))

		table.insert(Connections, UserInputService.InputEnded:Connect(function(input)
			if cleanedUp or Library.Unloaded then
				return
			end
			if input.UserInputType == Enum.UserInputType.Keyboard then
				local boundName = getBoundHoldKeyName()
				if boundName and input.KeyCode.Name == boundName then
					if Toggles.AutoInteract and Toggles.AutoInteract.Value then
						Toggles.AutoInteract:SetValue(false)
					end
				end
			end
		end))

		table.insert(Connections, UserInputService.WindowFocusReleased:Connect(releaseHold))
		table.insert(Connections, UserInputService.TextBoxFocused:Connect(releaseHold))
		table.insert(Connections, GuiService.MenuOpened:Connect(releaseHold))

		ensureInitialized()

		AutoInteractController.Track = trackPrompt
		AutoInteractController.Untrack = untrackPrompt
		AutoInteractController.Start = startLoop
		AutoInteractController.Stop = stopLoop
		AutoInteractController.Cleanup = function()
			if cleanedUp then return end
			cleanedUp = true
			stopLoop()
			table.clear(trackedPrompts)
			table.clear(pendingAdd)
			table.clear(pendingRemove)
			table.clear(lastTriggeredAt)
		end
	end

	AutoBox:AddToggle("AutoInteract", {
		Text = "Auto Interact",
		Default = false,
		Tooltip = "Automatically Interacts with things when near",
		Callback = function(Value)
			if Value then
				AutoInteractController.Start()
			else
				AutoInteractController.Stop()
			end
		end,
	}):AddKeyPicker("AutoInteractKeybind", {
		Default = "R",
		SyncToggleState = true,
		Mode = Library.IsMobile and "Toggle" or "Hold",
		Text = "Auto Interact",
		NoUI = false,
	})

	AutoBox:AddSlider("AutoInteractDelay", {
		Text = "Auto Interact Delay",
		Default = 0.05,
		Min = 0,
		Max = 0.2,
		Rounding = 2,
		Compact = false,
	})

	AutoBox:AddSlider("AutoInteractreach", {
		Text = "Auto Interact Range",
		Default = 12,
		Min = 7,
		Max = 12,
		Rounding = 2,
		Compact = false,
	})

	AutoBox:AddDivider()
	AutoBox:AddToggle("AutoLibraryCode", { Text = "Auto Library Code", Default = false })
	AutoBox:AddToggle("BruteForceLibCode", { Text = "Bruteforce Library Code", Default = false })
	AutoBox:AddToggle("AutoHeartbeat", {
		Text = "Auto Heartbeat Minigame",
		Default = false,
		Callback = function(Value)
			if not Value then
				HeartbeatSolver.Reset()
			end
		end,
	})

	local HookedBreakers = setmetatable({}, { __mode = "k" })
	local function Breaker(part: Instance)
		local existingRun = HookedBreakers[part]
		if existingRun then
			if type(existingRun) == "function" then
				task.spawn(existingRun)
			end
			return
		end
		HookedBreakers[part] = true

		local sGui = part:WaitForChild("SurfaceGui", 5)
		local frame = sGui and sGui:WaitForChild("Frame", 5)
		local label = frame and frame:WaitForChild("Code", 5)
		if not label or not label:IsA("TextLabel") then
			HookedBreakers[part] = nil
			return
		end

		local seen = {}
		local pendingQTrans: number? = nil

		local function applySwitch(targetId: number, trans: number)
			for _, v in ipairs(part:GetChildren()) do
				if v.Name == "BreakerSwitch" and v:GetAttribute("ID") == targetId then
					local pc = v:FindFirstChild("PrismaticConstraint")
					local light = v:FindFirstChild("Light")
					local sound = v:FindFirstChild("Sound")
					if trans == 0 then
						if v:GetAttribute("Enabled") then return end
						v:SetAttribute("Enabled", true)
						if pc and pc:IsA("PrismaticConstraint") then pc.TargetPosition = -0.2 end
						if light and light:IsA("BasePart") then
							light.Material = Enum.Material.Neon
							local spark = light:FindFirstChild("Spark", true)
							if spark and spark:IsA("ParticleEmitter") then spark:Emit(1) end
						end
						if sound and sound:IsA("Sound") then sound:Play() end
					elseif trans == 1 then
						if not v:GetAttribute("Enabled") then return end
						v:SetAttribute("Enabled", false)
						if pc and pc:IsA("PrismaticConstraint") then pc.TargetPosition = 0.2 end
						if light and light:IsA("BasePart") then light.Material = Enum.Material.Glass end
						if sound and sound:IsA("Sound") then sound:Play() end
					end
					break
				end
			end
		end

		local function findSingleMissingId(): number?
			local missingId: number? = nil
			local missingCount = 0
			for _, v in ipairs(part:GetChildren()) do
				if v.Name == "BreakerSwitch" then
					local id = v:GetAttribute("ID")
					if type(id) == "number" and not seen[id] then
						missingId = id
						missingCount += 1
						if missingCount > 1 then
							return nil
						end
					end
				end
			end
			return missingCount == 1 and missingId or nil
		end

		local function run()
			local rawBefore = label.Text
			if rawBefore == "..." or rawBefore == "" then
				table.clear(seen)
				pendingQTrans = nil
				return
			end

			task.wait(0.05)
			if Library.Unloaded or not (Toggles.AutoBreaker and Toggles.AutoBreaker.Value) or not part.Parent then return end

			local raw = label.Text
			if raw == "..." or raw == "" then
				table.clear(seen)
				pendingQTrans = nil
				return
			end

			local codeFrame = label:FindFirstChild("Frame")
			if not codeFrame or not codeFrame:IsA("GuiObject") then return end
			local trans = codeFrame.BackgroundTransparency

			local target = tonumber(raw)
			if target then
				seen[target] = true
				applySwitch(target, trans)
				if pendingQTrans ~= nil then
					local missingId = findSingleMissingId()
					if missingId then
						local qTrans = pendingQTrans
						pendingQTrans = nil
						seen[missingId] = true
						applySwitch(missingId, qTrans)
					end
				end
			elseif string.find(raw, "?", 1, true) then
				local missingId = findSingleMissingId()
				if missingId then
					seen[missingId] = true
					pendingQTrans = nil
					applySwitch(missingId, trans)
				else
					pendingQTrans = trans
				end
			end
		end

		HookedBreakers[part] = run
		TrackTransientConn(part, label:GetPropertyChangedSignal("Text"):Connect(run))
		run()
	end

	AutoBox:AddToggle("AutoBreaker", {
		Text = "Auto Breaker Minigame",
		Default = false,
		Callback = function(Value)
			if Value then
				local rooms = workspace:FindFirstChild("CurrentRooms")
				if not rooms then return end
				for _, v in ipairs(rooms:GetDescendants()) do
					if v.Name == "ElevatorBreaker" then
						task.spawn(Breaker, v)
					end
				end
			end
		end,
	})

	local WHITE_COLOR = Color3.new(1, 1, 1)
	local LightingState = {
		oldFogEnd = nil :: number?,
		oldFogStart = nil :: number?,
		origAmbient = Lighting.Ambient,
		origOutdoorAmbient = Lighting.OutdoorAmbient,
		origBrightness = Lighting.Brightness,
		origGlobalShadows = Lighting.GlobalShadows,
		fullBrightSaved = false,
		cachedAtmospheres = {} :: { [Atmosphere]: boolean },
	}
	local CameraFogTargets = {
		cc = {} :: { [ColorCorrectionEffect]: boolean },
		atmos = {} :: { [Atmosphere]: boolean },
		smoke = {} :: { [ParticleEmitter]: boolean },
	}

	local function TrackCameraFogChild(child: Instance)
		if child:IsA("ColorCorrectionEffect") and child.Name ~= "yea" and child.Name ~= "LiveSanity" then
			CameraFogTargets.cc[child] = true
		elseif child:IsA("Atmosphere") then
			CameraFogTargets.atmos[child] = true
		elseif child.Name == "GasBox" then
			local smoke = child:FindFirstChild("SmokeParticles")
			if smoke and smoke:IsA("ParticleEmitter") then
				CameraFogTargets.smoke[smoke] = true
			else
				TrackTransientConn(child, child.ChildAdded:Connect(function(sub)
					if sub.Name == "SmokeParticles" and sub:IsA("ParticleEmitter") then
						CameraFogTargets.smoke[sub] = true
					end
				end))
			end
		end
	end

	local function UntrackCameraFogChild(child: Instance)
		if child:IsA("ColorCorrectionEffect") then
			CameraFogTargets.cc[child] = nil
		elseif child:IsA("Atmosphere") then
			CameraFogTargets.atmos[child] = nil
		elseif child.Name == "GasBox" then
			local smoke = child:FindFirstChild("SmokeParticles")
			if smoke and smoke:IsA("ParticleEmitter") then
				CameraFogTargets.smoke[smoke] = nil
			end
		end
	end

	local function RebuildCameraFogTargets(cam: Camera?)
		table.clear(CameraFogTargets.cc)
		table.clear(CameraFogTargets.atmos)
		table.clear(CameraFogTargets.smoke)
		if not cam then return end
		for _, child in ipairs(cam:GetChildren()) do
			TrackCameraFogChild(child)
		end
	end

	for _, v in ipairs(Lighting:GetChildren()) do
		if v:IsA("Atmosphere") then
			LightingState.cachedAtmospheres[v] = true
		end
	end
	table.insert(Connections, Lighting.ChildAdded:Connect(function(v)
		if v:IsA("Atmosphere") then
			LightingState.cachedAtmospheres[v] = true
		end
	end))
	table.insert(Connections, Lighting.ChildRemoved:Connect(function(v)
		if v:IsA("Atmosphere") then
			LightingState.cachedAtmospheres[v] = nil
		end
	end))

	local function RestoreCameraFogEffects(cam: Camera?)
		if not cam then return end
		for _, child in ipairs(cam:GetChildren()) do
			if child:IsA("ColorCorrectionEffect") then
				local oldCC = child:GetAttribute("OldCCEnabled")
				if oldCC ~= nil then
					child.Enabled = (oldCC == true)
					child:SetAttribute("OldCCEnabled", nil)
				end
			elseif child:IsA("Atmosphere") then
				local oldDensity = child:GetAttribute("OldDensity")
				if type(oldDensity) == "number" then child.Density = oldDensity; child:SetAttribute("OldDensity", nil) end
				local oldHaze = child:GetAttribute("OldHaze")
				if type(oldHaze) == "number" then child.Haze = oldHaze; child:SetAttribute("OldHaze", nil) end
				local oldGlare = child:GetAttribute("OldGlare")
				if type(oldGlare) == "number" then child.Glare = oldGlare; child:SetAttribute("OldGlare", nil) end
			elseif child.Name == "GasBox" then
				local smoke = child:FindFirstChild("SmokeParticles")
				if smoke and smoke:IsA("ParticleEmitter") then
					local oldEnabled = smoke:GetAttribute("OldEnabled")
					if oldEnabled ~= nil then
						smoke.Enabled = (oldEnabled == true)
						smoke:SetAttribute("OldEnabled", nil)
					end
				end
			end
		end
	end

	local function ApplyFullBrightRooms()
		if not (Toggles.FullBright and Toggles.FullBright.Value) then return end
		local FBRooms = workspace:FindFirstChild("CurrentRooms")
		if not FBRooms then return end
		local FBNum = tonumber(LocalPlayer:GetAttribute("CurrentRoom")) or 0
		for roomIdx = math.max(0, FBNum - 1), FBNum + 1 do
			local FBRoom = FBRooms:FindFirstChild(tostring(roomIdx))
			if FBRoom then
				if not FBRoom:GetAttribute("NovaSavedAmbient") then
					FBRoom:SetAttribute("OldAmbient", FBRoom:GetAttribute("Ambient"))
					FBRoom:SetAttribute("NovaSavedAmbient", true)
				end
				if FBRoom:GetAttribute("Ambient") ~= WHITE_COLOR then
					FBRoom:SetAttribute("Ambient", WHITE_COLOR)
				end
			end
		end
	end

	LightingBox:AddToggle("NoFog", {
		Text = "No Fog",
		Default = false,
		Tooltip = "Removes fog, Atmosphere haze/density, Firedamp smoke and Camera ColorCorrection effects",
		Callback = function(Value)
			if Value then
				if LightingState.oldFogEnd == nil then
					LightingState.oldFogEnd = Lighting.FogEnd
				end
				if LightingState.oldFogStart == nil then
					LightingState.oldFogStart = Lighting.FogStart
				end
				for v in pairs(LightingState.cachedAtmospheres) do
					if v.Parent then
						if v:GetAttribute("OldDensity") == nil then
							v:SetAttribute("OldDensity", v.Density)
						end
						if v:GetAttribute("OldHaze") == nil then
							v:SetAttribute("OldHaze", v.Haze)
						end
						if v:GetAttribute("OldGlare") == nil then
							v:SetAttribute("OldGlare", v.Glare)
						end
					end
				end
			else
				for v in pairs(LightingState.cachedAtmospheres) do
					if v.Parent then
						local oldDensity = v:GetAttribute("OldDensity")
						if type(oldDensity) == "number" then
							v.Density = oldDensity
							v:SetAttribute("OldDensity", nil)
						end
						local oldHaze = v:GetAttribute("OldHaze")
						if type(oldHaze) == "number" then
							v.Haze = oldHaze
							v:SetAttribute("OldHaze", nil)
						end
						local oldGlare = v:GetAttribute("OldGlare")
						if type(oldGlare) == "number" then
							v.Glare = oldGlare
							v:SetAttribute("OldGlare", nil)
						end
					end
				end
				if LightingState.oldFogEnd ~= nil then
					Lighting.FogEnd = LightingState.oldFogEnd
					LightingState.oldFogEnd = nil
				end
				if LightingState.oldFogStart ~= nil then
					Lighting.FogStart = LightingState.oldFogStart
					LightingState.oldFogStart = nil
				end
				RestoreCameraFogEffects(Camera)
			end
		end,
	})

	LightingBox:AddToggle("FullBright", {
		Text = "Fullbright",
		Default = false,
		Tooltip = "Make you see in darkness",
		Callback = function(Value)
			if Value then
				if not LightingState.fullBrightSaved then
					LightingState.origAmbient = Lighting.Ambient
					LightingState.origOutdoorAmbient = Lighting.OutdoorAmbient
					LightingState.origBrightness = Lighting.Brightness
					LightingState.origGlobalShadows = Lighting.GlobalShadows
					LightingState.fullBrightSaved = true
				end
				ApplyFullBrightRooms()
			else
				if LightingState.fullBrightSaved then
					Lighting.Ambient = LightingState.origAmbient
					Lighting.OutdoorAmbient = LightingState.origOutdoorAmbient
					Lighting.Brightness = LightingState.origBrightness
					Lighting.GlobalShadows = LightingState.origGlobalShadows
					LightingState.fullBrightSaved = false
				end
				local rooms = workspace:FindFirstChild("CurrentRooms")
				if rooms then
					for _, v in ipairs(rooms:GetChildren()) do
						if v:GetAttribute("NovaSavedAmbient") then
							v:SetAttribute("Ambient", v:GetAttribute("OldAmbient"))
							v:SetAttribute("OldAmbient", nil)
							v:SetAttribute("NovaSavedAmbient", nil)
						else
							local oldAmb = v:GetAttribute("OldAmbient")
							if oldAmb ~= nil then
								v:SetAttribute("Ambient", oldAmb)
								v:SetAttribute("OldAmbient", nil)
							end
						end
					end
				end
			end
		end,
	})

	local ESPHooks: { [string]: any } = {}
	local ActiveEyes: { [Instance]: boolean } = {}
	local ActiveBackdoorLookman: { [Instance]: boolean } = {}
	local ActiveCrucifixTargets: { [Instance]: number } = {}

	do
		local DoorColor = Color3.fromRGB(120, 255, 120)
		local ItemsColor = Color3.fromRGB(0, 50, 180)
		local HidingPlaceColor = Color3.fromRGB(255, 255, 255)
		local LeverColor = Color3.fromRGB(150, 150, 150)
		local BookColor = Color3.fromRGB(0, 50, 180)
		local BreakerColor = Color3.fromRGB(0, 50, 180)
		local GoldColor = Color3.fromRGB(255, 255, 0)
		local LadderColor = Color3.fromRGB(0, 191, 255)
		local FuseColor = Color3.fromRGB(255, 170, 0)
		local EntityColor = Color3.new(1, 0, 0)

		local RegisteredESPParts = setmetatable({}, { __mode = "k" })
		local WatchedObjectiveAttrs = setmetatable({}, { __mode = "k" })
		local NotifyConns: { [RBXScriptConnection]: boolean } = {}

		local StyleModes = {
			{ id = "Global", short = "GLB", text = nil, hl = nil, tracer = nil },
			{ id = "Highlight/Text", short = "H+T", text = true, hl = true, tracer = false },
			{ id = "Text", short = "TXT", text = true, hl = false, tracer = false },
			{ id = "Highlight", short = "HL", text = false, hl = true, tracer = false },
			{ id = "Highlight/Text + Tracer", short = "ALL+T", text = true, hl = true, tracer = true },
			{ id = "Text + Tracer", short = "T+TR", text = true, hl = false, tracer = true },
			{ id = "Highlight + Tracer", short = "HL+TR", text = false, hl = true, tracer = true },
			{ id = "Tracer", short = "TR", text = false, hl = false, tracer = true },
		}
		local StyleById: { [string]: any } = {}
		for idx, st in ipairs(StyleModes) do
			st.index = idx
			StyleById[st.id] = st
		end

		local DisabledESPItems: { [string]: { [string]: boolean } } = {}
		local CategoryDefaultStyle: { [string]: string } = {}
		local ItemStyleOverrides: { [string]: { [string]: string } } = {}
		local ActiveCustomESP: { [Instance]: { catKey: string, itemKey: string } } = {}
		local OpenESPPopupClosers: { [() -> ()]: boolean } = {}
		local ESPPopupRoots: { Instance } = {}

		local function CloseAllESPPopups(exceptFn: (() -> ())?)
			for closeFn in pairs(OpenESPPopupClosers) do
				if closeFn ~= exceptFn then
					pcall(closeFn)
				end
			end
		end

		local function MakeCategory()
			return {
				active = {} :: { [Instance]: string },
				itemKeys = {} :: { [Instance]: string },
				rooms = {} :: { [number]: { [Instance]: boolean } },
				strings = {} :: { [any]: string },
			}
		end

		local Cats = {
			Door = MakeCategory(),
			Objective = MakeCategory(),
			HidingPlace = MakeCategory(),
			GateLever = MakeCategory(),
			Books = MakeCategory(),
			Breakers = MakeCategory(),
			Gold = MakeCategory(),
			Entity = MakeCategory(),
			Ladder = MakeCategory(),
			Fuse = MakeCategory(),
		}
		local DoorCrossBoards: { [Instance]: { boards: Instance, adornee: Instance, doorModel: Instance, hl: Highlight? } } = {}

		local function IsESPItemEnabled(catKey: string, itemKey: string): boolean
			local tbl = DisabledESPItems[catKey]
			return not (tbl and tbl[itemKey] == true)
		end

		local function ResolveEffectiveStyleId(catKey: string, itemKey: string): string
			local overrides = ItemStyleOverrides[catKey]
			local ov = overrides and overrides[itemKey]
			if ov and ov ~= "Global" and StyleById[ov] then
				return ov
			end
			local catSt = CategoryDefaultStyle[catKey]
			if catSt and catSt ~= "Global" and StyleById[catSt] then
				return catSt
			end
			return "Global"
		end

		local function SyncSingleDoorCrossBoards(doorPart: Instance, cb: { boards: Instance, adornee: Instance, doorModel: Instance, hl: Highlight? }, cam: Camera?, rainbowColor: Color3?, settings: { [string]: any }, suppressed: boolean)
			local doorEnabled = (Toggles.Door ~= nil and Toggles.Door.Value == true) and IsESPItemEnabled("Door", "Door")
			if not doorPart.Parent or not cb.boards.Parent or not cb.adornee.Parent or not doorEnabled or Cats.Door.active[doorPart] == nil then
				if cb.hl and cb.hl.Parent then
					cb.hl:Destroy()
				end
				cb.hl = nil
				DoorCrossBoards[doorPart] = nil
				return
			end

			local data = ESPLibrary and ESPLibrary.Cache and ESPLibrary.Cache[doorPart]
			if not data then
				if cb.hl and cb.hl.Parent then
					cb.hl.Enabled = false
				end
				return
			end

			local customInfo = ActiveCustomESP[doorPart]
			local stId = customInfo and ResolveEffectiveStyleId(customInfo.catKey, customInfo.itemKey) or "Global"
			local st = (stId ~= "Global") and StyleById[stId] or nil

			local isOn = not suppressed and (data.Tag and data.Tag.Enabled == true)
			if isOn and (data.LastDistance == nil or data.LastDistance < 0) and cam and data.Root and data.Root.Parent then
				local _, onScrInit = cam:WorldToViewportPoint(data.Root.Position)
				if not onScrInit then
					isOn = false
				end
			end

			local wantHL: boolean
			if st then
				wantHL = isOn and (st.hl == true)
			else
				local espMode = settings.ESPMode or "Highlight/Text"
				wantHL = isOn and (espMode == "Highlight" or espMode == "Highlight/Text")
			end

			local dispColor = rainbowColor or data.Color or DoorColor

			if wantHL then
				if not data.Box or not data.Box.Parent then
					local doorHL = doorPart:FindFirstChildOfClass("Highlight")
					local createdDoorHL = false
					if not doorHL then
						doorHL = Instance.new("Highlight")
						doorHL.Name = "ESPHighlight"
						doorHL.Adornee = doorPart
						doorHL.FillColor = dispColor
						doorHL.FillTransparency = 0.6
						doorHL.OutlineColor = dispColor
						doorHL.OutlineTransparency = 1
						doorHL.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
						doorHL.Enabled = true
						doorHL.Parent = doorPart
						createdDoorHL = true
					end
					data.Box = doorHL
					data.HighlightInstance = doorHL
					if createdDoorHL then
						data.OwnsHighlight = true
					end
					data.LastBoxEnabled = true
					data.LastHighlightColor = dispColor
				end

				local hl = cb.hl
				local hlParent: Instance = (cb.doorModel and cb.doorModel.Parent) and cb.doorModel or SeekPath
				if not hl or not hl.Parent or hl.Parent ~= hlParent then
					if hl and hl.Parent then
						hl:Destroy()
					end
					hl = Instance.new("Highlight")
					hl.Name = "NovaCrossBoardsHL"
					hl.Adornee = cb.adornee
					hl.FillTransparency = 0.6
					hl.OutlineTransparency = 1
					hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					hl.Parent = hlParent
					cb.hl = hl
				elseif hl.Adornee ~= cb.adornee then
					hl.Adornee = cb.adornee
				end

				if hl.FillColor ~= dispColor then
					hl.FillColor = dispColor
				end
				if hl.OutlineColor ~= dispColor then
					hl.OutlineColor = dispColor
				end
				if not hl.Enabled then
					hl.Enabled = true
				end
			else
				if cb.hl and cb.hl.Parent and cb.hl.Enabled then
					cb.hl.Enabled = false
				end
			end
		end

		local function RegisterDoorCrossBoards(doorModel: Instance, doorPart: Instance)
			local boards = doorPart:FindFirstChild("CrossBoards") or doorModel:FindFirstChild("CrossBoards")
			if not boards then
				local old = DoorCrossBoards[doorPart]
				if old then
					if old.hl and old.hl.Parent then
						old.hl:Destroy()
					end
					DoorCrossBoards[doorPart] = nil
				end
				return
			end

			local adornee: Instance? = (boards:IsA("Model") or boards:IsA("BasePart")) and boards
			or (boards:FindFirstChildWhichIsA("Model") or boards:FindFirstChildWhichIsA("BasePart"))
			if not adornee then return end

			local cb = DoorCrossBoards[doorPart]
			if cb then
				if cb.boards ~= boards or cb.adornee ~= adornee or cb.doorModel ~= doorModel then
					if cb.hl and cb.hl.Parent then
						cb.hl:Destroy()
					end
					cb = { boards = boards, adornee = adornee, doorModel = doorModel, hl = nil }
					DoorCrossBoards[doorPart] = cb
				end
			else
				cb = { boards = boards, adornee = adornee, doorModel = doorModel, hl = nil }
				DoorCrossBoards[doorPart] = cb
			end

			local cam = Camera
			local settings = (ESPLibrary and ESPLibrary.Settings) or {}
			local rainbowOn = settings.Rainbow == true
			local rainbowColor = rainbowOn and (ESPLibrary.RainbowColor or Color3.fromHSV((os.clock() % 5) / 5, 1, 1)) or nil
			local suppressed = (settings.MaxDistance or 999999) <= 0 or settings.ESPMode == "None"
			SyncSingleDoorCrossBoards(doorPart, cb, cam, rainbowColor, settings, suppressed)
		end

		local function ApplyCustomStyleToEntry(part: Instance, info: { catKey: string, itemKey: string }, cam: Camera?, originX: number, originY: number, rainbowColor: Color3?, settings: { [string]: any }, suppressed: boolean)
			if not part or not part.Parent or not info then
				if part then ActiveCustomESP[part] = nil end
				return
			end
			local data = ESPLibrary and ESPLibrary.Cache and ESPLibrary.Cache[part]
			if not data then
				return
			end
			local stId = ResolveEffectiveStyleId(info.catKey, info.itemKey)
			local st = StyleById[stId]
			if not st or st.id == "Global" then
				ActiveCustomESP[part] = nil
				return
			end

			local isOn = not suppressed and (data.Tag and data.Tag.Enabled == true)
			if isOn and (data.LastDistance == nil or data.LastDistance < 0) and cam and data.Root and data.Root.Parent then
				local _, onScrInit = cam:WorldToViewportPoint(data.Root.Position)
				if not onScrInit then
					isOn = false
				end
			end

			local dist = (data.LastDistance and data.LastDistance >= 0) and data.LastDistance or 0
			if cam and data.Root and data.Root.Parent then
				dist = (data.Root.Position - cam.CFrame.Position).Magnitude
				data.LastDistance = dist
			end

			local dispColor = rainbowColor or data.Color or Color3.new(1, 1, 1)

			if data.Text then
				local wantText = isOn and (st.text == true)
				if wantText then
					if data.Text.TextTransparency ~= 0 then
						data.Text.TextTransparency = 0
					end
					if data.Text.TextColor3 ~= dispColor then
						data.Text.TextColor3 = dispColor
					end
					data.LastTextColor = dispColor
					local fovScale = cam and (cam.FieldOfView / 70) or 1
					local textSize = (settings.TextSize or 25) * fovScale
					if data.LastTextSize ~= textSize then
						data.Text.TextSize = textSize
						data.LastTextSize = textSize
					end
					if settings.Distance ~= false then
						local distFloor = math.floor(dist)
						if data.LastDisplayedDistance ~= distFloor then
							data.Text.Text = (data.Name or "") .. "\n[" .. distFloor .. "m]"
							data.LastDisplayedDistance = distFloor
						end
					elseif data.LastDisplayedDistance ~= -2 then
						data.Text.Text = data.Name or ""
						data.LastDisplayedDistance = -2
					end
				end
				if data.Text.Visible ~= wantText then
					data.Text.Visible = wantText
				end
				data.LastTextVisible = wantText
			end

			local wantHL = isOn and (st.hl == true)
			if wantHL and (not data.Box or not data.Box.Parent) then
				local hl = part:FindFirstChild("ESPHighlight")
				local created = false
				if not (hl and hl:IsA("Highlight")) then
					hl = Instance.new("Highlight")
					hl.Name = "ESPHighlight"
					hl.Adornee = part
					hl.FillColor = dispColor
					hl.FillTransparency = 0.6
					hl.OutlineColor = dispColor
					hl.OutlineTransparency = 1
					hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					hl.Enabled = true
					hl.Parent = part
					created = true
				end
				data.Box = hl
				data.HighlightInstance = hl
				if created then
					data.OwnsHighlight = true
				end
			end
			if data.Box then
				if data.Box.Enabled ~= wantHL then
					data.Box.Enabled = wantHL
				end
				if wantHL then
					if data.Box.FillColor ~= dispColor then
						data.Box.FillColor = dispColor
					end
					data.LastHighlightColor = dispColor
				end
				data.LastBoxEnabled = wantHL
			end

			if data.Line then
				local distOk = dist < 1500
				local wantTracer = isOn and (st.tracer == true) and distOk
				if wantTracer then
					if cam and data.Root and data.Root.Parent then
						local sp, onScr = cam:WorldToViewportPoint(data.Root.Position)
						if onScr then
							local sx, sy = sp.X, sp.Y
							local dx = sx - originX
							local dy = sy - originY
							local len = math.sqrt(dx * dx + dy * dy)
							local rot = math.deg(math.atan2(dy, dx))
							if data.LastTracerX ~= sx or data.LastTracerY ~= sy or data.LastTracerLength ~= len or data.LastTracerRotation ~= rot
							or data.LastTracerOriginX ~= originX or data.LastTracerOriginY ~= originY then
								local cx = originX + dx * 0.5
								local cy = originY + dy * 0.5
								data.Line.Size = UDim2.new(0, len, 0, 1)
								data.Line.Position = UDim2.new(0, cx, 0, cy)
								data.Line.Rotation = rot
								data.LastTracerX = sx
								data.LastTracerY = sy
								data.LastTracerLength = len
								data.LastTracerRotation = rot
								data.LastTracerOriginX = originX
								data.LastTracerOriginY = originY
							end
							if data.LastLineColor ~= dispColor then
								data.Line.BackgroundColor3 = dispColor
								data.LastLineColor = dispColor
							end
							if data.Line.BackgroundTransparency ~= 0 then
								data.Line.BackgroundTransparency = 0
							end
						else
							wantTracer = false
						end
					end
					if data.Line.Visible ~= wantTracer then
						data.Line.Visible = wantTracer
					end
					data.LastLineVisible = wantTracer
				else
					if data.Line.Visible then
						data.Line.Visible = false
					end
					data.LastLineVisible = false
				end
			end
		end

		local function SyncPartCustomStyle(catKey: string, part: Instance, itemKey: string?)
			if not part then return end
			local resolvedKey = itemKey or (Cats[catKey] and Cats[catKey].itemKeys[part])
			if not resolvedKey then
				ActiveCustomESP[part] = nil
				return
			end
			if ResolveEffectiveStyleId(catKey, resolvedKey) ~= "Global" then
				local info = { catKey = catKey, itemKey = resolvedKey }
				ActiveCustomESP[part] = info
				if ESPLibrary and ESPLibrary.Cache and ESPLibrary.Cache[part] then
					local cam = Camera
					local vp = cam and cam.ViewportSize or Vector2.new(1920, 1080)
					local settings = ESPLibrary.Settings or {}
					local rainbowOn = settings.Rainbow == true
					local rainbowColor = rainbowOn and (ESPLibrary.RainbowColor or Color3.fromHSV((os.clock() % 5) / 5, 1, 1)) or nil
					local suppressed = (settings.MaxDistance or 999999) <= 0 or settings.ESPMode == "None"
					ApplyCustomStyleToEntry(part, info, cam, vp.X * 0.5, vp.Y, rainbowColor, settings, suppressed)
				end
			else
				ActiveCustomESP[part] = nil
				local data = ESPLibrary and ESPLibrary.Cache and ESPLibrary.Cache[part]
				if data then
					local espMode = (ESPLibrary.Settings and ESPLibrary.Settings.ESPMode) or "Highlight/Text"
					local showText = (espMode == "Text" or espMode == "Highlight/Text")
					local showHL = (espMode == "Highlight" or espMode == "Highlight/Text")
					local isOn = data.Tag and data.Tag.Enabled == true
					if data.Text then
						local vis = isOn and showText
						data.Text.Visible = vis
						data.LastTextVisible = vis
					end
					if data.Box then
						local hlVis = isOn and showHL
						data.Box.Enabled = hlVis
						data.LastBoxEnabled = hlVis
					end
					if data.Line and not (ESPLibrary.Settings and ESPLibrary.Settings.Tracers) then
						data.Line.Visible = false
						data.LastLineVisible = false
					end
					if typeof(ESPLibrary.UpdateESP) == "function" then
						ESPLibrary:UpdateESP(part)
					end
				end
			end
			if catKey == "Door" and DoorCrossBoards[part] then
				local cam = Camera
				local settings = (ESPLibrary and ESPLibrary.Settings) or {}
				local rainbowOn = settings.Rainbow == true
				local rainbowColor = rainbowOn and (ESPLibrary.RainbowColor or Color3.fromHSV((os.clock() % 5) / 5, 1, 1)) or nil
				local suppressed = (settings.MaxDistance or 999999) <= 0 or settings.ESPMode == "None"
				SyncSingleDoorCrossBoards(part, DoorCrossBoards[part], cam, rainbowColor, settings, suppressed)
			end
		end

		local function SyncAllCustomStylesForCategory(catKey: string)
			local cat = Cats[catKey]
			if not cat then return end
			for part, itemKey in pairs(cat.active) do
				local realKey = cat.itemKeys[part] or itemKey
				SyncPartCustomStyle(catKey, part, realKey)
			end
		end

		local function ApplyCustomESPStylesStep()
			if (next(ActiveCustomESP) == nil and next(DoorCrossBoards) == nil) or not ESPLibrary or not ESPLibrary.Cache then
				return
			end
			local cam = Camera
			local vp = cam and cam.ViewportSize or Vector2.new(1920, 1080)
			local originX, originY = vp.X * 0.5, vp.Y
			local settings = ESPLibrary.Settings or {}
			local rainbowOn = settings.Rainbow == true
			local rainbowColor = rainbowOn and (ESPLibrary.RainbowColor or Color3.fromHSV((os.clock() % 5) / 5, 1, 1)) or nil
			local suppressed = (settings.MaxDistance or 999999) <= 0 or settings.ESPMode == "None"

			for part, info in pairs(ActiveCustomESP) do
				ApplyCustomStyleToEntry(part, info, cam, originX, originY, rainbowColor, settings, suppressed)
			end
			for doorPart, cb in pairs(DoorCrossBoards) do
				SyncSingleDoorCrossBoards(doorPart, cb, cam, rainbowColor, settings, suppressed)
			end
		end

		local function TrackESPPart(part: Instance, catKey: string)
			local list = RegisteredESPParts[part]
			if not list then
				RegisteredESPParts[part] = { [catKey] = true }
			else
				list[catKey] = true
			end
		end

		local function RemovePartFromCategory(catKey: string, part: Instance?)
			local cat = Cats[catKey]
			if not part or not cat or cat.active[part] == nil then return end
			if catKey == "Door" and DoorCrossBoards[part] then
				local cb = DoorCrossBoards[part]
				if cb.hl and cb.hl.Parent then
					cb.hl:Destroy()
				end
				DoorCrossBoards[part] = nil
			end
			cat.active[part] = nil
			cat.itemKeys[part] = nil
			if ActiveCustomESP[part] and ActiveCustomESP[part].catKey == catKey then
				ActiveCustomESP[part] = nil
			end
			local list = RegisteredESPParts[part]
			if list then
				list[catKey] = nil
				if next(list) == nil then
					RegisteredESPParts[part] = nil
				end
			end
			ESPLibrary:RemoveESP(part)
		end

		local function AddPartToCategory(catKey: string, part: Instance?, txt: string, color: Color3, roomNum: number?, itemKey: string?)
			if not part then return end
			local resolvedItemKey = itemKey or txt
			local cat = Cats[catKey]
			if not IsESPItemEnabled(catKey, resolvedItemKey) then
				if cat.active[part] ~= nil then
					RemovePartFromCategory(catKey, part)
				end
				return
			end

			local existing = cat.active[part]
			cat.itemKeys[part] = resolvedItemKey
			if roomNum then
				local bucket = cat.rooms[roomNum]
				if not bucket then
					bucket = {}
					cat.rooms[roomNum] = bucket
				end
				bucket[part] = true
			end

			if existing == txt then
				SyncPartCustomStyle(catKey, part, resolvedItemKey)
				return
			end

			cat.active[part] = txt
			TrackESPPart(part, catKey)
			if existing ~= nil and typeof(ESPLibrary.UpdateESP) == "function" then
				ESPLibrary:UpdateESP(part, txt, color)
			else
				AddESP(part, txt, color)
			end
			SyncPartCustomStyle(catKey, part, resolvedItemKey)
		end

		local function ClearCategory(catKey: string)
			local cat = Cats[catKey]
			if catKey == "Door" then
				for _, cb in pairs(DoorCrossBoards) do
					if cb.hl and cb.hl.Parent then
						cb.hl:Destroy()
					end
				end
				table.clear(DoorCrossBoards)
			end
			for part in pairs(cat.active) do
				if ActiveCustomESP[part] and ActiveCustomESP[part].catKey == catKey then
					ActiveCustomESP[part] = nil
				end
				local list = RegisteredESPParts[part]
				if list then
					list[catKey] = nil
					if next(list) == nil then
						RegisteredESPParts[part] = nil
					end
				end
				ESPLibrary:RemoveESP(part)
			end
			table.clear(cat.active)
			table.clear(cat.itemKeys)
			table.clear(cat.rooms)
			table.clear(cat.strings)
		end

		local function UpdateCategoryColor(catKey: string, color: Color3)
			local cat = Cats[catKey]
			if not cat then return end
			for part in pairs(cat.active) do
				if not part.Parent then
					RemovePartFromCategory(catKey, part)
				elseif typeof(ESPLibrary.UpdateESP) == "function" then
					ESPLibrary:UpdateESP(part, nil, color)
				end
			end
		end

		local function CleanOldCategoryRooms(catKey: string, currentRoomNum: number)
			local cat = Cats[catKey]
			for rNum, bucket in pairs(cat.rooms) do
				if rNum < currentRoomNum or rNum > (currentRoomNum + 1) then
					for part in pairs(bucket) do
						RemovePartFromCategory(catKey, part)
					end
					cat.rooms[rNum] = nil
				else
					for part in pairs(bucket) do
						if not part.Parent then
							RemovePartFromCategory(catKey, part)
							bucket[part] = nil
						end
					end
				end
			end
		end

		local function GetCachedString(catKey: string, key: any, prefix: string?): string
			local cache = Cats[catKey].strings
			local cached = cache[key]
			if not cached then
				cached = prefix and (prefix .. tostring(key)) or tostring(key)
				cache[key] = cached
			end
			return cached
		end

		local EntityNear = {
			["Snare"] = "Snare",
			["MandrakeLive"] = "Man Drake",
			["Mandrake"] = "Man Drake",
		}
		local EntityCurrent = {
			["FigureRig"] = "Figure",
			["FigureRagdoll"] = "Figure",
			["Groundskeeper"] = "Ground Keeper",
			["LiveEntityBramble"] = "Bramble",
			["Creak"] = "Creak",
		}
		local EntityGlobal = {
			["RushMoving"] = "Rush",
			["AmbushMoving"] = "Ambush",
			["A60"] = "A-60",
			["A120"] = "A-120",
			["GlitchRush"] = "Glitch Rush",
			["GlitchAmbush"] = "Glitch Ambush",
			["BackdoorRush"] = "Blitz",
			["Dread"] = "Dread",
			["Drones"] = "Drone",
			["DronesStampede"] = "Drones Stampede",
			["Eyes"] = "Eyes",
			["Lookman"] = "Eyes",
			["BackdoorLookman"] = "Lookman",
			["JeffTheKiller"] = "Jeff",
			["LiveEntityBramble"] = "Bramble",
			["MonumentEntity"] = "Monument",
			["BashMoving"] = "Bash",
			["Scribbles"] = "Scribbles",
			["Alma"] = "Alma",
			["BrambleSnare"] = "Bramble Snare",
		}
		local EntityRoom150 = {
			["GrumbleRig"] = "Grumble",
		}
		local EntityAll = {}
		for k, v in pairs(EntityNear) do EntityAll[k] = v end
		for k, v in pairs(EntityCurrent) do EntityAll[k] = v end
		for k, v in pairs(EntityGlobal) do EntityAll[k] = v end
		for k, v in pairs(EntityRoom150) do EntityAll[k] = v end
		EntityAll["DoorFake"] = "Dupe"
		EntityAll["GiggleCeiling"] = "Giggle"
		EntityAll["TellerRig"] = "Teller"

		local function GetPortraitCameraLabel(inst: Instance): string?
			if not inst or not inst:IsA("Model") then return nil end
			local n = inst.Name
			if string.sub(n, 1, 18) == "MirrorRig_Portrait" then
				return "Portrait"
			elseif string.sub(n, 1, 15) == "MirrorRig_Mimic" then
				return "Mimic"
			elseif string.sub(n, 1, 13) == "MirrorShadow_" then
				local head = inst:FindFirstChild("Head")
				local torso = inst:FindFirstChild("UpperTorso")
				if head and head:IsA("BasePart") and head.Transparency < 1
				and torso and torso:IsA("BasePart") and torso.Transparency < 1 then
					return "Portrait"
				end
			end
			return nil
		end

		local function PrepareEntity(part: Instance): boolean
			if not part then return false end
			if part:IsA("Model") then
				if not part.PrimaryPart then
					local base = part:FindFirstChild("Root") or part:FindFirstChild("HumanoidRootPart") or part:FindFirstChildWhichIsA("BasePart")
					if not base or not base:IsA("BasePart") then return false end
					part.PrimaryPart = base
				end
			elseif not part:IsA("BasePart") then
				return false
			end
			if part.Name == "FigureRig" or part.Name == "FigureRagdoll" then
				local root = part:FindFirstChild("Root")
				if root and root:IsA("BasePart") then root.Size = Vector3.new(0.001, 0.001, 0.001) end
			end
			return true
		end

		local function AddEntityESP_Internal(part: Instance?, txt: string, color: Color3, roomNum: number?, itemKey: string?)
			if not part then return end
			local key = itemKey or txt
			if not IsESPItemEnabled("Entity", key) then
				if Cats.Entity.active[part] ~= nil then
					RemovePartFromCategory("Entity", part)
				end
				return
			end
			local existing = Cats.Entity.active[part]
			if existing == txt then
				SyncPartCustomStyle("Entity", part, key)
				return
			end
			if not PrepareEntity(part) then return end
			local cached = GetCachedString("Entity", txt)
			AddPartToCategory("Entity", part, cached, color, roomNum, key)
		end

		local function IsToggleOn(name: string): boolean
			local t = Toggles[name]
			return t ~= nil and t.Value == true
		end

		local function ResolveModelESPTarget(inst: Instance?): Instance?
			if not inst then return nil end
			if inst:IsA("BasePart") or (inst:IsA("Model") and inst.PrimaryPart) then
				return inst
			end
			local screenUI = inst:FindFirstChild("ScreenUI")
			if screenUI and screenUI:IsA("SurfaceGui") and screenUI.Adornee and screenUI.Adornee:IsA("BasePart") then
				return screenUI.Adornee
			end
			return inst:FindFirstChildWhichIsA("BasePart")
		end

		local ObjectiveIgnoredPrompts = {
			HidePrompt = true,
			ClimbPrompt = true,
			PropPrompt = true,
			InteractPrompt = true,
			RiftPrompt = true,
			StarRiftPrompt = true,
			PortraitDupePrompt = true,
			NoHidingLilBro = true,
			AnimatePrompt = true,
			RevivePrompt = true,
			SeatPrompt = true,
			CartPrompt = true,
			CartNudgePrompt = true,
			HintPrompt = true,
		}

		local function HasValidObjectivePrompt(inst: Instance, excludePrompt: ProximityPrompt?): boolean
			for _, desc in ipairs(inst:GetDescendants()) do
				if desc ~= excludePrompt and desc:IsA("ProximityPrompt") and not ObjectiveIgnoredPrompts[desc.Name] then
					return true
				end
			end
			return false
		end

		local function HasSameObjectiveAncestor(inst: Instance, stopAt: Instance, itemNameKey: string): boolean
			local baseLabel = Items[itemNameKey]
			if not baseLabel then return false end
			local cur = inst.Parent
			while cur and cur ~= stopAt and cur ~= workspace do
				if Items[cur.Name] == baseLabel then
					return true
				end
				cur = cur.Parent
			end
			return false
		end

		local function GetObjectiveItemLabel(inst: Instance, allowGenericDrop: boolean?): (string?, string?)
			local n = inst.Name
			local baseLabel = Items[n]
			if not baseLabel and allowGenericDrop then
				if n == "Key" then
					baseLabel = "Key"
				else
					local singular = inst:GetAttribute("Tool_NameSingular")
					if type(singular) == "string" and singular ~= "" then
						baseLabel = singular
					else
						local pickup = inst:GetAttribute("Pickup")
						if type(pickup) == "string" and pickup ~= "" then
							baseLabel = pickup
						end
					end
				end
			end
			if not baseLabel then
				return nil, nil
			end
			local displayLabel = baseLabel
			if n == "Drive" then
				local mode = inst:GetAttribute("Tool_ScannerMode")
				if type(mode) == "string" and mode ~= "" then
					displayLabel = string.format("%s [%s]", baseLabel, mode)
				end
			end
			return displayLabel, baseLabel
		end

		local function WatchObjectiveCompletion(inst: Instance, attrName: string, target: Instance)
			if WatchedObjectiveAttrs[inst] then return end
			WatchedObjectiveAttrs[inst] = true
			TrackTransientConn(inst, inst:GetAttributeChangedSignal(attrName):Connect(function()
				if inst:GetAttribute(attrName) == true then
					RemovePartFromCategory("Objective", target)
				end
			end))
		end

		local function ProcessSingleRoom(roomFolder: Instance?, roomNum: number, currentRoomNum: number, onlyCat: string?)
			if not roomFolder then return end
			local isCurrent = (roomNum == currentRoomNum)

			local wantDoor = (onlyCat == nil or onlyCat == "Door") and IsToggleOn("Door")
			local wantObjective = (onlyCat == nil or onlyCat == "Objective") and IsToggleOn("Objective")
			local wantHiding = (onlyCat == nil or onlyCat == "HidingPlace") and IsToggleOn("HidingPlace")
			local wantLever = (onlyCat == nil or onlyCat == "GateLever") and IsToggleOn("GateLever")
			local wantBooks = (onlyCat == nil or onlyCat == "Books") and IsToggleOn("Books") and roomNum == 50
			local wantBreakers = (onlyCat == nil or onlyCat == "Breakers") and IsToggleOn("Breakers") and roomNum == 100
			local wantGold = (onlyCat == nil or onlyCat == "Gold") and IsToggleOn("Gold")
			local wantLadder = (onlyCat == nil or onlyCat == "Ladder") and IsToggleOn("Ladder")
			local wantFuse = (onlyCat == nil or onlyCat == "Fuse") and IsToggleOn("Fuse")
			local wantEntity = (onlyCat == nil or onlyCat == "Entity") and IsToggleOn("Entity")

			if wantDoor then
				local doorModel = roomFolder:FindFirstChild("Door")
				if doorModel then
					local doorPart = doorModel:FindFirstChild("Door")
					if doorPart then
						local roomID = doorModel:GetAttribute("RoomID") or doorPart:GetAttribute("RoomID") or tostring(roomNum)
						AddPartToCategory("Door", doorPart, GetCachedString("Door", roomID, "Door "), DoorColor, roomNum, "Door")
						if IsESPItemEnabled("Door", "Door") then
							RegisterDoorCrossBoards(doorModel, doorPart)
						end
					end
				end
			end

			if not (wantDoor or wantObjective or wantHiding or wantLever or wantBooks or wantBreakers or wantGold or wantLadder or wantFuse or wantEntity) then
				return
			end

			for _, v in ipairs(roomFolder:GetDescendants()) do
				local n = v.Name

				if wantDoor then
					if n == "KeyObtain" then
						local target = ResolveModelESPTarget(v)
						if target then AddPartToCategory("Door", target, "Key", DoorColor, roomNum, "Key") end
					elseif n == "ElectrialKeyObtain" then
						local target = ResolveModelESPTarget(v)
						if target then AddPartToCategory("Door", target, "Electrical Key", DoorColor, roomNum, "Electrical Key") end
					end
				end

				if wantObjective then
					local itemName, baseItemKey = GetObjectiveItemLabel(v, false)
					if itemName and baseItemKey
					and (v:IsA("Model") or v:IsA("BasePart"))
					and not HasSameObjectiveAncestor(v, roomFolder, n)
					and HasValidObjectivePrompt(v) then
						local target = ResolveModelESPTarget(v)
						if target then
							AddPartToCategory("Objective", target, GetCachedString("Objective", itemName), ItemsColor, roomNum, baseItemKey)
						end
					elseif n == "MinesAnchor" then
						if not v:GetAttribute("Activated") then
							local target = ResolveModelESPTarget(v)
							if target then
								local sign = v:FindFirstChild("Sign")
								local label = sign and sign:FindFirstChild("TextLabel")
								local text = (label and label:IsA("TextLabel")) and label.Text or ""
								AddPartToCategory("Objective", target, GetCachedString("Objective", "Anchor " .. text), ItemsColor, roomNum, "Anchor")
								WatchObjectiveCompletion(v, "Activated", target)
							end
						end
					elseif n == "TerminalRemote" and v:IsA("RemoteFunction") and v.Parent and v.Parent:FindFirstChild("ActivateEventPrompt") then
						local term = v.Parent
						if not term:GetAttribute("Activated") then
							local target = ResolveModelESPTarget(term)
							if target then
								local tType = tostring(term:GetAttribute("Type") or "Terminal")
								AddPartToCategory("Objective", target, GetCachedString("Objective", "Terminal [" .. tType .. "]"), ItemsColor, roomNum, "Terminal")
								WatchObjectiveCompletion(term, "Activated", target)
							end
						end
					elseif n == "LaptopRemote" and v:IsA("RemoteEvent") and v.Parent and v.Parent:FindFirstChild("LaptopPrompt") then
						local lap = v.Parent
						if not lap:GetAttribute("Ejected") then
							local target = ResolveModelESPTarget(lap)
							if target then
								AddPartToCategory("Objective", target, GetCachedString("Objective", "Secret Laptop"), ItemsColor, roomNum, "Secret Laptop")
								WatchObjectiveCompletion(lap, "Ejected", target)
							end
						end
					end
				end

				if wantHiding then
					local hName = HidingPlaces[n]
					if hName then
						local target = ResolveModelESPTarget(v)
						if target then
							AddPartToCategory("HidingPlace", target, GetCachedString("HidingPlace", hName), HidingPlaceColor, roomNum, hName)
						end
					end
				end

				if wantLever and n == "LeverForGate" then
					local target = ResolveModelESPTarget(v)
					if target then AddPartToCategory("GateLever", target, "Gate Lever", LeverColor, roomNum, "Gate Lever") end
				end

				if wantBooks and n == "LiveHintBook" then
					local target = ResolveModelESPTarget(v)
					if target then AddPartToCategory("Books", target, "Library Book", BookColor, roomNum, "Library Book") end
				end

				if wantBreakers and n == "LiveBreakerPolePickup" then
					local target = ResolveModelESPTarget(v)
					if target then AddPartToCategory("Breakers", target, "Breaker", BreakerColor, roomNum, "Breaker") end
				end

				if wantGold and n == "GoldPile" then
					local target = ResolveModelESPTarget(v)
					if target then
						local value = tonumber(v:GetAttribute("GoldValue")) or 0
						AddPartToCategory("Gold", target, GetCachedString("Gold", value, "Gold "), GoldColor, roomNum, "Gold")
					end
				end

				if wantLadder and n == "Ladder" then
					local target = ResolveModelESPTarget(v)
					if target then AddPartToCategory("Ladder", target, "Ladder", LadderColor, roomNum, "Ladder") end
				end

				if wantFuse then
					if n == "FuseObtain" then
						local target = ResolveModelESPTarget(v)
						if target then AddPartToCategory("Fuse", target, "Fuse", FuseColor, roomNum, "Fuse") end
					elseif n == "MinesGenerator" then
						local target = ResolveModelESPTarget(v)
						if target then AddPartToCategory("Fuse", target, "Generator", FuseColor, roomNum, "Generator") end
					elseif n == "MinesGateButton" then
						local target = ResolveModelESPTarget(v)
						if target then AddPartToCategory("Fuse", target, "Gate Button", FuseColor, roomNum, "Gate Button") end
					end
				end

				if wantEntity then
					local label = EntityNear[n]
					if label then
						if n ~= "Snare" or v:FindFirstChild("Hitbox") then
							AddEntityESP_Internal(v, label, EntityColor, roomNum, label)
						end
					elseif n == "DoorFake" then
						if v.Parent and v.Parent.Name == "SideroomDupe" then
							local fake = v:FindFirstChild("Door")
							if fake then AddEntityESP_Internal(fake, "Dupe", EntityColor, roomNum, "Dupe") end
						end
					elseif n == "GiggleCeiling" then
						if v:FindFirstChild("Hitbox") then
							AddEntityESP_Internal(v, "Giggle", EntityColor, roomNum, "Giggle")
						end
					elseif isCurrent then
						label = EntityCurrent[n]
						if label then
							AddEntityESP_Internal(v, label, EntityColor, roomNum, label)
						elseif EntityRoom150[n] and currentRoomNum == 150 then
							AddEntityESP_Internal(v, EntityRoom150[n], EntityColor, roomNum, EntityRoom150[n])
						end
					end
				end
			end
		end

		local function UpdateGlobalEntities()
			if not IsToggleOn("Entity") then return end
			local hasteName = ClientBypass.GetHasteEntityName()
			if hasteName and not EntityGlobal[hasteName] then
				EntityGlobal[hasteName] = "Haste"
				EntityAll[hasteName] = "Haste"
			end
			local currentRoomNum = tonumber(LocalPlayer:GetAttribute("CurrentRoom")) or 0
			for part in pairs(Cats.Entity.active) do
				if not part.Parent then
					RemovePartFromCategory("Entity", part)
				end
			end
			for _, v in ipairs(workspace:GetChildren()) do
				local n = v.Name
				local label = EntityGlobal[n]
				if label then
					if n == "Drones" then
						local spawnRoom = tonumber(v:GetAttribute("SpawnRoom"))
						if spawnRoom and (spawnRoom < currentRoomNum or spawnRoom > (currentRoomNum + 1)) then
							RemovePartFromCategory("Entity", v)
						else
							local dType = v:GetAttribute("DronesType")
							AddEntityESP_Internal(v, dType and ("Drone [" .. tostring(dType) .. "]") or "Drone", EntityColor, nil, "Drone")
						end
					elseif v:IsA("Model") or CollectionService:HasTag(v, "ScannerThreat") or CollectionService:HasTag(v, "EntityKillable") then
						AddEntityESP_Internal(v, label, EntityColor, nil, label)
					end
				else
					local nearLabel = EntityNear[n]
					if nearLabel and (v:IsA("Model") or CollectionService:HasTag(v, "ScannerThreat") or CollectionService:HasTag(v, "EntityKillable")) then
						AddEntityESP_Internal(v, nearLabel, EntityColor, currentRoomNum, nearLabel)
					end
				end
			end
			if Camera then
				for _, v in ipairs(Camera:GetChildren()) do
					local portraitLabel = GetPortraitCameraLabel(v)
					if portraitLabel then
						AddEntityESP_Internal(v, portraitLabel, EntityColor, nil, portraitLabel)
					end
				end
			end
			local liveEntities = workspace:FindFirstChild("LiveEntities")
			if liveEntities then
				for _, v in ipairs(liveEntities:GetChildren()) do
					if v:IsA("Model") and v.Name ~= "TellerEntity" then
						local label = (v.Name == "TellerRig" and "Teller") or v.Name
						AddEntityESP_Internal(v, label, EntityColor, nil, label)
					end
				end
			end
		end

		local function RefreshRoomsESP(onlyCat: string?)
			local currentRoomNum = tonumber(LocalPlayer:GetAttribute("CurrentRoom")) or 0
			if onlyCat then
				if not IsToggleOn(onlyCat) then return end
				CleanOldCategoryRooms(onlyCat, currentRoomNum)
			else
				for catKey in pairs(Cats) do
					if IsToggleOn(catKey) then
						CleanOldCategoryRooms(catKey, currentRoomNum)
					end
				end
			end

			local rooms = workspace:FindFirstChild("CurrentRooms")
			if rooms then
				local curRoom = rooms:FindFirstChild(tostring(currentRoomNum))
				local nextRoom = rooms:FindFirstChild(tostring(currentRoomNum + 1))
				ProcessSingleRoom(curRoom, currentRoomNum, currentRoomNum, onlyCat)
				ProcessSingleRoom(nextRoom, currentRoomNum + 1, currentRoomNum, onlyCat)
			end

			if (onlyCat == nil or onlyCat == "Objective") and IsToggleOn("Objective") then
				for part in pairs(Cats.Objective.active) do
					if not part.Parent then
						RemovePartFromCategory("Objective", part)
					end
				end
				local dropsFolder = workspace:FindFirstChild("Drops")
				if dropsFolder then
					for _, dropItem in ipairs(dropsFolder:GetChildren()) do
						local dropLabel, dropKey = GetObjectiveItemLabel(dropItem, true)
						if dropLabel and dropKey then
							local target = ResolveModelESPTarget(dropItem)
							if target then
								AddPartToCategory("Objective", target, GetCachedString("Objective", dropLabel), ItemsColor, nil, dropKey)
							end
						end
					end
				end
			end
		end

		local pendingAllRooms = false
		local pendingCats: { [string]: boolean } = {}
		local flushScheduled = false

		local function ScheduleESP(catKey: string?)
			if Library.Unloaded then return end
			if catKey == nil then
				pendingAllRooms = true
			else
				pendingCats[catKey] = true
			end
			if flushScheduled then return end
			flushScheduled = true
			task.defer(function()
				flushScheduled = false
				if Library.Unloaded then
					pendingAllRooms = false
					table.clear(pendingCats)
					return
				end
				if pendingAllRooms then
					pendingAllRooms = false
					table.clear(pendingCats)
					RefreshRoomsESP(nil)
					if IsToggleOn("Entity") then
						UpdateGlobalEntities()
					end
					return
				end

				local onlyGlobal = (pendingCats["EntityGlobal"] == true)
				local roomCatCount = 0
				local singleRoomCat: string? = nil
				for k in pairs(pendingCats) do
					if k ~= "EntityGlobal" then
						roomCatCount += 1
						singleRoomCat = k
					end
				end
				table.clear(pendingCats)

				if roomCatCount > 1 then
					RefreshRoomsESP(nil)
					if IsToggleOn("Entity") then
						UpdateGlobalEntities()
					end
				elseif roomCatCount == 1 and singleRoomCat then
					RefreshRoomsESP(singleRoomCat)
					if singleRoomCat == "Entity" or onlyGlobal then
						UpdateGlobalEntities()
					end
				elseif onlyGlobal then
					UpdateGlobalEntities()
				end
			end)
		end

		local function RefreshCategoryFilterAndStyles(catKey: string)
			if catKey == "Player" then
				if ESPHooks.RefreshPlayers then
					ESPHooks.RefreshPlayers()
				end
				return
			end
			local cat = Cats[catKey]
			if not cat then return end
			for part, itemKey in pairs(cat.itemKeys) do
				if not part.Parent or not IsESPItemEnabled(catKey, itemKey) then
					RemovePartFromCategory(catKey, part)
				else
					SyncPartCustomStyle(catKey, part, itemKey)
				end
			end
			if IsToggleOn(catKey) then
				ScheduleESP(catKey)
				if catKey == "Entity" then
					ScheduleESP("EntityGlobal")
				end
			end
		end

		local function BuildSortedUniqueList(raw: { string }): { string }
			local seen = {}
			local out = {}
			for _, v in ipairs(raw) do
				if type(v) == "string" and v ~= "" and not seen[v] then
					seen[v] = true
					table.insert(out, v)
				end
			end
			table.sort(out)
			return out
		end

		local ObjectiveCatalogRaw = { "Anchor", "Terminal", "Secret Laptop", "Key" }
		for _, label in pairs(Items) do
			table.insert(ObjectiveCatalogRaw, label)
		end
		local HidingCatalogRaw = {}
		for _, label in pairs(HidingPlaces) do
			table.insert(HidingCatalogRaw, label)
		end
		local EntityCatalogRaw = { "Portrait", "Mimic", "Haste" }
		for _, label in pairs(EntityAll) do
			table.insert(EntityCatalogRaw, label)
		end

		local CategoryCatalogs = {
			Door = { "Door", "Key", "Electrical Key" },
			Objective = BuildSortedUniqueList(ObjectiveCatalogRaw),
			HidingPlace = BuildSortedUniqueList(HidingCatalogRaw),
			GateLever = { "Gate Lever" },
			Books = { "Library Book" },
			Breakers = { "Breaker" },
			Gold = { "Gold" },
			Entity = BuildSortedUniqueList(EntityCatalogRaw),
			Ladder = { "Ladder" },
			Fuse = { "Fuse", "Generator", "Gate Button" },
		}

		local function CreateDualESPDropdowns(groupBox: any, cfg: {
			catKey: string,
			itemsId: string,
			stylesId: string,
			itemList: { string },
			onItemsChanged: (() -> ())?,
			onStylesChanged: (() -> ())?,
		})
			local catKey = cfg.catKey
			DisabledESPItems[catKey] = DisabledESPItems[catKey] or {}
			CategoryDefaultStyle[catKey] = CategoryDefaultStyle[catKey] or "Global"
			ItemStyleOverrides[catKey] = ItemStyleOverrides[catKey] or {}

			local useObsidianNative = (type(Library.Scheme) == "table")
			or (not groupBox.Container)
			or (typeof(Library.CreateLabel) ~= "function")
			or (typeof(Library.AddToRegistry) ~= "function")

			if useObsidianNative then
				local isSyncingObs = false
				local currentItems = table.clone(cfg.itemList)

				local function getObsSelectedMap()
					local map = {}
					for _, name in ipairs(currentItems) do
						map[name] = IsESPItemEnabled(catKey, name)
					end
					return map
				end

				local leftDD = groupBox:AddDropdown(cfg.itemsId, {
					Values = #currentItems > 0 and currentItems or { "(None)" },
					Default = getObsSelectedMap(),
					AllowNull = true,
					Multi = true,
					Searchable = true,
					MaxVisibleDropdownItems = 10,
					Text = "Filter Items",
					Callback = function(val)
						if isSyncingObs or type(val) ~= "table" then return end
						for _, name in ipairs(currentItems) do
							DisabledESPItems[catKey][name] = (val[name] ~= true) or nil
						end
						if cfg.onItemsChanged then cfg.onItemsChanged() else RefreshCategoryFilterAndStyles(catKey) end
					end,
				})

				local function buildObsStyleValues()
					local vals = {}
					for _, st in ipairs(StyleModes) do
						table.insert(vals, "[Category] " .. st.id)
					end
					for _, name in ipairs(currentItems) do
						local ov = ItemStyleOverrides[catKey][name] or "Global"
						table.insert(vals, string.format("%s [%s]", name, ov))
					end
					return vals
				end

				local rightDD = groupBox:AddDropdown(cfg.stylesId, {
					Values = buildObsStyleValues(),
					Default = 1,
					Multi = false,
					Searchable = true,
					MaxVisibleDropdownItems = 10,
					Text = "Item / Category Style",
					Callback = function(val)
						if isSyncingObs or type(val) ~= "string" then return end
						local catMode = string.match(val, "^%[Category%]%s+(.+)$")
						if catMode and StyleById[catMode] then
							CategoryDefaultStyle[catKey] = catMode
							if cfg.onStylesChanged then cfg.onStylesChanged() else SyncAllCustomStylesForCategory(catKey) end
							return
						end
						local itemName = string.match(val, "^(.-)%s+%[.-%]$")
						if itemName and itemName ~= "" then
							local curOv = ItemStyleOverrides[catKey][itemName] or "Global"
							local curIdx = (StyleById[curOv] and StyleById[curOv].index) or 1
							local nextMode = StyleModes[(curIdx % #StyleModes) + 1].id
							ItemStyleOverrides[catKey][itemName] = (nextMode ~= "Global") and nextMode or nil
							isSyncingObs = true
							pcall(function()
								Options[cfg.stylesId]:SetValues(buildObsStyleValues())
							end)
							isSyncingObs = false
							if cfg.onStylesChanged then cfg.onStylesChanged() else SyncAllCustomStylesForCategory(catKey) end
						end
					end,
				})

				leftDD.UpdateItemsList = function(newList: { string })
					currentItems = table.clone(newList)
					isSyncingObs = true
					pcall(function()
						Options[cfg.itemsId]:SetValues(#currentItems > 0 and currentItems or { "(None)" })
						Options[cfg.itemsId]:SetValue(getObsSelectedMap())
						Options[cfg.stylesId]:SetValues(buildObsStyleValues())
					end)
					isSyncingObs = false
				end
				return leftDD, rightDD
			end

			local Container = groupBox.Container
			local RowFrame = Library:Create("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, -4, 0, 20),
				ZIndex = 5,
				Parent = Container,
			})
			groupBox:AddBlank(4)
			groupBox:Resize()

			local arrowAsset = "rbxassetid://6282522798"
			if Library.ImageManager and typeof(Library.ImageManager.GetAsset) == "function" then
				local okImg, img = pcall(Library.ImageManager.GetAsset, "DropdownArrow")
				if okImg and img then arrowAsset = img end
			end

			local function makeSideDropdownBox(posX: UDim2, sizeX: UDim2, placeholder: string)
				local outer = Library:Create("Frame", {
					BackgroundColor3 = Color3.new(0, 0, 0),
					BorderColor3 = Color3.new(0, 0, 0),
					Position = posX,
					Size = sizeX,
					ZIndex = 5,
					Parent = RowFrame,
				})
				Library:AddToRegistry(outer, { BorderColor3 = "Black" })
				Library:OnHighlight(outer, outer, { BorderColor3 = "AccentColor" }, { BorderColor3 = "Black" })

				local inner = Library:Create("Frame", {
					BackgroundColor3 = Library.MainColor,
					BorderColor3 = Library.OutlineColor,
					BorderMode = Enum.BorderMode.Inset,
					Size = UDim2.fromScale(1, 1),
					ZIndex = 6,
					Parent = outer,
				})
				Library:AddToRegistry(inner, { BackgroundColor3 = "MainColor", BorderColor3 = "OutlineColor" })
				Library:Create("UIGradient", {
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
						ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212)),
					}),
					Rotation = 90,
					Parent = inner,
				})

				local leftZone = Library:Create("Frame", {
					BackgroundTransparency = 1,
					ClipsDescendants = true,
					Size = UDim2.new(1, -18, 1, 0),
					ZIndex = 7,
					Parent = inner,
				})
				local disp = Library:CreateLabel({
					Position = UDim2.fromOffset(4, 0),
					Size = UDim2.new(1, -6, 1, 0),
					TextSize = 13,
					Text = "--",
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					ZIndex = 7,
					Parent = leftZone,
				})
				local hit = Library:Create("TextButton", {
					BackgroundTransparency = 1,
					AutoButtonColor = false,
					Text = "",
					Size = UDim2.fromScale(1, 1),
					ZIndex = 8,
					Parent = leftZone,
				})
				local search = Library:Create("TextBox", {
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(4, 0),
					Size = UDim2.new(1, -6, 1, 0),
					Font = Library.Font,
					PlaceholderColor3 = Color3.fromRGB(165, 165, 165),
					PlaceholderText = placeholder,
					Text = "",
					ClearTextOnFocus = false,
					TextColor3 = Library.FontColor,
					TextSize = 13,
					TextStrokeTransparency = 0,
					TextXAlignment = Enum.TextXAlignment.Left,
					Visible = false,
					ZIndex = 9,
					Parent = leftZone,
				})
				Library:ApplyTextStroke(search)
				Library:AddToRegistry(search, { TextColor3 = "FontColor" })

				local arrowBtn = Library:Create("TextButton", {
					BackgroundTransparency = 1,
					AutoButtonColor = false,
					Text = "",
					Position = UDim2.new(1, -18, 0, 0),
					Size = UDim2.new(0, 18, 1, 0),
					ZIndex = 8,
					Parent = inner,
				})
				local sep = Library:Create("Frame", {
					BackgroundColor3 = Library.OutlineColor,
					BorderSizePixel = 0,
					Position = UDim2.new(0, 0, 0, 2),
					Size = UDim2.new(0, 1, 1, -4),
					ZIndex = 8,
					Parent = arrowBtn,
				})
				Library:AddToRegistry(sep, { BackgroundColor3 = "OutlineColor" })
				local arrowImg = Library:Create("ImageLabel", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundTransparency = 1,
					Position = UDim2.new(0.5, 0, 0.5, 0),
					Size = UDim2.new(0, 10, 0, 10),
					Image = arrowAsset,
					ZIndex = 8,
					Parent = arrowBtn,
				})

				local listOuter = Library:Create("Frame", {
					BackgroundColor3 = Color3.new(0, 0, 0),
					BorderColor3 = Color3.new(0, 0, 0),
					ZIndex = 30,
					Visible = false,
					Parent = Library.ScreenGui,
				})
				Library:AddToRegistry(listOuter, { BorderColor3 = "Black" })
				table.insert(ESPPopupRoots, listOuter)

				local listInner = Library:Create("Frame", {
					BackgroundColor3 = Library.MainColor,
					BorderColor3 = Library.OutlineColor,
					BorderMode = Enum.BorderMode.Inset,
					Size = UDim2.fromScale(1, 1),
					ZIndex = 31,
					Parent = listOuter,
				})
				Library:AddToRegistry(listInner, { BackgroundColor3 = "MainColor", BorderColor3 = "OutlineColor" })

				return {
					outer = outer,
					disp = disp,
					hit = hit,
					search = search,
					arrowBtn = arrowBtn,
					arrowImg = arrowImg,
					listOuter = listOuter,
					listInner = listInner,
				}
			end

			local function positionPopup(ui: any, minWidth: number, totalHeight: number)
				local vp = Camera and Camera.ViewportSize or Vector2.new(1920, 1080)
				local absPos = ui.outer.AbsolutePosition
				local absSize = ui.outer.AbsoluteSize
				local w = math.max(absSize.X, minWidth)
				local x = math.clamp(absPos.X, 4, math.max(4, vp.X - w - 4))
				local y = absPos.Y + absSize.Y + 1
				if (y + totalHeight) > (vp.Y - 4) and (absPos.Y - totalHeight - 1) >= 4 then
					y = absPos.Y - totalHeight - 1
				end
				ui.listOuter.Position = UDim2.fromOffset(x, y)
				ui.listOuter.Size = UDim2.fromOffset(w, totalHeight)
			end

			local leftUI = makeSideDropdownBox(UDim2.fromOffset(0, 0), UDim2.new(0.5, -2, 1, 0), "Search items...")
			local leftHeader = Library:Create("Frame", {
				BackgroundColor3 = Library.BackgroundColor,
				BorderColor3 = Library.OutlineColor,
				BorderSizePixel = 1,
				Position = UDim2.fromOffset(0, 0),
				Size = UDim2.new(1, 0, 0, 22),
				ZIndex = 32,
				Parent = leftUI.listInner,
			})
			Library:AddToRegistry(leftHeader, { BackgroundColor3 = "BackgroundColor", BorderColor3 = "OutlineColor" })

			local btnAll = Library:Create("TextButton", {
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(4, 0),
				Size = UDim2.new(0.5, -6, 1, 0),
				Font = Library.Font,
				Text = "[All]",
				TextColor3 = Library.FontColor,
				TextSize = 13,
				TextStrokeTransparency = 0,
				ZIndex = 33,
				Parent = leftHeader,
			})
			Library:ApplyTextStroke(btnAll)
			Library:AddToRegistry(btnAll, { TextColor3 = "FontColor" })

			local btnNone = Library:Create("TextButton", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0.5, 2, 0, 0),
				Size = UDim2.new(0.5, -6, 1, 0),
				Font = Library.Font,
				Text = "[None]",
				TextColor3 = Library.FontColor,
				TextSize = 13,
				TextStrokeTransparency = 0,
				ZIndex = 33,
				Parent = leftHeader,
			})
			Library:ApplyTextStroke(btnNone)
			Library:AddToRegistry(btnNone, { TextColor3 = "FontColor" })

			local leftScroll = Library:Create("ScrollingFrame", {
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(0, 22),
				Size = UDim2.new(1, 0, 1, -22),
				CanvasSize = UDim2.fromOffset(0, 0),
				ScrollBarThickness = 3,
				ScrollBarImageColor3 = Library.AccentColor,
				TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
				BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
				ZIndex = 32,
				Parent = leftUI.listInner,
			})
			Library:AddToRegistry(leftScroll, { ScrollBarImageColor3 = "AccentColor" })
			Library:Create("UIListLayout", {
				FillDirection = Enum.FillDirection.Vertical,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Parent = leftScroll,
			})

			local leftNoMatch = Library:Create("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 20),
				LayoutOrder = 999999,
				Visible = false,
				ZIndex = 33,
				Parent = leftScroll,
			})
			Library:CreateLabel({
				Position = UDim2.fromOffset(6, 0),
				Size = UDim2.new(1, -10, 1, 0),
				TextSize = 13,
				Text = "No matching items",
				TextColor3 = Color3.fromRGB(160, 160, 160),
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 33,
				Parent = leftNoMatch,
			})

			local leftRows = {}
			local leftItems = table.clone(cfg.itemList)
			local leftOpen = false
			local leftVisCount = 0

			local LeftObj: { [string]: any } = {
				Values = leftItems,
				Value = {},
				Multi = true,
				Type = "Dropdown",
				Callback = function() end,
				Changed = nil,
			}

			local function updateLeftLayout()
				local rowsToShow = math.max(1, math.min(leftVisCount == 0 and 1 or leftVisCount, 9))
				local h = 24 + rowsToShow * 20
				leftScroll.CanvasSize = UDim2.fromOffset(0, math.max(1, leftVisCount) * 20 + 2)
				positionPopup(leftUI, 185, h)
			end

			local function applyLeftFilter()
				local q = string.lower(leftUI.search.Text or "")
				local vis = 0
				for _, row in ipairs(leftRows) do
					local ok = (q == "") or (string.find(row.lower, q, 1, true) ~= nil)
					row.frame.Visible = ok
					if ok then vis += 1 end
				end
				leftNoMatch.Visible = (vis == 0)
				leftVisCount = vis
				leftScroll.CanvasPosition = Vector2.zero
				updateLeftLayout()
			end

			local function updateLeftVisuals()
				local enabledCount = 0
				local totalCount = #leftItems
				local map = {}
				for _, row in ipairs(leftRows) do
					local on = IsESPItemEnabled(catKey, row.name)
					row.selected = on
					map[row.name] = on
					if on then enabledCount += 1 end
					local cKey = on and "AccentColor" or "FontColor"
					row.check.Text = on and "[x]" or "[ ]"
					row.check.TextColor3 = Library[cKey]
					row.label.TextColor3 = Library[cKey]
					if Library.RegistryMap then
						if Library.RegistryMap[row.check] then Library.RegistryMap[row.check].Properties.TextColor3 = cKey end
						if Library.RegistryMap[row.label] then Library.RegistryMap[row.label].Properties.TextColor3 = cKey end
					end
				end
				LeftObj.Value = map
				if totalCount == 0 then
					leftUI.disp.Text = "Items: --"
				elseif enabledCount == totalCount then
					leftUI.disp.Text = "Items: All"
				elseif enabledCount == 0 then
					leftUI.disp.Text = "Items: None"
				else
					leftUI.disp.Text = string.format("Items: %d/%d", enabledCount, totalCount)
				end
			end

			local function rebuildLeftRows()
				for _, row in ipairs(leftRows) do
					if row.frame and row.frame.Parent then row.frame:Destroy() end
				end
				table.clear(leftRows)
				for idx, itemName in ipairs(leftItems) do
					local rf = Library:Create("Frame", {
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 0, 20),
						LayoutOrder = idx,
						ZIndex = 33,
						Parent = leftScroll,
					})
					local chk = Library:CreateLabel({
						Position = UDim2.fromOffset(4, 0),
						Size = UDim2.new(0, 22, 1, 0),
						TextSize = 13,
						Text = "[x]",
						TextXAlignment = Enum.TextXAlignment.Left,
						ZIndex = 33,
						Parent = rf,
					})
					local lbl = Library:CreateLabel({
						Position = UDim2.fromOffset(26, 0),
						Size = UDim2.new(1, -28, 1, 0),
						TextSize = 13,
						Text = itemName,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextTruncate = Enum.TextTruncate.AtEnd,
						ZIndex = 33,
						Parent = rf,
					})
					local btn = Library:Create("TextButton", {
						BackgroundTransparency = 1,
						AutoButtonColor = false,
						Text = "",
						Size = UDim2.fromScale(1, 1),
						ZIndex = 34,
						Parent = rf,
					})
					local entry = {
						name = itemName,
						lower = string.lower(itemName),
						frame = rf,
						check = chk,
						label = lbl,
						selected = true,
					}
					btn.MouseEnter:Connect(function() lbl.TextColor3 = Library.AccentColor end)
					btn.MouseLeave:Connect(function() lbl.TextColor3 = entry.selected and Library.AccentColor or Library.FontColor end)
					btn.MouseButton1Click:Connect(function()
						local nextOn = not IsESPItemEnabled(catKey, itemName)
						DisabledESPItems[catKey][itemName] = (not nextOn) and true or nil
						updateLeftVisuals()
						if cfg.onItemsChanged then cfg.onItemsChanged() else RefreshCategoryFilterAndStyles(catKey) end
						Library:SafeCallback(LeftObj.Callback, LeftObj.Value)
						Library:SafeCallback(LeftObj.Changed, LeftObj.Value)
					end)
					table.insert(leftRows, entry)
				end
				updateLeftVisuals()
				applyLeftFilter()
			end

			local function closeLeft()
				if not leftOpen then return end
				leftOpen = false
				OpenESPPopupClosers[closeLeft] = nil
				leftUI.listOuter.Visible = false
				if Library.OpenedFrames then Library.OpenedFrames[leftUI.listOuter] = nil end
				leftUI.arrowImg.Rotation = 0
				if leftUI.search:IsFocused() then leftUI.search:ReleaseFocus() end
				leftUI.search.Visible = false
				if leftUI.search.Text ~= "" then
					leftUI.search.Text = ""
					applyLeftFilter()
				end
				leftUI.disp.Visible = true
			end

			local function openLeft()
				CloseAllESPPopups(closeLeft)
				if leftOpen then return end
				leftOpen = true
				OpenESPPopupClosers[closeLeft] = true
				applyLeftFilter()
				leftUI.listOuter.Visible = true
				if Library.OpenedFrames then Library.OpenedFrames[leftUI.listOuter] = true end
				leftUI.arrowImg.Rotation = 180
			end

			btnAll.MouseEnter:Connect(function() btnAll.TextColor3 = Library.AccentColor end)
			btnAll.MouseLeave:Connect(function() btnAll.TextColor3 = Library.FontColor end)
			btnAll.MouseButton1Click:Connect(function()
				table.clear(DisabledESPItems[catKey])
				updateLeftVisuals()
				if cfg.onItemsChanged then cfg.onItemsChanged() else RefreshCategoryFilterAndStyles(catKey) end
				Library:SafeCallback(LeftObj.Callback, LeftObj.Value)
				Library:SafeCallback(LeftObj.Changed, LeftObj.Value)
			end)

			btnNone.MouseEnter:Connect(function() btnNone.TextColor3 = Library.AccentColor end)
			btnNone.MouseLeave:Connect(function() btnNone.TextColor3 = Library.FontColor end)
			btnNone.MouseButton1Click:Connect(function()
				for _, itemName in ipairs(leftItems) do
					DisabledESPItems[catKey][itemName] = true
				end
				updateLeftVisuals()
				if cfg.onItemsChanged then cfg.onItemsChanged() else RefreshCategoryFilterAndStyles(catKey) end
				Library:SafeCallback(LeftObj.Callback, LeftObj.Value)
				Library:SafeCallback(LeftObj.Changed, LeftObj.Value)
			end)

			leftUI.arrowBtn.MouseButton1Click:Connect(function()
				if leftOpen then closeLeft() else openLeft() end
			end)
			leftUI.hit.MouseButton1Click:Connect(function()
				if not leftOpen then openLeft() return end
				leftUI.disp.Visible = false
				leftUI.search.Visible = true
				leftUI.search:CaptureFocus()
			end)
			leftUI.search:GetPropertyChangedSignal("Text"):Connect(function()
				if leftOpen then applyLeftFilter() end
			end)
			leftUI.search.FocusLost:Connect(function()
				if leftOpen and (leftUI.search.Text == nil or leftUI.search.Text == "") then
					leftUI.search.Visible = false
					leftUI.disp.Visible = true
				end
			end)

			function LeftObj:Display() updateLeftVisuals() end
			function LeftObj:SetValues(vals)
				if type(vals) == "table" then
					leftItems = table.clone(vals)
					LeftObj.Values = leftItems
					rebuildLeftRows()
				end
			end
			function LeftObj:SetValue(val)
				if type(val) ~= "table" then return end
				table.clear(DisabledESPItems[catKey])
				for k, v in pairs(val) do
					if v == false then
						DisabledESPItems[catKey][k] = true
					end
				end
				updateLeftVisuals()
				if cfg.onItemsChanged then cfg.onItemsChanged() else RefreshCategoryFilterAndStyles(catKey) end
				Library:SafeCallback(LeftObj.Callback, LeftObj.Value)
				Library:SafeCallback(LeftObj.Changed, LeftObj.Value)
			end
			function LeftObj:GetActiveValues()
				local out = {}
				for k, v in pairs(LeftObj.Value) do
					if v then table.insert(out, k) end
				end
				return out
			end
			function LeftObj:OnChanged(fn)
				LeftObj.Changed = fn
				if type(fn) == "function" then fn(LeftObj.Value) end
			end

			local rightUI = makeSideDropdownBox(UDim2.new(0.5, 2, 0, 0), UDim2.new(0.5, -2, 1, 0), "Search item/style...")
			local rightHeader = Library:Create("Frame", {
				BackgroundColor3 = Library.BackgroundColor,
				BorderColor3 = Library.OutlineColor,
				BorderSizePixel = 1,
				Position = UDim2.fromOffset(0, 0),
				Size = UDim2.new(1, 0, 0, 54),
				ZIndex = 32,
				Parent = rightUI.listInner,
			})
			Library:AddToRegistry(rightHeader, { BackgroundColor3 = "BackgroundColor", BorderColor3 = "OutlineColor" })

			local brushInfoLbl = Library:CreateLabel({
				Position = UDim2.fromOffset(5, 2),
				Size = UDim2.new(1, -10, 0, 14),
				TextSize = 12,
				Text = "Brush: HL+Text | Cat: Global",
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				ZIndex = 33,
				Parent = rightHeader,
			})

			local activeBrush = "Highlight/Text"
			local pillButtons = {}
			for idx, st in ipairs(StyleModes) do
				local colIdx = (idx - 1) % 4
				local rowIdx = math.floor((idx - 1) / 4)
				local pBtn = Library:Create("TextButton", {
					BackgroundColor3 = Library.MainColor,
					BorderColor3 = Library.OutlineColor,
					BorderSizePixel = 1,
					Position = UDim2.new(colIdx * 0.25, 3, 0, 17 + rowIdx * 18),
					Size = UDim2.new(0.25, -6, 0, 16),
					Font = Library.Font,
					Text = st.short,
					TextColor3 = Library.FontColor,
					TextSize = 11,
					TextStrokeTransparency = 0,
					ZIndex = 33,
					Parent = rightHeader,
				})
				Library:ApplyTextStroke(pBtn)
				Library:AddToRegistry(pBtn, { BackgroundColor3 = "MainColor", BorderColor3 = "OutlineColor", TextColor3 = "FontColor" })
				table.insert(pillButtons, { btn = pBtn, mode = st })
			end

			local rightScroll = Library:Create("ScrollingFrame", {
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(0, 54),
				Size = UDim2.new(1, 0, 1, -54),
				CanvasSize = UDim2.fromOffset(0, 0),
				ScrollBarThickness = 3,
				ScrollBarImageColor3 = Library.AccentColor,
				TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
				BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
				ZIndex = 32,
				Parent = rightUI.listInner,
			})
			Library:AddToRegistry(rightScroll, { ScrollBarImageColor3 = "AccentColor" })
			Library:Create("UIListLayout", {
				FillDirection = Enum.FillDirection.Vertical,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Parent = rightScroll,
			})

			local rightNoMatch = Library:Create("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 20),
				LayoutOrder = 999999,
				Visible = false,
				ZIndex = 33,
				Parent = rightScroll,
			})
			Library:CreateLabel({
				Position = UDim2.fromOffset(6, 0),
				Size = UDim2.new(1, -10, 1, 0),
				TextSize = 13,
				Text = "No matching item or mode",
				TextColor3 = Color3.fromRGB(160, 160, 160),
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 33,
				Parent = rightNoMatch,
			})

			local rightItems = table.clone(cfg.itemList)
			local rightQuickRows = {}
			local rightItemRows = {}
			local rightOpen = false
			local rightVisCount = 0

			local RightObj: { [string]: any } = {
				Values = rightItems,
				Value = {},
				Multi = true,
				Type = "Dropdown",
				Callback = function() end,
				Changed = nil,
			}

			local function updateRightLayout()
				local rowsToShow = math.max(1, math.min(rightVisCount == 0 and 1 or rightVisCount, 8))
				local h = 56 + rowsToShow * 20
				rightScroll.CanvasSize = UDim2.fromOffset(0, math.max(1, rightVisCount) * 20 + 2)
				positionPopup(rightUI, 226, h)
			end

			local function syncRightValueTable()
				local out = {}
				local catSt = CategoryDefaultStyle[catKey] or "Global"
				if catSt ~= "Global" then
					out["__Category__"] = catSt
				end
				for itemName, modeId in pairs(ItemStyleOverrides[catKey]) do
					if modeId and modeId ~= "Global" then
						out[itemName] = modeId
					end
				end
				RightObj.Value = out
			end

			local function updateRightVisuals()
				local catSt = CategoryDefaultStyle[catKey] or "Global"
				local brushInfo = StyleById[activeBrush] or StyleModes[2]
				local catInfo = StyleById[catSt] or StyleModes[1]
				brushInfoLbl.Text = string.format("Brush: %s | Cat: %s", brushInfo.id, catInfo.short)

				for _, p in ipairs(pillButtons) do
					local isSel = (p.mode.id == activeBrush)
					local tcKey = isSel and "AccentColor" or "FontColor"
					local bcKey = isSel and "AccentColor" or "OutlineColor"
					p.btn.TextColor3 = Library[tcKey]
					p.btn.BorderColor3 = Library[bcKey]
					if Library.RegistryMap and Library.RegistryMap[p.btn] then
						Library.RegistryMap[p.btn].Properties.TextColor3 = tcKey
						Library.RegistryMap[p.btn].Properties.BorderColor3 = bcKey
					end
				end

				local customCount = 0
				for _, row in ipairs(rightItemRows) do
					local ov = ItemStyleOverrides[catKey][row.name]
					local isCustom = (ov ~= nil and ov ~= "Global")
					if isCustom then customCount += 1 end
					local st = StyleById[isCustom and ov or "Global"] or StyleModes[1]
					row.badge.Text = "[" .. st.short .. "]"
					row.isCustom = isCustom
					local cKey = isCustom and "AccentColor" or "FontColor"
					row.label.TextColor3 = Library[cKey]
					row.badge.TextColor3 = Library[cKey]
					if Library.RegistryMap then
						if Library.RegistryMap[row.label] then Library.RegistryMap[row.label].Properties.TextColor3 = cKey end
						if Library.RegistryMap[row.badge] then Library.RegistryMap[row.badge].Properties.TextColor3 = cKey end
					end
				end

				for _, q in ipairs(rightQuickRows) do
					if q.kind == "applyCat" then
						q.label.Text = string.format("Apply [%s] to Category", brushInfo.short)
					elseif q.kind == "resetAll" then
						q.badge.Text = string.format("(%d)", customCount)
					elseif q.kind == "mode" and q.mode then
						local on = (catSt == q.mode.id)
						local cKey = on and "AccentColor" or "FontColor"
						q.label.TextColor3 = Library[cKey]
						q.badge.TextColor3 = Library[cKey]
						if Library.RegistryMap then
							if Library.RegistryMap[q.label] then Library.RegistryMap[q.label].Properties.TextColor3 = cKey end
							if Library.RegistryMap[q.badge] then Library.RegistryMap[q.badge].Properties.TextColor3 = cKey end
						end
					end
				end

				syncRightValueTable()
				if customCount > 0 then
					rightUI.disp.Text = string.format("Style: %s (%d)", catInfo.short, customCount)
				else
					rightUI.disp.Text = "Style: " .. catInfo.short
				end
			end

			local function applyRightFilter()
				local q = string.lower(rightUI.search.Text or "")
				local vis = 0
				for _, qRow in ipairs(rightQuickRows) do
					local ok = false
					if q == "" then
						ok = (qRow.kind == "applyCat" or qRow.kind == "resetAll")
					else
						ok = (string.find(qRow.lower, q, 1, true) ~= nil)
					end
					qRow.frame.Visible = ok
					if ok then vis += 1 end
				end
				for _, row in ipairs(rightItemRows) do
					local ov = ItemStyleOverrides[catKey][row.name] or "Global"
					local ok = (q == "")
					or (string.find(row.lower, q, 1, true) ~= nil)
					or (string.find(string.lower(ov), q, 1, true) ~= nil)
					row.frame.Visible = ok
					if ok then vis += 1 end
				end
				rightNoMatch.Visible = (vis == 0)
				rightVisCount = vis
				rightScroll.CanvasPosition = Vector2.zero
				updateRightLayout()
			end

			local function commitRightChange()
				updateRightVisuals()
				if cfg.onStylesChanged then cfg.onStylesChanged() else SyncAllCustomStylesForCategory(catKey) end
				Library:SafeCallback(RightObj.Callback, RightObj.Value)
				Library:SafeCallback(RightObj.Changed, RightObj.Value)
			end

			for _, p in ipairs(pillButtons) do
				p.btn.MouseButton1Click:Connect(function()
					activeBrush = p.mode.id
					updateRightVisuals()
				end)
			end

			local function addQuickRow(order: number, kind: string, text: string, badgeTxt: string, modeObj: any, onClick: () -> ())
				local rf = Library:Create("Frame", {
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, 20),
					LayoutOrder = order,
					ZIndex = 33,
					Parent = rightScroll,
				})
				local lbl = Library:CreateLabel({
					Position = UDim2.fromOffset(5, 0),
					Size = UDim2.new(1, -56, 1, 0),
					TextSize = 13,
					Text = text,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					ZIndex = 33,
					Parent = rf,
				})
				local badge = Library:CreateLabel({
					Position = UDim2.new(1, -50, 0, 0),
					Size = UDim2.new(0, 46, 1, 0),
					TextSize = 12,
					Text = badgeTxt,
					TextXAlignment = Enum.TextXAlignment.Right,
					ZIndex = 33,
					Parent = rf,
				})
				local btn = Library:Create("TextButton", {
					BackgroundTransparency = 1,
					AutoButtonColor = false,
					Text = "",
					Size = UDim2.fromScale(1, 1),
					ZIndex = 34,
					Parent = rf,
				})
				btn.MouseEnter:Connect(function() lbl.TextColor3 = Library.AccentColor end)
				btn.MouseLeave:Connect(function() updateRightVisuals() end)
				btn.MouseButton1Click:Connect(onClick)
				table.insert(rightQuickRows, {
					kind = kind,
					mode = modeObj,
					frame = rf,
					label = lbl,
					badge = badge,
					lower = string.lower(text .. " " .. (modeObj and (modeObj.id .. " " .. modeObj.short) or "category all reset")),
				})
			end

			addQuickRow(1, "applyCat", "Apply [H+T] to Category", "[ALL]", nil, function()
				CategoryDefaultStyle[catKey] = activeBrush
				commitRightChange()
			end)
			addQuickRow(2, "resetAll", "Reset Category & Items", "(0)", nil, function()
				CategoryDefaultStyle[catKey] = "Global"
				table.clear(ItemStyleOverrides[catKey])
				commitRightChange()
			end)
			for idx, st in ipairs(StyleModes) do
				addQuickRow(10 + idx, "mode", "[Category] " .. st.id, "[" .. st.short .. "]", st, function()
					CategoryDefaultStyle[catKey] = st.id
					activeBrush = st.id
					commitRightChange()
				end)
			end

			local function rebuildRightRows()
				for _, row in ipairs(rightItemRows) do
					if row.frame and row.frame.Parent then row.frame:Destroy() end
				end
				table.clear(rightItemRows)
				for idx, itemName in ipairs(rightItems) do
					local rf = Library:Create("Frame", {
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 0, 20),
						LayoutOrder = 100 + idx,
						ZIndex = 33,
						Parent = rightScroll,
					})
					local lbl = Library:CreateLabel({
						Position = UDim2.fromOffset(5, 0),
						Size = UDim2.new(1, -56, 1, 0),
						TextSize = 13,
						Text = itemName,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextTruncate = Enum.TextTruncate.AtEnd,
						ZIndex = 33,
						Parent = rf,
					})
					local badge = Library:CreateLabel({
						Position = UDim2.new(1, -52, 0, 0),
						Size = UDim2.new(0, 48, 1, 0),
						TextSize = 12,
						Text = "[GLB]",
						TextXAlignment = Enum.TextXAlignment.Right,
						ZIndex = 33,
						Parent = rf,
					})
					local btn = Library:Create("TextButton", {
						BackgroundTransparency = 1,
						AutoButtonColor = false,
						Text = "",
						Size = UDim2.fromScale(1, 1),
						ZIndex = 34,
						Parent = rf,
					})
					local entry = {
						name = itemName,
						lower = string.lower(itemName),
						frame = rf,
						label = lbl,
						badge = badge,
						isCustom = false,
					}
					btn.MouseEnter:Connect(function() lbl.TextColor3 = Library.AccentColor end)
					btn.MouseLeave:Connect(function()
						lbl.TextColor3 = entry.isCustom and Library.AccentColor or Library.FontColor
					end)
					btn.MouseButton1Click:Connect(function()
						local curOv = ItemStyleOverrides[catKey][itemName] or "Global"
						if activeBrush == "Global" and curOv == "Global" then
							ItemStyleOverrides[catKey][itemName] = "Highlight/Text"
						elseif curOv == activeBrush then
							ItemStyleOverrides[catKey][itemName] = nil
						else
							ItemStyleOverrides[catKey][itemName] = (activeBrush ~= "Global") and activeBrush or nil
						end
						commitRightChange()
					end)
					btn.MouseButton2Click:Connect(function()
						local curOv = ItemStyleOverrides[catKey][itemName] or "Global"
						local curIdx = (StyleById[curOv] and StyleById[curOv].index) or 1
						local nextMode = StyleModes[(curIdx % #StyleModes) + 1].id
						ItemStyleOverrides[catKey][itemName] = (nextMode ~= "Global") and nextMode or nil
						commitRightChange()
					end)
					table.insert(rightItemRows, entry)
				end
				updateRightVisuals()
				applyRightFilter()
			end

			local function closeRight()
				if not rightOpen then return end
				rightOpen = false
				OpenESPPopupClosers[closeRight] = nil
				rightUI.listOuter.Visible = false
				if Library.OpenedFrames then Library.OpenedFrames[rightUI.listOuter] = nil end
				rightUI.arrowImg.Rotation = 0
				if rightUI.search:IsFocused() then rightUI.search:ReleaseFocus() end
				rightUI.search.Visible = false
				if rightUI.search.Text ~= "" then
					rightUI.search.Text = ""
					applyRightFilter()
				end
				rightUI.disp.Visible = true
			end

			local function openRight()
				CloseAllESPPopups(closeRight)
				if rightOpen then return end
				rightOpen = true
				OpenESPPopupClosers[closeRight] = true
				updateRightVisuals()
				applyRightFilter()
				rightUI.listOuter.Visible = true
				if Library.OpenedFrames then Library.OpenedFrames[rightUI.listOuter] = true end
				rightUI.arrowImg.Rotation = 180
			end

			rightUI.arrowBtn.MouseButton1Click:Connect(function()
				if rightOpen then closeRight() else openRight() end
			end)
			rightUI.hit.MouseButton1Click:Connect(function()
				if not rightOpen then openRight() return end
				rightUI.disp.Visible = false
				rightUI.search.Visible = true
				rightUI.search:CaptureFocus()
			end)
			rightUI.search:GetPropertyChangedSignal("Text"):Connect(function()
				if rightOpen then applyRightFilter() end
			end)
			rightUI.search.FocusLost:Connect(function()
				if rightOpen and (rightUI.search.Text == nil or rightUI.search.Text == "") then
					rightUI.search.Visible = false
					rightUI.disp.Visible = true
				end
			end)

			function RightObj:Display() updateRightVisuals() end
			function RightObj:SetValues(vals)
				if type(vals) == "table" then
					rightItems = table.clone(vals)
					RightObj.Values = rightItems
					rebuildRightRows()
				end
			end
			function RightObj:SetValue(val)
				if type(val) ~= "table" then return end
				CategoryDefaultStyle[catKey] = "Global"
				table.clear(ItemStyleOverrides[catKey])
				for k, v in pairs(val) do
					if type(v) == "string" and StyleById[v] then
						if k == "__Category__" then
							CategoryDefaultStyle[catKey] = v
						elseif v ~= "Global" then
							ItemStyleOverrides[catKey][k] = v
						end
					end
				end
				updateRightVisuals()
				if cfg.onStylesChanged then cfg.onStylesChanged() else SyncAllCustomStylesForCategory(catKey) end
				Library:SafeCallback(RightObj.Callback, RightObj.Value)
				Library:SafeCallback(RightObj.Changed, RightObj.Value)
			end
			function RightObj:GetActiveValues()
				return RightObj.Value
			end
			function RightObj:OnChanged(fn)
				RightObj.Changed = fn
				if type(fn) == "function" then fn(RightObj.Value) end
			end

			table.insert(Connections, leftUI.outer:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
				if leftOpen then updateLeftLayout() end
			end))
			table.insert(Connections, rightUI.outer:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
				if rightOpen then updateRightLayout() end
			end))

			local holder = Window and Window.Holder
			if holder then
				table.insert(Connections, holder:GetPropertyChangedSignal("Visible"):Connect(function()
					if not holder.Visible then
						closeLeft()
						closeRight()
					end
				end))
			end

			table.insert(Connections, UserInputService.InputBegan:Connect(function(input)
				if not leftOpen and not rightOpen then return end
				if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
					return
				end
				local p = input.Position
				local function isOver(frame: GuiObject): boolean
					local ap, as = frame.AbsolutePosition, frame.AbsoluteSize
					return p.X >= ap.X and p.X <= ap.X + as.X and p.Y >= ap.Y and p.Y <= ap.Y + as.Y
				end
				if leftOpen and not isOver(leftUI.outer) and not isOver(leftUI.listOuter) then
					closeLeft()
				end
				if rightOpen and not isOver(rightUI.outer) and not isOver(rightUI.listOuter) then
					closeRight()
				end
			end))

			function LeftObj:CloseDropdown()
				closeLeft()
			end

			function LeftObj:OpenDropdown()
				openLeft()
			end

			function LeftObj:SetVisible(visibility: boolean)
				RowFrame.Visible = visibility
				if not visibility then
					closeLeft()
				end
			end

			function RightObj:CloseDropdown()
				closeRight()
			end

			function RightObj:OpenDropdown()
				openRight()
			end

			function RightObj:SetVisible(visibility: boolean)
				RowFrame.Visible = visibility
				if not visibility then
					closeRight()
				end
			end

			LeftObj.UpdateItemsList = function(newList: { string })
				LeftObj:SetValues(newList)
				RightObj:SetValues(newList)
			end

			Options[cfg.itemsId] = LeftObj
			Options[cfg.stylesId] = RightObj
			rebuildLeftRows()
			rebuildRightRows()
			return LeftObj, RightObj
		end

		local NotifiedEntities = setmetatable({}, { __mode = "k" })
		local NotifyNames = {
			["RushMoving"] = "Rush",
			["AmbushMoving"] = "Ambush",
			["A60"] = "A-60",
			["A120"] = "A-120",
			["GlitchRush"] = "Glitch Rush",
			["GlitchAmbush"] = "Glitch Ambush",
			["Eyes"] = "Eyes",
			["Lookman"] = "Eyes",
			["BackdoorRush"] = "Blitz",
			["BackdoorLookman"] = "Lookman",
			["Dread"] = "Dread",
			["JeffTheKiller"] = "Jeff",
		}
		local NotifyOptionKey = {
			["RushMoving"] = "Rush",
			["AmbushMoving"] = "Ambush",
			["A60"] = "A-60",
			["A120"] = "A-120",
			["GlitchRush"] = "GlitchRush",
			["GlitchAmbush"] = "GlitchAmbush",
			["Eyes"] = "Eyes",
			["Lookman"] = "Eyes",
			["BackdoorRush"] = "Blitz",
			["BackdoorLookman"] = "Lookman",
			["Dread"] = "Dread",
			["JeffTheKiller"] = "Jeff",
		}

		local function CheckAndNotifyEntity(entity: Instance?)
			if not entity or NotifiedEntities[entity] then return end
			if not IsToggleOn("NotifySpawn") then return end
			local hasteName = ClientBypass.GetHasteEntityName()
			if hasteName and not NotifyOptionKey[hasteName] then
				NotifyNames[hasteName] = "Haste"
				NotifyOptionKey[hasteName] = "Haste"
			end
			local key = NotifyOptionKey[entity.Name]
			if not key then return end
			local selected = Options.Notify and Options.Notify.Value
			if type(selected) ~= "table" or not selected[key] then return end
			NotifiedEntities[entity] = true
			local con: RBXScriptConnection? = nil
			con = entity.AncestryChanged:Connect(function(_, parent)
				if not parent then
					NotifiedEntities[entity] = nil
					if con then
						NotifyConns[con] = nil
						con:Disconnect()
						con = nil
					end
				end
			end)
			if con then
				NotifyConns[con] = true
			end
			Notify(NotifyNames[entity.Name] .. " has Spawned", 5)
		end

		local function ScanNotifyEntities()
			if not IsToggleOn("NotifySpawn") then return end
			local hasteName = ClientBypass.GetHasteEntityName()
			if hasteName and not NotifyOptionKey[hasteName] then
				NotifyNames[hasteName] = "Haste"
				NotifyOptionKey[hasteName] = "Haste"
			end
			for _, v in ipairs(workspace:GetChildren()) do
				if NotifyOptionKey[v.Name] then
					CheckAndNotifyEntity(v)
				end
			end
		end

		local function ClearAllESP()
			CloseAllESPPopups(nil)
			for _, root in ipairs(ESPPopupRoots) do
				if root and root.Parent then
					root:Destroy()
				end
			end
			table.clear(ESPPopupRoots)
			table.clear(OpenESPPopupClosers)
			table.clear(ActiveCustomESP)
			for catKey in pairs(Cats) do
				ClearCategory(catKey)
			end
			for con in pairs(NotifyConns) do
				pcall(function() con:Disconnect() end)
			end
			table.clear(NotifyConns)
			table.clear(NotifiedEntities)
		end

		local ESPWatch = {
			["Door"] = "Door",
			["CrossBoards"] = "Door",
			["KeyObtain"] = "Door",
			["ElectrialKeyObtain"] = "Door",
			["MinesAnchor"] = "Objective",
			["ActivateEventPrompt"] = "Objective",
			["TerminalRemote"] = "Objective",
			["LaptopPrompt"] = "Objective",
			["LaptopRemote"] = "Objective",
			["LeverForGate"] = "GateLever",
			["LiveHintBook"] = "Books",
			["LiveBreakerPolePickup"] = "Breakers",
			["GoldPile"] = "Gold",
			["Ladder"] = "Ladder",
			["FuseObtain"] = "Fuse",
			["MinesGenerator"] = "Fuse",
			["MinesGateButton"] = "Fuse",
		}

		ESPHooks.ClearAll = ClearAllESP
		ESPHooks.ScanNotify = ScanNotifyEntities
		ESPHooks.CheckNotify = CheckAndNotifyEntity
		ESPHooks.CreateDualDropdowns = CreateDualESPDropdowns
		ESPHooks.IsItemEnabled = IsESPItemEnabled
		ESPHooks.SyncPartCustomStyle = SyncPartCustomStyle
		ESPHooks.ClearPartCustomStyle = function(part: Instance)
			ActiveCustomESP[part] = nil
		end
		ESPHooks.ApplyCustomStylesStep = ApplyCustomESPStylesStep
		ESPHooks.ClosePopups = function()
			CloseAllESPPopups(nil)
		end
		ESPHooks.OnDescendantAdded = function(v: Instance)
			local n = v.Name
			local catKey = ESPWatch[n]
			if catKey and IsToggleOn(catKey) then
				ScheduleESP(catKey)
			elseif IsToggleOn("Objective") and (
				(n == "TextLabel" and v.Parent and v.Parent.Name == "Sign")
				or Items[n]
				or (v.Parent and v.Parent.Name == "Drops")
				or CollectionService:HasTag(v, "ItemDrop")
			) then
				ScheduleESP("Objective")
			elseif IsToggleOn("Objective") and v:IsA("ProximityPrompt") and not ObjectiveIgnoredPrompts[n] then
				local rooms = workspace:FindFirstChild("CurrentRooms")
				if rooms and v:IsDescendantOf(rooms) then
					local cur = v.Parent
					while cur and cur ~= rooms do
						if GetObjectiveItemLabel(cur, false) ~= nil then
							ScheduleESP("Objective")
							break
						end
						cur = cur.Parent
					end
				end
			elseif HidingPlaces[n] and IsToggleOn("HidingPlace") then
				ScheduleESP("HidingPlace")
			end

			if IsToggleOn("Entity") then
				if EntityNear[n] or EntityCurrent[n] or EntityRoom150[n]
				or n == "DoorFake" or n == "GiggleCeiling"
				or (n == "Hitbox" and v.Parent and (v.Parent.Name == "Snare" or v.Parent.Name == "GiggleCeiling"))
				or (v.Parent and v.Parent.Name == "LiveEntities") then
					ScheduleESP("Entity")
				elseif v.Parent == workspace then
					local hasteName = ClientBypass.GetHasteEntityName()
					if hasteName and not EntityGlobal[hasteName] then
						EntityGlobal[hasteName] = "Haste"
						EntityAll[hasteName] = "Haste"
					end
					if EntityGlobal[n] then
						ScheduleESP("EntityGlobal")
					end
				end
			end

			if v.Parent == workspace and IsToggleOn("NotifySpawn") then
				local hasteName = ClientBypass.GetHasteEntityName()
				if hasteName and not NotifyOptionKey[hasteName] then
					NotifyNames[hasteName] = "Haste"
					NotifyOptionKey[hasteName] = "Haste"
				end
				if NotifyOptionKey[n] then
					CheckAndNotifyEntity(v)
				end
			end
		end
		ESPHooks.OnDescendantRemoving = function(v: Instance)
			if v.Name == "CrossBoards" then
				for doorPart, cb in pairs(DoorCrossBoards) do
					if cb.boards == v then
						if cb.hl and cb.hl.Parent then
							cb.hl:Destroy()
						end
						DoorCrossBoards[doorPart] = nil
					end
				end
			end
			local list = RegisteredESPParts[v]
			if list then
				for catKey in pairs(list) do
					RemovePartFromCategory(catKey, v)
				end
			end
			if IsToggleOn("Objective") and v:IsA("ProximityPrompt") and not ObjectiveIgnoredPrompts[v.Name] then
				local rooms = workspace:FindFirstChild("CurrentRooms")
				if rooms and v:IsDescendantOf(rooms) then
					local cur = v.Parent
					while cur and cur ~= rooms do
						if Cats.Objective.active[cur] ~= nil and GetObjectiveItemLabel(cur, false) ~= nil and not HasValidObjectivePrompt(cur, v) then
							RemovePartFromCategory("Objective", cur)
						end
						cur = cur.Parent
					end
				end
			end
			if v.Parent and v.Parent.Name == "Drops" and IsToggleOn("Objective") then
				ScheduleESP("Objective")
			end
		end
		ESPHooks.OnWorkspaceChildAdded = function(v: Instance)
			local n = v.Name
			if n == "Drops" and IsToggleOn("Objective") then
				ScheduleESP("Objective")
			end
			local hasteName = ClientBypass.GetHasteEntityName()
			if hasteName and not EntityGlobal[hasteName] then
				EntityGlobal[hasteName] = "Haste"
				EntityAll[hasteName] = "Haste"
				NotifyNames[hasteName] = "Haste"
				NotifyOptionKey[hasteName] = "Haste"
			end
			if EntityAll[n] and IsToggleOn("Entity") then
				ScheduleESP("Entity")
			end
			if NotifyOptionKey[n] then
				CheckAndNotifyEntity(v)
			end
		end
		ESPHooks.OnWorkspaceChildRemoved = function(v: Instance)
			local hasteName = ClientBypass.GetHasteEntityName()
			if hasteName and not EntityAll[hasteName] then
				EntityAll[hasteName] = "Haste"
			end
			if EntityAll[v.Name] then
				RemovePartFromCategory("Entity", v)
			end
		end
		ESPHooks.OnCameraChildAdded = function(v: Instance)
			if not IsToggleOn("Entity") then return end
			local n = v.Name
			if string.sub(n, 1, 18) == "MirrorRig_Portrait"
			or string.sub(n, 1, 15) == "MirrorRig_Mimic"
			or string.sub(n, 1, 13) == "MirrorShadow_" then
				ScheduleESP("EntityGlobal")
			end
		end
		ESPHooks.OnCameraChildRemoved = function(v: Instance)
			local n = v.Name
			if string.sub(n, 1, 18) == "MirrorRig_Portrait"
			or string.sub(n, 1, 15) == "MirrorRig_Mimic"
			or string.sub(n, 1, 13) == "MirrorShadow_" then
				RemovePartFromCategory("Entity", v)
				if string.sub(n, 1, 15) == "MirrorRig_Mimic" and IsToggleOn("Entity") then
					ScheduleESP("EntityGlobal")
				end
			end
		end

		ESPBox:AddToggle("Door", {
			Text = "Door",
			Default = false,
			Callback = function(Value)
				if Value then ScheduleESP("Door") else ClearCategory("Door") end
			end,
		}):AddColorPicker("ColorPicker2", {
			Default = DoorColor,
			Title = "Door ESP Color",
			Callback = function(Value)
				DoorColor = Value
				if IsToggleOn("Door") then
					UpdateCategoryColor("Door", DoorColor)
				end
			end,
		})
		CreateDualESPDropdowns(ESPBox, {
			catKey = "Door",
			itemsId = "ESP_Door_Items",
			stylesId = "ESP_Door_Styles",
			itemList = CategoryCatalogs.Door,
		})

		ESPBox:AddToggle("Objective", {
			Text = "Objective",
			Default = false,
			Callback = function(Value)
				if Value then ScheduleESP("Objective") else ClearCategory("Objective") end
			end,
		}):AddColorPicker("ColorPicker3", {
			Default = ItemsColor,
			Title = "Objective ESP Color",
			Callback = function(Value)
				ItemsColor = Value
				if IsToggleOn("Objective") then
					UpdateCategoryColor("Objective", ItemsColor)
				end
			end,
		})
		CreateDualESPDropdowns(ESPBox, {
			catKey = "Objective",
			itemsId = "ESP_Objective_Items",
			stylesId = "ESP_Objective_Styles",
			itemList = CategoryCatalogs.Objective,
		})

		ESPBox:AddToggle("HidingPlace", {
			Text = "Hiding Place",
			Default = false,
			Callback = function(Value)
				if Value then ScheduleESP("HidingPlace") else ClearCategory("HidingPlace") end
			end,
		}):AddColorPicker("ColorPickerHidingPlace", {
			Default = HidingPlaceColor,
			Title = "Hiding Place ESP Color",
			Callback = function(Value)
				HidingPlaceColor = Value
				if IsToggleOn("HidingPlace") then
					UpdateCategoryColor("HidingPlace", HidingPlaceColor)
				end
			end,
		})
		CreateDualESPDropdowns(ESPBox, {
			catKey = "HidingPlace",
			itemsId = "ESP_HidingPlace_Items",
			stylesId = "ESP_HidingPlace_Styles",
			itemList = CategoryCatalogs.HidingPlace,
		})

		ESPBox:AddToggle("GateLever", {
			Text = "Gate Lever",
			Default = false,
			Callback = function(Value)
				if Value then ScheduleESP("GateLever") else ClearCategory("GateLever") end
			end,
		}):AddColorPicker("ColorPickerGateLever", {
			Default = LeverColor,
			Title = "Gate Lever ESP Color",
			Callback = function(Value)
				LeverColor = Value
				if IsToggleOn("GateLever") then
					UpdateCategoryColor("GateLever", LeverColor)
				end
			end,
		})
		CreateDualESPDropdowns(ESPBox, {
			catKey = "GateLever",
			itemsId = "ESP_GateLever_Items",
			stylesId = "ESP_GateLever_Styles",
			itemList = CategoryCatalogs.GateLever,
		})

		ESPBox:AddToggle("Books", {
			Text = "Library Book",
			Default = false,
			Callback = function(Value)
				if Value then ScheduleESP("Books") else ClearCategory("Books") end
			end,
		}):AddColorPicker("ColorPickerBooks", {
			Default = BookColor,
			Title = "Library ESP Color",
			Callback = function(Value)
				BookColor = Value
				if IsToggleOn("Books") then
					UpdateCategoryColor("Books", BookColor)
				end
			end,
		})
		CreateDualESPDropdowns(ESPBox, {
			catKey = "Books",
			itemsId = "ESP_Books_Items",
			stylesId = "ESP_Books_Styles",
			itemList = CategoryCatalogs.Books,
		})

		ESPBox:AddToggle("Breakers", {
			Text = "Breaker",
			Default = false,
			Callback = function(Value)
				if Value then ScheduleESP("Breakers") else ClearCategory("Breakers") end
			end,
		}):AddColorPicker("ColorPickerBreakers", {
			Default = BreakerColor,
			Title = "Breaker ESP Color",
			Callback = function(Value)
				BreakerColor = Value
				if IsToggleOn("Breakers") then
					UpdateCategoryColor("Breakers", BreakerColor)
				end
			end,
		})
		CreateDualESPDropdowns(ESPBox, {
			catKey = "Breakers",
			itemsId = "ESP_Breakers_Items",
			stylesId = "ESP_Breakers_Styles",
			itemList = CategoryCatalogs.Breakers,
		})

		ESPBox:AddToggle("Gold", {
			Text = "Gold",
			Default = false,
			Callback = function(Value)
				if Value then ScheduleESP("Gold") else ClearCategory("Gold") end
			end,
		}):AddColorPicker("ColorPickerGold", {
			Default = GoldColor,
			Title = "Gold ESP Color",
			Callback = function(Value)
				GoldColor = Value
				if IsToggleOn("Gold") then
					UpdateCategoryColor("Gold", GoldColor)
				end
			end,
		})
		CreateDualESPDropdowns(ESPBox, {
			catKey = "Gold",
			itemsId = "ESP_Gold_Items",
			stylesId = "ESP_Gold_Styles",
			itemList = CategoryCatalogs.Gold,
		})

		ESPBox:AddToggle("Entity", {
			Text = "Entity",
			Default = false,
			Callback = function(Value)
				if Value then ScheduleESP("Entity") else ClearCategory("Entity") end
			end,
		}):AddColorPicker("ColorPickerEntity", {
			Default = EntityColor,
			Title = "Entity ESP Color",
			Callback = function(Value)
				EntityColor = Value
				if IsToggleOn("Entity") then
					UpdateCategoryColor("Entity", EntityColor)
				end
			end,
		})
		CreateDualESPDropdowns(ESPBox, {
			catKey = "Entity",
			itemsId = "ESP_Entity_Items",
			stylesId = "ESP_Entity_Styles",
			itemList = CategoryCatalogs.Entity,
		})

		ESPBox:AddToggle("Ladder", {
			Text = "Ladder",
			Default = false,
			Callback = function(Value)
				if Value then ScheduleESP("Ladder") else ClearCategory("Ladder") end
			end,
		}):AddColorPicker("ColorPickerLadder", {
			Default = LadderColor,
			Title = "Ladder ESP Color",
			Callback = function(Value)
				LadderColor = Value
				if IsToggleOn("Ladder") then
					UpdateCategoryColor("Ladder", LadderColor)
				end
			end,
		})
		CreateDualESPDropdowns(ESPBox, {
			catKey = "Ladder",
			itemsId = "ESP_Ladder_Items",
			stylesId = "ESP_Ladder_Styles",
			itemList = CategoryCatalogs.Ladder,
		})

		ESPBox:AddToggle("Fuse", {
			Text = "Fuse",
			Default = false,
			Callback = function(Value)
				if Value then ScheduleESP("Fuse") else ClearCategory("Fuse") end
			end,
		}):AddColorPicker("ColorPickerFuse", {
			Default = FuseColor,
			Title = "Fuse ESP Color",
			Callback = function(Value)
				FuseColor = Value
				if IsToggleOn("Fuse") then
					UpdateCategoryColor("Fuse", FuseColor)
				end
			end,
		})
		CreateDualESPDropdowns(ESPBox, {
			catKey = "Fuse",
			itemsId = "ESP_Fuse_Items",
			stylesId = "ESP_Fuse_Styles",
			itemList = CategoryCatalogs.Fuse,
		})

		table.insert(Connections, LocalPlayer:GetAttributeChangedSignal("CurrentRoom"):Connect(function()
			ScheduleESP(nil)
			ApplyFullBrightRooms()
			if ArchivesCtrl.RefreshClockESP then
				ArchivesCtrl.RefreshClockESP()
			end
			if ArchivesCtrl.RefreshFMNESP then
				ArchivesCtrl.RefreshFMNESP()
			end
			task.defer(ScanNotifyEntities)
		end))
	end

	CameraBox:AddSlider("FOV", {
		Text = "FOV",
		Default = 70,
		Min = 70,
		Max = 120,
		Rounding = 1,
		Compact = false,
		Tooltip = "Field of View (fovtarget / fovspring)",
		Callback = function(Value)
			if RequiredMainGame then
				RequiredMainGame.fovtarget = Value
				RequiredMainGame.fovspring = Value
				ClientBypass.lastFOV = Value
			end
			if Camera and Value ~= 70 and not (ArchivesCtrl.IsInMinigameOrCutscene and ArchivesCtrl.IsInMinigameOrCutscene()) then
				Camera.FieldOfView = Value
			end
		end,
	})
	CameraBox:AddDivider()
	CameraBox:AddToggle("ThirdPerson", {
		Text = "Third Person",
		Default = false,
		Callback = function(Value)
			if not Value then
				RestoreThirdPersonVisuals(LocalPlayer.Character)
			end
		end,
	}):AddKeyPicker("ThirdpersonKeybind", {
		Default = "T",
		SyncToggleState = true,
		Mode = "Toggle",
		Text = "Third Person",
		NoUI = false,
	})
	CameraBox:AddSlider("X", { Text = "X", Default = 2, Min = -10, Max = 10, Rounding = 1, Compact = false })
	CameraBox:AddSlider("Y", { Text = "Y", Default = 0, Min = -10, Max = 10, Rounding = 1, Compact = false })
	CameraBox:AddSlider("Z", { Text = "Z", Default = 4, Min = -10, Max = 10, Rounding = 1, Compact = false })

	CameraBox:AddToggle("NoCamShake", {
		Text = "No Camera Shake",
		Default = false,
		Disabled = not Require,
		Callback = function(Value)
			if Value then
				if RequiredMainGame then
					RequiredMainGame.csgo = CFrame.new(0, 0, 0)
					ClientBypass.HookCamShaker(RequiredMainGame)
				end
				ClientBypass.FadeAllActiveShakes()
			end
		end,
	})

	CameraBox:AddToggle("Freecam", {
		Text = "Freecam",
		Default = false,
		Callback = function(Value)
			if not Value then
				local fcPart = workspace:FindFirstChild("FreecamPart")
				if fcPart then
					fcPart:Destroy()
				end
				local char = LocalPlayer.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if root and root:IsA("BasePart") and char and not char:GetAttribute("Climbing") and not char:GetAttribute("Hiding") then
					root.Anchored = false
				end
				local minZoom = LocalPlayer:GetAttribute("fc_om")
				local maxZoom = LocalPlayer:GetAttribute("fc_ox")
				if type(minZoom) == "number" then LocalPlayer.CameraMinZoomDistance = minZoom end
				if type(maxZoom) == "number" then LocalPlayer.CameraMaxZoomDistance = maxZoom end
			end
		end,
	}):AddKeyPicker("FreecamKeybind", {
		Default = "B",
		SyncToggleState = true,
		Mode = "Toggle",
		Text = "Freecam",
		NoUI = false,
	})

	CameraBox:AddToggle("NoScenes", {
		Text = "No Cutscenes",
		Default = false,
		Callback = function(Value)
			ClientBypass.ApplyNoScenes(Value)
		end,
	})

	NotifyBox:AddDropdown("Notify", {
		Values = { "Rush", "Ambush", "GlitchRush", "GlitchAmbush", "A-60", "A-120", "Eyes", "Blitz", "Lookman", "Dread", "Haste", "Jeff" },
		Default = 1,
		Multi = true,
		Text = "Choose to Notify",
	})
	NotifyBox:AddToggle("NotifySpawn", {
		Text = "Notify Entity",
		Default = false,
		Tooltip = "Notify Entity In Spawn",
		Callback = function(Value)
			if Value and ESPHooks and ESPHooks.ScanNotify then
				task.defer(ESPHooks.ScanNotify)
			end
		end,
	})

	local function FindRealRemote(baseName: string, fakeRef: RemoteEvent): RemoteEvent?
		if not RemotesFolder then return nil end
		for _, child in ipairs(RemotesFolder:GetChildren()) do
			if child ~= fakeRef and child:IsA("RemoteEvent") and not child:GetAttribute("NovaFakeRemote")
			and (child.Name == baseName or child.Name == (baseName .. "_")) then
				return child
			end
		end
		return nil
	end

	local FakeScreech = Instance.new("RemoteEvent")
	FakeScreech.Name = "Screech_"
	FakeScreech:SetAttribute("NovaFakeRemote", true)
	local RealScreech = FindRealRemote("Screech", FakeScreech)
	if RemotesFolder then FakeScreech.Parent = RemotesFolder end

	local FakeA90 = Instance.new("RemoteEvent")
	FakeA90.Name = "A90_"
	FakeA90:SetAttribute("NovaFakeRemote", true)
	local RealA90 = FindRealRemote("A90", FakeA90)
	if RemotesFolder then FakeA90.Parent = RemotesFolder end

	local FakeSurge = Instance.new("RemoteEvent")
	FakeSurge.Name = "SurgeRemote_"
	FakeSurge:SetAttribute("NovaFakeRemote", true)
	local RealSurge = FindRealRemote("SurgeRemote", FakeSurge)
	if RemotesFolder then FakeSurge.Parent = RemotesFolder end

	local camChildConn: RBXScriptConnection? = nil
	local camRemovedConn: RBXScriptConnection? = nil
	local function BindCameraChildWatcher(cam: Camera?)
		if camChildConn then
			pcall(function() camChildConn:Disconnect() end)
			camChildConn = nil
		end
		if camRemovedConn then
			pcall(function() camRemovedConn:Disconnect() end)
			camRemovedConn = nil
		end
		RebuildCameraFogTargets(cam)
		if not cam then return end
		camChildConn = cam.ChildAdded:Connect(function(child)
			if HubUnloaded or Library.Unloaded then return end
			TrackCameraFogChild(child)
			if child.Name == "SurgeSpawn" and Toggles.BypassSurgeDamage and Toggles.BypassSurgeDamage.Value then
				task.defer(function()
					if child and child.Parent and Toggles.BypassSurgeDamage and Toggles.BypassSurgeDamage.Value then
						child:Destroy()
					end
				end)
			end
			if ESPHooks and ESPHooks.OnCameraChildAdded then
				ESPHooks.OnCameraChildAdded(child)
			end
		end)
		camRemovedConn = cam.ChildRemoved:Connect(function(child)
			if HubUnloaded or Library.Unloaded then return end
			UntrackCameraFogChild(child)
			if ESPHooks and ESPHooks.OnCameraChildRemoved then
				ESPHooks.OnCameraChildRemoved(child)
			end
		end)
	end
	BindCameraChildWatcher(Camera)
	table.insert(Connections, workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		Camera = workspace.CurrentCamera
		BindCameraChildWatcher(Camera)
	end))

	local isNamecallNeeded = false
	RefreshNamecallGuard = function()
		isNamecallNeeded = (Toggles.FigureHearing and Toggles.FigureHearing.Value)
		or (Toggles.Screech and Toggles.Screech.Value)
		or IsA90Bypassed()
		or (Toggles.Dread and Toggles.Dread.Value)
		or (Toggles.AntiHaste and Toggles.AntiHaste.Value)
		or (Toggles.Halt and Toggles.Halt.Value)
		or (Toggles.AntiHide and Toggles.AntiHide.Value)
		or (Toggles.AntiPortrait and Toggles.AntiPortrait.Value)
		or (Toggles.BypassSurgeDamage and Toggles.BypassSurgeDamage.Value)
		or (Toggles.AntiDrones and Toggles.AntiDrones.Value)
		or (Toggles.AntiScribbles and Toggles.AntiScribbles.Value)
		or (Toggles.AntiAlma and Toggles.AntiAlma.Value)
		or (Toggles.EyesDamage and Toggles.EyesDamage.Value)
		or (Toggles.LookmanDamage and Toggles.LookmanDamage.Value)
		or (Toggles.AntiSeekFlood and Toggles.AntiSeekFlood.Value)
		or (Toggles.AntiClockObserve and Toggles.AntiClockObserve.Value)
		or false
	end

	SyncA90Bypass = function()
		RefreshNamecallGuard()
		local enabled = IsA90Bypassed()
		if RemotesFolder then
			if enabled then
				if not RealA90 or not RealA90.Parent or RealA90 == FakeA90 then
					RealA90 = FindRealRemote("A90", FakeA90)
				end
				if RealA90 and RealA90 ~= FakeA90 then
					RealA90.Name = "A90_"
					FakeA90.Name = "A90"
				end
			else
				FakeA90.Name = "A90_"
				if RealA90 and RealA90.Parent then
					RealA90.Name = "A90"
				end
			end
		end
		ClientBypass.ApplyA90(enabled)
	end

	BypassEntityBox:AddToggle("Screech", {
		Text = "Anti Screech",
		Default = false,
		Tooltip = "Prevents Screech from spawning, turning camera, or dealing damage",
		Callback = function(Value)
			RefreshNamecallGuard()
			if not RemotesFolder then
				ClientBypass.ApplyScreech(Value)
				return
			end
			if Value then
				if not RealScreech or not RealScreech.Parent or RealScreech == FakeScreech then
					RealScreech = FindRealRemote("Screech", FakeScreech)
				end
				if RealScreech and RealScreech ~= FakeScreech then
					RealScreech.Name = "Screech_"
					FakeScreech.Name = "Screech"
				end
			else
				FakeScreech.Name = "Screech_"
				if RealScreech and RealScreech.Parent then
					RealScreech.Name = "Screech"
				end
			end
			ClientBypass.ApplyScreech(Value)
		end,
	})

	BypassEntityBox:AddToggle("A90", {
		Text = "Anti A90",
		Default = false,
		Tooltip = "Prevents A-90 UI, sound mute, jumpscare, and damage",
		Callback = function()
			if SyncA90Bypass then
				SyncA90Bypass()
			end
		end,
	})

	BypassEntityBox:AddToggle("Dread", {
		Text = "Anti Dread",
		Default = false,
		Tooltip = "Prevents Dread cold phase, model spawn, camera lock, and damage",
		Callback = function(Value)
			RefreshNamecallGuard()
			ClientBypass.ApplyDread(Value)
		end,
	})

	BypassEntityBox:AddToggle("AntiHaste", {
		Text = "Anti Haste",
		Default = false,
		Tooltip = "Prevents Haste entity spawn, screen distortion, camera lock, and damage",
		Callback = function(Value)
			RefreshNamecallGuard()
			ClientBypass.ApplyHaste(Value)
		end,
	})

	BypassEntityBox:AddToggle("Halt", {
		Text = "Anti Halt",
		Default = false,
		Tooltip = "Prevents Halt (Shade) model, lighting change, and damage",
		Callback = function(Value)
			RefreshNamecallGuard()
			ClientBypass.ApplyEntityModule("Shade", "Halt", Value)
		end,
	})

	BypassEntityBox:AddToggle("AntiTimothy", {
		Text = "Anti Timothy",
		Default = false,
		Tooltip = "Prevents Timothy (Spider) model spawn, scare audio, and camera shake",
		Callback = function(Value)
			ClientBypass.ApplyTimothy(Value)
		end,
	})

	BypassEntityBox:AddToggle("AntiGlitch", {
		Text = "Anti Glitch",
		Default = false,
		Tooltip = "Prevents Glitch model spawn, freeze, camera lock, and screen distortion",
		Callback = function(Value)
			ClientBypass.ApplyEntityModule("Glitch", "AntiGlitch", Value)
		end,
	})

	BypassEntityBox:AddToggle("AntiVoid", {
		Text = "Anti Void",
		Default = false,
		Tooltip = "Disables Void client blackout, fog, audio, and camera shake",
		Callback = function(Value)
			ClientBypass.ApplyEntityModule("Void", "AntiVoid", Value)
		end,
	})

	BypassEntityBox:AddToggle("AntiHide", {
		Text = "Anti Hide",
		Default = false,
		Tooltip = "Disables Hide client effects, Figure heartbeat minigame, and heartbeat damage",
		Callback = function(Value)
			RefreshNamecallGuard()
			ClientBypass.ApplyHide(Value)
		end,
	})

	BypassEntityBox:AddToggle("AntiPortrait", {
		Text = "Anti Portrait",
		Default = false,
		Tooltip = "Prevents Portrait/Mimic statues and mirror haunt from spawning or attacking",
		Callback = function(Value)
			RefreshNamecallGuard()
			ClientBypass.ApplyPortrait(Value)
		end,
	})

	BypassEntityBox:AddToggle("Jamming", {
		Text = "Anti Jamming",
		Default = false,
		Callback = function(Value)
			local liveMods = ReplicatedStorage:FindFirstChild("LiveModifiers")
			if liveMods and liveMods:FindFirstChild("Jammin") then
				local health = MainGame and MainGame:FindFirstChild("Health")
				local jam = health and health:FindFirstChild("Jam")
				if jam and jam:IsA("Sound") then jam.Playing = not Value end
				local mainSnd = SoundService:FindFirstChild("Main")
				local jamming = mainSnd and mainSnd:FindFirstChild("Jamming")
				if jamming and jamming:IsA("SoundEffect") then jamming.Enabled = not Value end
			end
		end,
	})

	BypassEntityBox:AddToggle("BypassSurgeDamage", {
		Text = "Anti Surge Damage",
		Default = false,
		Tooltip = "Blocks Surge storm attacks, shelter checks, and SurgeRemote damage",
		Callback = function(Value)
			RefreshNamecallGuard()
			if RemotesFolder then
				if Value then
					if not RealSurge or not RealSurge.Parent or RealSurge == FakeSurge then
						RealSurge = FindRealRemote("SurgeRemote", FakeSurge)
					end
					if RealSurge and RealSurge ~= FakeSurge then
						RealSurge.Name = "SurgeRemote_"
						FakeSurge.Name = "SurgeRemote"
						if FakeSurge.Parent ~= RemotesFolder then
							FakeSurge.Parent = RemotesFolder
						end
					end
				else
					FakeSurge.Name = "SurgeRemote_"
					if RealSurge and RealSurge.Parent then
						RealSurge.Name = "SurgeRemote"
					end
				end
			end
			ClientBypass.ApplySurge(Value)
		end,
	})

	local function SetDroneColliderState(drone: Instance?, bypass: boolean)
		if not drone or not drone.Parent then return end
		local pc = drone:FindFirstChild("PaperCollider")
		if pc and pc:IsA("BasePart") then
			if bypass then
				if pc:GetAttribute("OldPaperCollide") == nil then
					pc:SetAttribute("OldPaperCollide", pc.CanCollide)
				end
				pc.CanCollide = false
				SetPartCanTouch(pc, false)
			else
				local oldCol = pc:GetAttribute("OldPaperCollide")
				if oldCol ~= nil then
					pc.CanCollide = (oldCol == true)
					pc:SetAttribute("OldPaperCollide", nil)
				else
					pc.CanCollide = true
				end
				SetPartCanTouch(pc, true)
			end
		end
		if getcons then
			local trampled = drone:FindFirstChild("Trampled")
			if trampled and trampled:IsA("RemoteEvent") then
				local ok, cons = pcall(getcons, trampled.OnClientEvent)
				if ok and type(cons) == "table" then
					for _, con in ipairs(cons) do
						if bypass and con.Disable then
							pcall(con.Disable, con)
						elseif not bypass and con.Enable then
							pcall(con.Enable, con)
						end
					end
				end
			end
		end
	end

	local OrigDroneShoulderChecked: ((...any) -> ...any)? = nil
	local DronesFXTable: { [string]: any }? = nil
	if Require then
		pcall(function()
			local floorRep = ReplicatedStorage:FindFirstChild("FloorReplicated")
			local cr = floorRep and floorRep:FindFirstChild("ClientRemote")
			local dc = cr and cr:FindFirstChild("DronesClient")
			local du = dc and dc:FindFirstChild("DroneUtils")
			local dfxMod = du and du:FindFirstChild("DronesFX")
			if dfxMod and dfxMod:IsA("ModuleScript") then
				local modTbl = Require(dfxMod)
				if type(modTbl) == "table" and typeof(modTbl.PlayerShoulderChecked) == "function" then
					DronesFXTable = modTbl
					local baseFn = modTbl.PlayerShoulderChecked
					OrigDroneShoulderChecked = baseFn
					modTbl.PlayerShoulderChecked = function(...)
						if not Library.Unloaded and Toggles.AntiDrones and Toggles.AntiDrones.Value then
							return
						end
						return baseFn(...)
					end
				end
			end
		end)
	end

	BypassEntityBox:AddToggle("AntiDrones", {
		Text = "Anti Drones",
		Default = false,
		Callback = function(Value)
			RefreshNamecallGuard()
			for _, v in ipairs(workspace:GetChildren()) do
				if v.Name == "Drones" or v.Name == "DronesStampede" then
					SetDroneColliderState(v, Value)
				end
			end
		end,
	})

	BypassEntityBox:AddToggle("AntiScribbles", {
		Text = "Anti Scribbles",
		Default = false,
		Callback = RefreshNamecallGuard,
	})

	BypassEntityBox:AddToggle("AntiAlma", {
		Text = "Anti Alma",
		Default = false,
		Tooltip = "Disables Alma approach lighting/darkening effects, eye minigame, and attack states",
		Callback = function(Value)
			RefreshNamecallGuard()
			if Value then
				ClientBypass.HookGimmickLighting()
			end
		end,
	})

	BypassEntityBox:AddToggle("Snare", {
		Text = "Anti Snare",
		Default = false,
		Callback = function(Value)
			local rooms = workspace:FindFirstChild("CurrentRooms")
			if not rooms then return end
			for _, v in ipairs(rooms:GetDescendants()) do
				if v.Name == "Snare" then
					task.spawn(function()
						local waited = 0
						while not v:FindFirstChild("Hitbox") and v.Parent and waited < 2 do
							waited += task.wait(0.05)
						end
						local hb = v:FindFirstChild("Hitbox")
						if hb and Toggles.Snare and Toggles.Snare.Value == Value then
							SetPartCanTouch(hb, not Value)
						end
					end)
				end
			end
		end,
	})

	BypassEntityBox:AddToggle("Giggle", {
		Text = "Anti Giggle",
		Default = false,
		Callback = function(Value)
			local rooms = workspace:FindFirstChild("CurrentRooms")
			if not rooms then return end
			for _, v in ipairs(rooms:GetDescendants()) do
				if v.Name == "GiggleCeiling" then
					task.spawn(function()
						local waited = 0
						while not v:FindFirstChild("Hitbox") and v.Parent and waited < 2 do
							waited += task.wait(0.05)
						end
						local hb = v:FindFirstChild("Hitbox")
						if hb and Toggles.Giggle and Toggles.Giggle.Value == Value then
							SetPartCanTouch(hb, not Value)
						end
					end)
				end
			end
		end,
	})

	BypassEntityBox:AddToggle("Dupe", {
		Text = "Anti Dupe",
		Default = false,
		Callback = function(Value)
			local rooms = workspace:FindFirstChild("CurrentRooms")
			if not rooms then return end
			for _, v in ipairs(rooms:GetDescendants()) do
				if v.Name == "DoorFake" and v.Parent and v.Parent.Name == "SideroomDupe" then
					task.spawn(function()
						local hidden = v:FindFirstChild("Hidden") or v:WaitForChild("Hidden", 2)
						if hidden and Toggles.Dupe and Toggles.Dupe.Value == Value then
							SetPartCanTouch(hidden, not Value)
						end
					end)
				end
			end
		end,
	})

	local bypassSpeedRunning = false
	local function StartBypassSpeedLoop()
		if bypassSpeedRunning or Library.Unloaded then return end
		bypassSpeedRunning = true
		task.spawn(function()
			while bypassSpeedRunning and not Library.Unloaded and Toggles.BypassSpeed and Toggles.BypassSpeed.Value do
				local char = LocalPlayer.Character
				if char then
					if not CollisionClone or not CollisionClone.Parent then
						EnsureCollisionClone(char)
					end
					if CollisionClone and CollisionClone.Parent then
						CollisionClone.Massless = true
					end
				end
				local crouch = RemotesFolder and RemotesFolder:FindFirstChild("Crouch")
				if crouch and crouch:IsA("RemoteEvent") then
					crouch:FireServer(true, true)
				end
				task.wait(0.03)
			end
			bypassSpeedRunning = false
		end)
	end

	BypassBox:AddToggle("BypassSpeed", {
		Text = "Speed Bypass",
		Default = false,
		Callback = function(Value)
			if Options.MovementSpeed and Options.MovementSpeed.SetMax then Options.MovementSpeed:SetMax(Value and 100 or 21) end
			if Options.FlightSpeed and Options.FlightSpeed.SetMax then Options.FlightSpeed:SetMax(Value and 100 or 21) end
			if Options.ClimbingSpeed and Options.ClimbingSpeed.SetMax then Options.ClimbingSpeed:SetMax(Value and 100 or 30) end
			if Value then
				EnsureCollisionClone(LocalPlayer.Character)
				StartBypassSpeedLoop()
			else
				bypassSpeedRunning = false
				if Options.MovementSpeed and Options.MovementSpeed.Value > 21 then Options.MovementSpeed:SetValue(21) end
				if Options.FlightSpeed and Options.FlightSpeed.Value > 21 then Options.FlightSpeed:SetValue(21) end
				if Options.ClimbingSpeed and Options.ClimbingSpeed.Value > 30 then Options.ClimbingSpeed:SetValue(30) end
				if CollisionClone then CollisionClone.Massless = false end
				if not (Toggles.FigureHearing and Toggles.FigureHearing.Value) and RemotesFolder then
					local crouch = RemotesFolder:FindFirstChild("Crouch")
					if crouch and crouch:IsA("RemoteEvent") then
						crouch:FireServer(false)
					end
				end
			end
		end,
	})

	BypassBox:AddDivider()
	BypassBox:AddDropdown("AntiCheatManiMethod", {
		Values = { "Velocity", "Anticheat" },
		Default = 1,
		Text = "Manipulation Method",
		Callback = function(Value)
			if Value ~= "Velocity" then
				local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
				local vm = hrp and hrp:FindFirstChild("VelocityMani")
				if vm then vm:Destroy() end
			end
		end,
	})

	local antiCheatForcedNoclip = false
	BypassBox:AddToggle("AntiCheatMani", {
		Text = "Manipulation",
		Default = false,
		Callback = function(Value)
			if not Value then
				local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
				local vm = hrp and hrp:FindFirstChild("VelocityMani")
				if vm then vm:Destroy() end
				if antiCheatForcedNoclip then
					antiCheatForcedNoclip = false
					if Toggles.NoClip and Toggles.NoClip.Value then
						Toggles.NoClip:SetValue(false)
					end
				end
			end
		end,
	}):AddKeyPicker("AntiCheatMan", {
		Default = "V",
		SyncToggleState = true,
		Mode = Library.IsMobile and "Toggle" or "Hold",
		Text = "Manipulation",
		NoUI = false,
	})

	local function IsValidLookEntity(v: Instance): boolean
		if not v:IsA("Model") or not v.Parent then return false end
		local p = v.Parent
		if p == workspace or p.Name == "LiveEntities" then
			return true
		end
		if p.Name == v.Name then
			return false
		end
		local rooms = workspace:FindFirstChild("CurrentRooms")
		return rooms ~= nil and v:IsDescendantOf(rooms)
	end

	local function HasLiveInstance(tbl: { [Instance]: boolean }): boolean
		for inst in pairs(tbl) do
			if inst.Parent then
				return true
			else
				tbl[inst] = nil
			end
		end
		return false
	end

	local function ShouldForceLookDown(): boolean
		if Toggles.EyesDamage and Toggles.EyesDamage.Value and HasLiveInstance(ActiveEyes) then
			return true
		end
		if Toggles.LookmanDamage and Toggles.LookmanDamage.Value and HasLiveInstance(ActiveBackdoorLookman) then
			return true
		end
		return false
	end

	local LastLookDownSentAt = 0

	local function SendLookDownReplication(char: Model?, forceImmediate: boolean?)
		if not char or char:GetAttribute("Hiding") then return end
		if not ShouldForceLookDown() then return end
		local now = os.clock()
		if not forceImmediate and (now - LastLookDownSentAt) < 0.06 then
			return
		end
		if (not MotorReplication or not MotorReplication.Parent) and RemotesFolder then
			MotorReplication = RemotesFolder:FindFirstChild("MotorReplication")
		end
		if not MotorReplication or not (MotorReplication:IsA("RemoteEvent") or MotorReplication:IsA("UnreliableRemoteEvent")) then
			return
		end
		LastLookDownSentAt = now
		local rvm = (RequiredMainGame and RequiredMainGame.currentrvm ~= nil and RequiredMainGame.currentrvm)
		or (LastSeenRVM ~= nil and LastSeenRVM)
		or 0
		if RemotesFolder and RemotesFolder.Name ~= "RemotesFolder" then
			MotorReplication:FireServer(0, -90, 0, false)
		else
			MotorReplication:FireServer(-850, rvm)
		end
	end

	local function RegisterWorkspaceChild(v: Instance)
		local n = v.Name
		if n == "Eyes" and IsValidLookEntity(v) then
			ActiveEyes[v] = true
			task.defer(SendLookDownReplication, LocalPlayer.Character, true)
		elseif (n == "BackdoorLookman" or n == "Lookman") and IsValidLookEntity(v) then
			ActiveBackdoorLookman[v] = true
			task.defer(SendLookDownReplication, LocalPlayer.Character, true)
		end
		if InfCrucfixTable[n] then
			ActiveCrucifixTargets[v] = InfCrucfixTable[n]
		end
	end

	for _, v in ipairs(workspace:GetChildren()) do
		RegisterWorkspaceChild(v)
	end
	for _, d in ipairs(workspace:GetDescendants()) do
		local dn = d.Name
		if (dn == "Eyes" or dn == "Lookman" or dn == "BackdoorLookman") and IsValidLookEntity(d) then
			if dn == "Eyes" then
				ActiveEyes[d] = true
			else
				ActiveBackdoorLookman[d] = true
			end
		end
	end

	table.insert(Connections, workspace.ChildAdded:Connect(function(v)
		RegisterWorkspaceChild(v)
		local n = v.Name
		local hasteName = ClientBypass.GetHasteEntityName()
		if Toggles.AntiBanana and Toggles.AntiBanana.Value and n == "BananaPeel" and v:IsA("BasePart") then
			SetPartCanTouch(v, false)
		elseif Toggles.AntiJeff and Toggles.AntiJeff.Value and n == "JeffTheKiller" then
			HandleJeff(v)
		elseif Toggles.AntiDrones and Toggles.AntiDrones.Value and (n == "Drones" or n == "DronesStampede") then
			task.defer(SetDroneColliderState, v, true)
		elseif Toggles.Dread and Toggles.Dread.Value and n == "Dread" then
			task.defer(function()
				if v and v.Parent and Toggles.Dread and Toggles.Dread.Value then
					v:Destroy()
				end
			end)
		elseif Toggles.AntiHaste and Toggles.AntiHaste.Value and hasteName and n == hasteName then
			task.defer(function()
				if v and v.Parent and Toggles.AntiHaste and Toggles.AntiHaste.Value then
					v:Destroy()
				end
			end)
		end
		if ESPHooks.OnWorkspaceChildAdded then
			ESPHooks.OnWorkspaceChildAdded(v)
		end
	end))

	table.insert(Connections, workspace.ChildRemoved:Connect(function(v)
		ActiveEyes[v] = nil
		ActiveBackdoorLookman[v] = nil
		ActiveCrucifixTargets[v] = nil
		if ESPHooks.OnWorkspaceChildRemoved then
			ESPHooks.OnWorkspaceChildRemoved(v)
		end
	end))

	BypassEntityBox:AddToggle("EyesDamage", {
		Text = "Anti Eyes Damage",
		Default = false,
		Callback = RefreshNamecallGuard,
	})
	BypassEntityBox:AddToggle("LookmanDamage", {
		Text = "Anti Lookman Damage",
		Default = false,
		Callback = RefreshNamecallGuard,
	})
	BypassEntityBox:AddToggle("GloomEggDamage", {
		Text = "Anti Gloom Egg",
		Default = false,
		Callback = function(Value)
			if Value then
				local rooms = workspace:FindFirstChild("CurrentRooms")
				if not rooms then return end
				for _, v in ipairs(rooms:GetDescendants()) do
					if v.Name == "GloomEgg" then
						for _, i in ipairs(v:GetChildren()) do
							if i:IsA("BasePart") then
								SetPartCanTouch(i, false)
							end
						end
					end
				end
			else
				for i in pairs(TrackedState.touchParts) do
					if i.Parent and i.Parent.Name == "GloomEgg" then
						SetPartCanTouch(i, true)
					end
				end
			end
		end,
	})

	HotelFloor:AddToggle("NotifyLibraryCode", { Text = "Notify Library Code", Default = false })
	HotelFloor:AddToggle("SeekObf", {
		Text = "Anti Seek Obstacles",
		Default = false,
		Callback = function(Value)
			if Value then
				local rooms = workspace:FindFirstChild("CurrentRooms")
				if not rooms then return end
				for _, v in ipairs(rooms:GetDescendants()) do
					if v.Name == "Seek_Arm" or v.Name == "ChandelierObstruction" then
						for _, i in ipairs(v:GetChildren()) do
							if i:IsA("BasePart") then
								SetPartCanTouch(i, false)
							end
						end
					end
				end
			else
				for i in pairs(TrackedState.touchParts) do
					local p = i.Parent
					if p and (p.Name == "Seek_Arm" or p.Name == "ChandelierObstruction") then
						SetPartCanTouch(i, true)
					end
				end
			end
		end,
	})

	BypassEntityBox:AddToggle("FigureHearing", {
		Text = "Anti Figure Hearing",
		Default = false,
		Callback = function(Value)
			RefreshNamecallGuard()
			local crouch = RemotesFolder and RemotesFolder:FindFirstChild("Crouch")
			if crouch and crouch:IsA("RemoteEvent") then
				crouch:FireServer(Value and true or false)
			end
		end,
	})

	BypassEntityBox:AddToggle("AntiLag", {
		Text = "Anti Lag",
		Default = false,
		Callback = function(Value)
			if Value then
				local rooms = workspace:FindFirstChild("CurrentRooms")
				if not rooms then return end
				for _, v in ipairs(rooms:GetDescendants()) do
					if v:IsA("BasePart") then
						if v:GetAttribute("Mat") == nil then
							v:SetAttribute("Mat", v.Material)
						end
						v.Material = Enum.Material.Plastic
						TrackedState.matParts[v] = true
					end
				end
			else
				for v in pairs(TrackedState.matParts) do
					if v.Parent then
						local oldMat = v:GetAttribute("Mat")
						if oldMat ~= nil then
							v.Material = oldMat
							v:SetAttribute("Mat", nil)
						end
					end
				end
				table.clear(TrackedState.matParts)
			end
		end,
	})

	ReachBox:AddToggle("PromptReach", {
		Text = "Prompt Reach",
		Default = false,
		Callback = function(Value)
			for v in pairs(TrackedState.prompts) do
				if v.Parent then
					if Value then
						if v:GetAttribute("Range") == nil then
							v:SetAttribute("Range", v.MaxActivationDistance)
						end
						v.MaxActivationDistance = (tonumber(v:GetAttribute("Range")) or v.MaxActivationDistance) * 2
					else
						local oldRange = v:GetAttribute("Range")
						if type(oldRange) == "number" then
							v.MaxActivationDistance = oldRange
							v:SetAttribute("Range", nil)
						end
					end
				end
			end
		end,
	})

	ReachBox:AddToggle("PromptClip", {
		Text = "Prompt Clip",
		Default = false,
		Callback = function(Value)
			for v in pairs(TrackedState.prompts) do
				if v.Parent then
					if Value then
						if v:GetAttribute("Clip") == nil then
							v:SetAttribute("Clip", v.RequiresLineOfSight)
						end
						v.RequiresLineOfSight = false
					else
						local oldClip = v:GetAttribute("Clip")
						if oldClip ~= nil then
							v.RequiresLineOfSight = (oldClip == true)
							v:SetAttribute("Clip", nil)
						end
					end
				end
			end
		end,
	})

	ReachBox:AddToggle("DoorReach", { Text = "Door Reach", Default = false })

	local PlayerColor = Color3.fromRGB(150, 150, 150)
	local PlayerESPLabels = setmetatable({}, { __mode = "k" })
	local PlayerESPNames = setmetatable({}, { __mode = "k" })

	local function GetPlayerNamesList(): { string }
		local list = {}
		for _, v in ipairs(Players:GetPlayers()) do
			if v ~= LocalPlayer then
				table.insert(list, v.Name)
			end
		end
		table.sort(list)
		return list
	end

	local function RefreshPlayersESP()
		if not (Toggles.Player and Toggles.Player.Value) then return end
		for _, v in ipairs(Players:GetPlayers()) do
			if v ~= LocalPlayer and v.Character then
				local pHum = v.Character:FindFirstChildOfClass("Humanoid")
				local enabled = (not ESPHooks.IsItemEnabled) or ESPHooks.IsItemEnabled("Player", v.Name)
				if enabled and pHum and pHum.Health > 0 and pHum.MaxHealth > 0 then
					local txt = v.Name .. " [" .. math.floor((pHum.Health / pHum.MaxHealth) * 100) .. "%]"
					local prevTxt = PlayerESPLabels[v.Character]
					PlayerESPNames[v.Character] = v.Name
					if prevTxt ~= txt then
						PlayerESPLabels[v.Character] = txt
						if prevTxt ~= nil and typeof(ESPLibrary.UpdateESP) == "function" then
							ESPLibrary:UpdateESP(v.Character, txt, PlayerColor)
						else
							AddESP(v.Character, txt, PlayerColor)
						end
					end
					if ESPHooks.SyncPartCustomStyle then
						ESPHooks.SyncPartCustomStyle("Player", v.Character, v.Name)
					end
				elseif PlayerESPLabels[v.Character] ~= nil then
					PlayerESPLabels[v.Character] = nil
					PlayerESPNames[v.Character] = nil
					if ESPHooks.ClearPartCustomStyle then
						ESPHooks.ClearPartCustomStyle(v.Character)
					end
					ESPLibrary:RemoveESP(v.Character)
				end
			end
		end
	end
	ESPHooks.RefreshPlayers = RefreshPlayersESP

	local playerFilterDD: any = nil
	local function SyncPlayerDropdownList()
		if playerFilterDD and playerFilterDD.UpdateItemsList then
			playerFilterDD.UpdateItemsList(GetPlayerNamesList())
		end
	end

	table.insert(Connections, Players.PlayerAdded:Connect(function()
		task.defer(SyncPlayerDropdownList)
	end))
	table.insert(Connections, Players.PlayerRemoving:Connect(function(plr)
		if plr.Character and PlayerESPLabels[plr.Character] ~= nil then
			PlayerESPLabels[plr.Character] = nil
			PlayerESPNames[plr.Character] = nil
			if ESPHooks.ClearPartCustomStyle then
				ESPHooks.ClearPartCustomStyle(plr.Character)
			end
			ESPLibrary:RemoveESP(plr.Character)
		end
		task.defer(SyncPlayerDropdownList)
	end))

	ESPBox:AddToggle("Player", {
		Text = "Player",
		Default = false,
		Callback = function(Value)
			for char in pairs(PlayerESPLabels) do
				if ESPHooks.ClearPartCustomStyle then
					ESPHooks.ClearPartCustomStyle(char)
				end
				ESPLibrary:RemoveESP(char)
			end
			table.clear(PlayerESPLabels)
			table.clear(PlayerESPNames)
			if Value then
				RefreshPlayersESP()
			end
		end,
	}):AddColorPicker("ColorPicker99", {
		Default = PlayerColor,
		Title = "Player ESP Color",
		Callback = function(Value)
			PlayerColor = Value
			if Toggles.Player and Toggles.Player.Value then
				for char in pairs(PlayerESPLabels) do
					if typeof(ESPLibrary.UpdateESP) == "function" then
						ESPLibrary:UpdateESP(char, nil, PlayerColor)
					end
				end
			end
		end,
	})
	playerFilterDD = ESPHooks.CreateDualDropdowns(ESPBox, {
		catKey = "Player",
		itemsId = "ESP_Player_Items",
		stylesId = "ESP_Player_Styles",
		itemList = GetPlayerNamesList(),
		onItemsChanged = RefreshPlayersESP,
		onStylesChanged = function()
			for char, pName in pairs(PlayerESPNames) do
				if ESPHooks.SyncPartCustomStyle then
					ESPHooks.SyncPartCustomStyle("Player", char, pName)
				end
			end
		end,
	})

	BypassBox:AddDivider()
	BypassBox:AddLabel("Infinite Crucifix Only Works on A-60, A-120, Rush, Ambush. Have a chance to fail", true)
	BypassBox:AddToggle("InfCrucifix", { Text = "Infinite Crucifix", Risky = true })
	BypassBox:AddDivider()

	local Stored: { [ProximityPrompt]: boolean } = {}
	local Names = {
		Lock = true,
		ChestBoxLocked = true,
		Cellar = true,
		Chest_Vine = true,
		CuttableVines = true,
		SkullLock = true,
		Toolbox_Locked = true,
		Lock1 = true,
		Lock2 = true,
	}

	local function IsInfItemTarget(prompt: Instance): boolean
		if not prompt or not prompt:IsA("ProximityPrompt") then return false end
		if prompt.Name == "FusesPrompt" then return true end
		local parent = prompt.Parent
		if not parent then return false end
		local parentName = parent.Name
		local grandParentName = parent.Parent and parent.Parent.Name
		if Names[parentName] or (grandParentName and Names[grandParentName]) then return true end
		if grandParentName == "Locker_Small_Locked" then return true end
		return false
	end

	local function RestorePrompt(Prompt: ProximityPrompt?)
		if not Prompt then return end
		if Prompt.Parent then
			local ExistingPrompt = Prompt.Parent:FindFirstChild("InfPrompt")
			if ExistingPrompt then ExistingPrompt:Destroy() end
		end
		Prompt:SetAttribute("InfItems", nil)
		Prompt:SetAttribute("Tool", nil)
		Prompt:SetAttribute("InfTime", nil)
		Prompt.Enabled = true
		Prompt.ClickablePrompt = true
	end

	local function InfPrompt(Prompt: ProximityPrompt)
		if not Prompt or not Prompt.Parent then return end
		if not Prompt:GetAttribute("InfItems") and not Prompt.Enabled then return end
		local Char = LocalPlayer.Character
		if not Char then return end
		local RootPart = Char:FindFirstChild("HumanoidRootPart")
		if not RootPart then return end

		local Tool = Char:FindFirstChild("Lockpick") or Char:FindFirstChild("SkeletonKey") or Char:FindFirstChild("Shears")
		local Name = Tool and Tool.Name
		local targetPos = GetPromptPosition(Prompt)
		local Dist = targetPos and GetDistanceToPlayer(targetPos) or 999

		if Tool and Name and Dist <= (Prompt.MaxActivationDistance + 5) then
			if Prompt:GetAttribute("InfItems") and Prompt:GetAttribute("Tool") ~= Name then
				RestorePrompt(Prompt)
			end
			if Prompt:GetAttribute("InfItems") then
				local startTime = tonumber(Prompt:GetAttribute("InfTime")) or 0
				if (tick() - startTime > 8) or (Dist > Prompt.MaxActivationDistance + 7) then
					RestorePrompt(Prompt)
				end
				return
			end
			if not Prompt:GetAttribute("InfItems") then
				Prompt.Enabled = false
				Prompt:SetAttribute("InfItems", true)
				Prompt:SetAttribute("Tool", Name)
				Prompt:SetAttribute("InfTime", tick())
				Prompt.ClickablePrompt = false

				local Clone = Prompt:Clone()
				Clone.Name = "InfPrompt"
				Clone.MaxActivationDistance = Prompt.MaxActivationDistance
				Clone.Parent = Prompt.Parent
				Clone.Enabled = true
				Clone.ClickablePrompt = true

				local Con: RBXScriptConnection? = nil
				local ConEnded: RBXScriptConnection? = nil
				local function Cleanup()
					if Con then Con:Disconnect(); Con = nil end
					if ConEnded then ConEnded:Disconnect(); ConEnded = nil end
					RestorePrompt(Prompt)
				end

				ConEnded = Clone.PromptButtonHoldEnded:Connect(function()
					task.delay(0.15, function()
						if Clone and Clone.Parent then Cleanup() end
					end)
				end)

				Con = Clone.Triggered:Connect(function()
					if ConEnded then ConEnded:Disconnect(); ConEnded = nil end
					if Con then Con:Disconnect(); Con = nil end
					if Clone and Clone.Parent then Clone:Destroy() end
					local dropRemote = RemotesFolder and RemotesFolder:FindFirstChild("DropItem")
					if Char:FindFirstChild(Name) and dropRemote and dropRemote:IsA("RemoteEvent") then
						task.spawn(function()
							local Drop: Instance? = nil
							local StartTime = tick()
							repeat
								dropRemote:FireServer(Tool)
								task.wait(0.01)
								local ClosestDist = 15
								local drops = workspace:FindFirstChild("Drops")
								if drops then
									for _, v in ipairs(drops:GetChildren()) do
										if v.Name == Name and v:IsA("PVInstance") then
											local d = GetDistanceToPlayer(v:GetPivot().Position)
											if d < ClosestDist then
												ClosestDist = d
												Drop = v
											end
										end
									end
								end
							until Drop or not Char:FindFirstChild(Name) or (tick() - StartTime) > 2.5

							local firePromptFunc = Firepp or fireproximityprompt
							if Name == "Shears" then
								if firePromptFunc then pcall(firePromptFunc, Prompt) end
								if Drop then
									local DropPrompt = Drop:FindFirstChildWhichIsA("ProximityPrompt", true)
									if DropPrompt and firePromptFunc then pcall(firePromptFunc, DropPrompt) end
								end
							else
								if Drop then
									local DropPrompt = Drop:FindFirstChildWhichIsA("ProximityPrompt", true)
									if DropPrompt and firePromptFunc then pcall(firePromptFunc, DropPrompt) end
								end
								if firePromptFunc then pcall(firePromptFunc, Prompt) end
							end
							RestorePrompt(Prompt)
						end)
					else
						RestorePrompt(Prompt)
					end
				end)
			end
		else
			if Prompt:GetAttribute("InfItems") then RestorePrompt(Prompt) end
		end
	end

	BypassBox:AddToggle("InfItems", {
		Text = "Infinite Items",
		Default = false,
		Callback = function(Value)
			table.clear(Stored)
			local rooms = workspace:FindFirstChild("CurrentRooms")
			if not rooms then return end
			if Value then
				for v in pairs(TrackedState.prompts) do
					if v.Parent and v:IsDescendantOf(rooms) and IsInfItemTarget(v) then
						Stored[v] = true
					end
				end
			else
				for Prompt in pairs(TrackedState.prompts) do
					if Prompt.Parent and Prompt:GetAttribute("InfItems") then
						RestorePrompt(Prompt)
					end
				end
			end
		end,
	})
	BypassBox:AddLabel("If Infinite Items doesn't work with Auto-Interact (R), it will work with the default game bind (E). Just keep tapping it", true)

	local OrigMouseIcon = UserInputService.MouseIcon
	local OrigMouseIconEnabled = UserInputService.MouseIconEnabled
	local OrigMouseBehavior = UserInputService.MouseBehavior
	local MenuWasOpen = false
	local MenuOpenCached = false

	if HookMeta and CheckCaller then
		local wrap = (typeof(newcclosure) == "function") and newcclosure or function(f) return f end
		local OldNewindex
		OldNewindex = HookMeta(game, "__newindex", wrap(function(Self, Key, Value)
			if MenuOpenCached and Self == UserInputService and not HubUnloaded and not Library.Unloaded and not CheckCaller() then
				local useCustom = Toggles.ShowCustomCursor and Toggles.ShowCustomCursor.Value
				if Key == "MouseBehavior" then
					return OldNewindex(Self, Key, Enum.MouseBehavior.Default)
				elseif Key == "MouseIconEnabled" then
					return OldNewindex(Self, Key, not useCustom)
				elseif Key == "MouseIcon" then
					OrigMouseIcon = Value
					if not useCustom then
						return OldNewindex(Self, Key, "")
					end
				end
			end
			return OldNewindex(Self, Key, Value)
		end))
	end

	local InfParams = RaycastParams.new()
	InfParams.FilterType = Enum.RaycastFilterType.Exclude

	local GODMODE_COL_SIZE = Vector3.new(1, 1, 1)
	local GODMODE_CROUCH_SIZE = Vector3.new(1, 0.2, 1)
	local ZERO_CF = CFrame.new(0, 0, 0)
	local FLAT_MASK = Vector3.new(1, 0, 1)
	local MAX_FORCE_VEC = Vector3.new(math.huge, math.huge, math.huge)
	local NO_ACC_PROPS = PhysicalProperties.new(100, 0.1, 0.1, 0.1, 0.1)

	local MinecartESPSuppress = {
		active = false,
		savedMaxDist = 999999,
		savedMode = "Highlight/Text",
		savedTracers = false,
		savedArrows = true,
	}

	local function UpdateMinecartESPSuppression(inMinecart: boolean)
		if inMinecart == MinecartESPSuppress.active then
			return
		end
		if inMinecart then
			MinecartESPSuppress.active = true
			if ESPLibrary and ESPLibrary.Settings then
				MinecartESPSuppress.savedMaxDist = ESPLibrary.Settings.MaxDistance or 999999
				MinecartESPSuppress.savedMode = ESPLibrary.Settings.ESPMode or "Highlight/Text"
				MinecartESPSuppress.savedTracers = ESPLibrary.Settings.Tracers == true
				MinecartESPSuppress.savedArrows = ESPLibrary.Settings.Arrows ~= false
				ESPLibrary.Settings.MaxDistance = 0
				ESPLibrary.Settings.Tracers = false
				ESPLibrary.Settings.Arrows = false
				ESPLibrary:SetESPMode("None")
			end
		else
			MinecartESPSuppress.active = false
			if ESPLibrary and ESPLibrary.Settings then
				ESPLibrary.Settings.MaxDistance = MinecartESPSuppress.savedMaxDist or 999999
				if Toggles.ShowTracers then
					ESPLibrary.Settings.Tracers = Toggles.ShowTracers.Value
				else
					ESPLibrary.Settings.Tracers = MinecartESPSuppress.savedTracers
				end
				ESPLibrary.Settings.Arrows = MinecartESPSuppress.savedArrows
				local restoreMode = (Options.SetESPMode and Options.SetESPMode.Value) or MinecartESPSuppress.savedMode or "Highlight/Text"
				ESPLibrary:SetESPMode(restoreMode)
			end
		end
	end

	local AutoAnchorSolver = 0
	local AnchorState = { invoking = false, startedAt = 0 }
	local NotifyCode = 0
	local AutoLibTimer = 0
	local InfItemsDelay = 0
	local PlayerESP = 0
	local DoorReach = 0
	local FullBrightRoomTimer = 0
	local infCrucifixBusy = false
	local LastAutoKeyState = false
	local LastNoclipKeyState = false
	local LastThirdpersonKeyState = false
	local LastAntiCheatManKeyState = false

	if LocalPlayer.Character then
		CaptureGodmodeBaseline(LocalPlayer.Character)
		TrackCharParts(LocalPlayer.Character)
		BindJumpTracker(LocalPlayer.Character)
		ClimbCtrl.Bind(LocalPlayer.Character)
	end

	table.insert(Connections, LocalPlayer.CharacterAdded:Connect(function(newChar)
		ResetGodmodeBaseline()
		AutoMinecartCtrl.Reset()
		AutoRoomsCtrl.ResetPath()
		ControlsMoveOverride.Reset()
		ClientBypass.hasteChecked = false
		ClientBypass.cachedEyeMain = nil
		ClientBypass.cachedEyeInput = nil
		AnchorState.invoking = false
		AnchorState.startedAt = 0
		CollisionClone = nil
		OldAccel = nil
		TrackedState.oldAccelSaved = false
		if newChar then
			params.FilterDescendantsInstances = { newChar }
			CaptureGodmodeBaseline(newChar)
			TrackCharParts(newChar)
			ClimbCtrl.Bind(newChar)
			task.spawn(BindJumpTracker, newChar)
		end
		task.wait(1.5)
		if HubUnloaded or Library.Unloaded then return end
		ClientBypass.PruneDeadHooks()
		local char = LocalPlayer.Character
		if char then
			local pg = LocalPlayer:WaitForChild("PlayerGui", 5)
			local mui = pg and pg:WaitForChild("MainUI", 5)
			local init = mui and mui:WaitForChild("Initiator", 5)
			local mg = init and init:WaitForChild("Main_Game", 5)
			if mg then
				MainGame = mg
				RemoteListener = MainGame:WaitForChild("RemoteListener", 5)
				if RemoteListener then
					RemoteListener:WaitForChild("Modules", 5)
				end
				if Toggles.NoScenes and Toggles.NoScenes.Value then
					ClientBypass.ApplyNoScenes(true)
				end
				if Require and MainGame:IsA("ModuleScript") then
					pcall(function() RequiredMainGame = Require(MainGame) end)
					HookScreechCamera(RequiredMainGame)
					ClientBypass.HookCamShaker(RequiredMainGame)
					ClientBypass.HookSendRunnerNodes()
					ClientBypass.HookSkipCutscene()
					ClientBypass.HookGimmickLighting()
					if ArchivesCtrl.InstallHooks then
						ArchivesCtrl.InstallHooks()
					end
				end
				if Toggles.Dread and Toggles.Dread.Value then
					ClientBypass.ApplyDread(true)
				end
				if Toggles.AntiHaste and Toggles.AntiHaste.Value then
					ClientBypass.ApplyHaste(true)
				end
				if Toggles.Screech and Toggles.Screech.Value then
					ClientBypass.ApplyScreech(true)
				end
				if IsA90Bypassed() then
					ClientBypass.ApplyA90(true)
				end
				if Toggles.AntiTimothy and Toggles.AntiTimothy.Value then
					ClientBypass.ApplyTimothy(true)
				end
				if Toggles.AntiHide and Toggles.AntiHide.Value then
					ClientBypass.ApplyHide(true)
				end
				if Toggles.AntiPortrait and Toggles.AntiPortrait.Value then
					ClientBypass.ApplyPortrait(true)
				end
				if Toggles.BypassSurgeDamage and Toggles.BypassSurgeDamage.Value then
					ClientBypass.ApplySurge(true)
				end
				if Toggles.AntiSeekFlood and Toggles.AntiSeekFlood.Value then
					WaterBypass.SetEnabled(true)
				end
			end
			params.FilterDescendantsInstances = { char }
			CaptureGodmodeBaseline(char)
			if char ~= newChar then
				TrackCharParts(char)
				BindJumpTracker(char)
				ClimbCtrl.Bind(char)
			end
			if Toggles.NoAcc and Toggles.NoAcc.Value then
				local hrp = char:FindFirstChild("HumanoidRootPart")
				if hrp and hrp:IsA("BasePart") then
					OldAccel = hrp.CustomPhysicalProperties
					TrackedState.oldAccelSaved = true
				end
			end
			if Toggles.BypassSpeed and Toggles.BypassSpeed.Value then
				EnsureCollisionClone(char)
			end

			if Toggles.Jamming and Toggles.Jamming.Value then
				local liveMods = ReplicatedStorage:FindFirstChild("LiveModifiers")
				if liveMods and liveMods:FindFirstChild("Jammin") then
					local health = MainGame and MainGame:FindFirstChild("Health")
					local jam = health and health:FindFirstChild("Jam")
					if jam and jam:IsA("Sound") then jam.Playing = false end
					local mainSnd = SoundService:FindFirstChild("Main")
					local jamming = mainSnd and mainSnd:FindFirstChild("Jamming")
					if jamming and jamming:IsA("SoundEffect") then jamming.Enabled = false end
				end
			end

			if Toggles.Godmode and Toggles.Godmode.Value and RemotesFolder and RemotesFolder.Name ~= "RemotesFolder" then
				local col = char:FindFirstChild("Collision")
				if col and col:IsA("BasePart") then col.Position -= Vector3.new(0, 4, 0) end
			end
		end

		if Toggles.Halt and Toggles.Halt.Value then
			ClientBypass.ApplyEntityModule("Shade", "Halt", true)
		end
		if Toggles.AntiGlitch and Toggles.AntiGlitch.Value then
			ClientBypass.ApplyEntityModule("Glitch", "AntiGlitch", true)
		end
		if Toggles.AntiVoid and Toggles.AntiVoid.Value then
			ClientBypass.ApplyEntityModule("Void", "AntiVoid", true)
		end
	end))

	table.insert(Connections, RunService.RenderStepped:Connect(function(dt)
		if HubUnloaded or Library.Unloaded then return end

		local menuOpen = (Library.Toggled == true)
		MenuOpenCached = menuOpen
		local useCustomCursor = Toggles.ShowCustomCursor and Toggles.ShowCustomCursor.Value
		if menuOpen then
			if not MenuWasOpen then
				MenuWasOpen = true
				OrigMouseBehavior = UserInputService.MouseBehavior
				OrigMouseIconEnabled = UserInputService.MouseIconEnabled
				if UserInputService.MouseIcon ~= "" then
					OrigMouseIcon = UserInputService.MouseIcon
				end
			end
			if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			end
			if useCustomCursor then
				if UserInputService.MouseIconEnabled then
					UserInputService.MouseIconEnabled = false
				end
			else
				if not UserInputService.MouseIconEnabled then
					UserInputService.MouseIconEnabled = true
				end
				if UserInputService.MouseIcon ~= "" then
					UserInputService.MouseIcon = ""
				end
			end
		elseif MenuWasOpen then
			MenuWasOpen = false
			if ESPHooks.ClosePopups then
				ESPHooks.ClosePopups()
			end
			UserInputService.MouseIcon = OrigMouseIcon or "rbxassetid://2833720882"
			UserInputService.MouseIconEnabled = (OrigMouseIconEnabled ~= nil) and OrigMouseIconEnabled or false
			UserInputService.MouseBehavior = OrigMouseBehavior or Enum.MouseBehavior.LockCenter
		end

		if Camera ~= workspace.CurrentCamera then
			Camera = workspace.CurrentCamera
		end

		if Toggles.NoFog.Value then
			if Lighting.FogEnd < 100000 then
				Lighting.FogEnd = 100000
			end
			if Lighting.FogStart < 100000 then
				Lighting.FogStart = 100000
			end
			for v in pairs(LightingState.cachedAtmospheres) do
				if v.Parent then
					if v.Density ~= 0 then
						if v:GetAttribute("OldDensity") == nil then v:SetAttribute("OldDensity", v.Density) end
						v.Density = 0
					end
					if v.Haze ~= 0 then
						if v:GetAttribute("OldHaze") == nil then v:SetAttribute("OldHaze", v.Haze) end
						v.Haze = 0
					end
					if v.Glare ~= 0 then
						if v:GetAttribute("OldGlare") == nil then v:SetAttribute("OldGlare", v.Glare) end
						v.Glare = 0
					end
				end
			end
			for child in pairs(CameraFogTargets.cc) do
				if child.Parent and child.Enabled then
					if child:GetAttribute("OldCCEnabled") == nil then
						child:SetAttribute("OldCCEnabled", true)
					end
					child.Enabled = false
				end
			end
			for child in pairs(CameraFogTargets.atmos) do
				if child.Parent then
					if child.Density ~= 0 then
						if child:GetAttribute("OldDensity") == nil then child:SetAttribute("OldDensity", child.Density) end
						child.Density = 0
					end
					if child.Haze ~= 0 then
						if child:GetAttribute("OldHaze") == nil then child:SetAttribute("OldHaze", child.Haze) end
						child.Haze = 0
					end
					if child.Glare ~= 0 then
						if child:GetAttribute("OldGlare") == nil then child:SetAttribute("OldGlare", child.Glare) end
						child.Glare = 0
					end
				end
			end
			for smoke in pairs(CameraFogTargets.smoke) do
				if smoke.Parent then
					if smoke:GetAttribute("OldEnabled") == nil then
						smoke:SetAttribute("OldEnabled", smoke.Enabled)
					end
					if smoke.Enabled then
						smoke.Enabled = false
						smoke:Clear()
					end
				end
			end
		end

		if Toggles.FullBright.Value then
			if Lighting.Ambient ~= WHITE_COLOR then
				Lighting.Ambient = WHITE_COLOR
			end
			if Lighting.OutdoorAmbient ~= WHITE_COLOR then
				Lighting.OutdoorAmbient = WHITE_COLOR
			end
			if Lighting.Brightness ~= 2 then
				Lighting.Brightness = 2
			end
			if Lighting.GlobalShadows then
				Lighting.GlobalShadows = false
			end
		end

		if LocalPlayer:GetAttribute("Alive") == false then
			ControlsMoveOverride.SetRooms(nil)
			ControlsMoveOverride.SetMinecart(nil)
			return
		end

		local char = LocalPlayer.Character
		if not char then return end

		if Toggles.EnableClimbingSpeed and Toggles.EnableClimbingSpeed.Value and char:GetAttribute("Climbing") == true then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum and hum.WalkSpeed ~= Options.ClimbingSpeed.Value then
				hum.WalkSpeed = Options.ClimbingSpeed.Value
			end
		end

		if Camera then
			local inMinigame = ArchivesCtrl.IsInMinigameOrCutscene and ArchivesCtrl.IsInMinigameOrCutscene()

			if Toggles.ThirdPerson.Value then
				if inMinigame then
					RestoreThirdPersonVisuals(char)
				else
					Camera.CFrame = Camera.CFrame * CFrame.new(Options.X.Value, Options.Y.Value, Options.Z.Value)
					for v in pairs(CharHeadParts) do
						if v.Parent then
							if v:GetAttribute("NovaOrigTrans") == nil then
								v:SetAttribute("NovaOrigTrans", v.Transparency)
							end
							v.Transparency = 0
							v.LocalTransparencyModifier = 0
						end
					end
				end
			end

			local targetFOV = Options.FOV.Value
			if not inMinigame then
				if targetFOV ~= 70 then
					if RequiredMainGame then
						RequiredMainGame.fovtarget = targetFOV
						RequiredMainGame.fovspring = targetFOV
					end
					ClientBypass.lastFOV = targetFOV
					if Camera.FieldOfView ~= targetFOV then
						Camera.FieldOfView = targetFOV
					end
				elseif ClientBypass.lastFOV ~= 70 then
					if RequiredMainGame then
						RequiredMainGame.fovtarget = 70
						RequiredMainGame.fovspring = 70
					end
					ClientBypass.lastFOV = 70
					Camera.FieldOfView = 70
				end
			end

			if Toggles.Freecam.Value then
				local hrp = char:FindFirstChild("HumanoidRootPart")
				local hum = char:FindFirstChildOfClass("Humanoid")
				if hrp and hrp:IsA("BasePart") and not hrp.Anchored then hrp.Anchored = true end
				local fcPartInst = workspace:FindFirstChild("FreecamPart")
				local fcPart: BasePart
				if fcPartInst and fcPartInst:IsA("BasePart") then
					fcPart = fcPartInst
				else
					local created = Instance.new("Part")
					created.Name = "FreecamPart"
					created.Size = Vector3.new(0.01, 0.01, 0.01)
					created.Transparency = 1
					created.CanCollide = false
					created.Anchored = true
					created.CFrame = Camera.CFrame
					created.Parent = workspace
					fcPart = created
					LocalPlayer:SetAttribute("fc_om", LocalPlayer.CameraMinZoomDistance)
					LocalPlayer:SetAttribute("fc_ox", LocalPlayer.CameraMaxZoomDistance)
					LocalPlayer.CameraMinZoomDistance = 0
					LocalPlayer.CameraMaxZoomDistance = 0
					local rx, ry = Camera.CFrame:ToOrientation()
					LocalPlayer:SetAttribute("fc_p", math.deg(rx))
					LocalPlayer:SetAttribute("fc_y", math.deg(ry))
				end
				if UserInputService:GetFocusedTextBox() == nil then
					local delta = UserInputService:GetMouseDelta()
					local sensitivity = UserInputService.KeyboardEnabled and 0.3 or 0.6
					local pitch = math.clamp((tonumber(LocalPlayer:GetAttribute("fc_p")) or 0) - (delta.Y * sensitivity), -80, 80)
					local yaw = (tonumber(LocalPlayer:GetAttribute("fc_y")) or 0) - (delta.X * sensitivity)
					LocalPlayer:SetAttribute("fc_p", pitch)
					LocalPlayer:SetAttribute("fc_y", yaw)
					fcPart.CFrame = CFrame.new(fcPart.Position) * CFrame.fromOrientation(math.rad(pitch), math.rad(yaw), 0)
				end
				Camera.CFrame = fcPart.CFrame
				Camera.Focus = Camera.CFrame * CFrame.new(0, 0, -10)
				if hum and hum.MoveDirection.Magnitude > 0 then
					local speed = 75
					local localMove = Camera.CFrame:VectorToObjectSpace(hum.MoveDirection)
					local finalMove = (Camera.CFrame.RightVector * localMove.X) + (Camera.CFrame.LookVector * -localMove.Z)
					fcPart.Position = fcPart.Position + (finalMove * speed * dt)
				end
			end
		end

		if Toggles.NoCamShake.Value and RequiredMainGame then
			RequiredMainGame.csgo = ZERO_CF
		end

		if ShouldForceLookDown() then
			SendLookDownReplication(char)
		end

		if AutoRoomsActive then
			local hum = char:FindFirstChildOfClass("Humanoid")
			local hrp = char:FindFirstChild("HumanoidRootPart")
			if hum and hrp and hrp:IsA("BasePart") then
				AutoRoomsCtrl.RenderStep(char, hrp, hum)
			end
		end
	end))

	table.insert(Connections, RunService.Heartbeat:Connect(function(dt)
		if HubUnloaded or Library.Unloaded then return end

		local inMinecart = Camera ~= nil and (Camera:FindFirstChild("MinecartRig") ~= nil or Camera:FindFirstChild("MinecartRigOld") ~= nil)
		UpdateMinecartESPSuppression(inMinecart)

		if ESPHooks.ApplyCustomStylesStep then
			task.defer(ESPHooks.ApplyCustomStylesStep)
		end

		NotifyCode += dt
		AutoLibTimer += dt
		AutoAnchorSolver += dt
		InfItemsDelay += dt
		PlayerESP += dt
		DoorReach += dt
		FullBrightRoomTimer += dt

		if Toggles.FullBright.Value and FullBrightRoomTimer >= 0.5 then
			FullBrightRoomTimer = 0
			ApplyFullBrightRooms()
		end

		if Options.AutoInteractKeybind and Toggles.AutoInteract then
			local state = Options.AutoInteractKeybind:GetState()
			if state ~= LastAutoKeyState then
				LastAutoKeyState = state
				if Toggles.AutoInteract.Value ~= state then
					Toggles.AutoInteract:SetValue(state)
				end
			end
		end

		if Options.NoclipKeybind and Toggles.NoClip then
			local state = Options.NoclipKeybind:GetState()
			if state ~= LastNoclipKeyState then
				LastNoclipKeyState = state
				if Toggles.NoClip.Value ~= state then
					Toggles.NoClip:SetValue(state)
				end
			end
		end

		if Options.ThirdpersonKeybind and Toggles.ThirdPerson then
			local state = Options.ThirdpersonKeybind:GetState()
			if state ~= LastThirdpersonKeyState then
				LastThirdpersonKeyState = state
				if Toggles.ThirdPerson.Value ~= state then
					Toggles.ThirdPerson:SetValue(state)
				end
			end
		end

		if Options.AntiCheatMan and Toggles.AntiCheatMani then
			local state = Options.AntiCheatMan:GetState()
			if state ~= LastAntiCheatManKeyState then
				LastAntiCheatManKeyState = state
				if Toggles.AntiCheatMani.Value ~= state then
					Toggles.AntiCheatMani:SetValue(state)
				end
			end
		end

		if not LocalPlayer:GetAttribute("Alive") then
			if AutoRoomsActive then
				AutoRoomsCtrl.ResetPath()
				ControlsMoveOverride.SetRooms(nil)
			end
			if Toggles.AutoMinecart and Toggles.AutoMinecart.Value then
				AutoMinecartCtrl.Stop()
			end
			if Toggles.InfRevive and Toggles.InfRevive.Value and RemotesFolder then
				local rev = RemotesFolder:FindFirstChild("Revive")
				if rev and rev:IsA("RemoteEvent") then
					rev:FireServer()
				end
			end
			if CollisionClone and not CollisionClone.Parent then
				CollisionClone = nil
			end
			return
		end

		local char = LocalPlayer.Character
		if not char then return end
		local hum = char:FindFirstChildOfClass("Humanoid")
		local hrpInst = char:FindFirstChild("HumanoidRootPart")
		local hrp: BasePart? = (hrpInst and hrpInst:IsA("BasePart")) and hrpInst or nil

		if hum then
			local isClimbing = char:GetAttribute("Climbing") == true
			if not isClimbing and Toggles.EnableMovementSpeed.Value then
				if hum.WalkSpeed ~= Options.MovementSpeed.Value then
					hum.WalkSpeed = Options.MovementSpeed.Value
				end
			elseif isClimbing and Toggles.EnableClimbingSpeed.Value then
				if ClimbCtrl.preClimbWalkSpeed == nil then
					ClimbCtrl.preClimbWalkSpeed = hum.WalkSpeed
				end
				if hum.WalkSpeed ~= Options.ClimbingSpeed.Value then
					hum.WalkSpeed = Options.ClimbingSpeed.Value
				end
			end
		end

		if Toggles.AutoHeartbeat and Toggles.AutoHeartbeat.Value and not (Toggles.AntiHide and Toggles.AntiHide.Value) then
			HeartbeatSolver.Step(os.clock())
		end

		if ArchivesCtrl.Step then
			ArchivesCtrl.Step(os.clock(), hrp)
		end

		if hrp and hum and ((Toggles.EnableMovementSpeed and Toggles.EnableMovementSpeed.Value)
		or (Toggles.BypassSpeed and Toggles.BypassSpeed.Value)
		or (Toggles.Godmode and Toggles.Godmode.Value)) then
			if not (Toggles.Flight and Toggles.Flight.Value)
			and not char:GetAttribute("Climbing")
			and not char:GetAttribute("Hiding")
			and not char:GetAttribute("Animating")
			and not char:GetAttribute("InCutscene")
			and not char:GetAttribute("Stunned")
			and (os.clock() - LastJumpAt) > 0.35 then
				if hum.FloorMaterial == Enum.Material.Air then
					local vel = hrp.AssemblyLinearVelocity
					if vel.Y > 1 then
						hrp.AssemblyLinearVelocity = Vector3.new(vel.X, -4, vel.Z)
					end
				end
			end
		end

		if Toggles.DeleteFigureFE.Value and next(Figures) ~= nil then
			if not IsNetworkOwner then
				Notify("Sorry your executor wont support Delete Figure Because isnetworkowner", 5)
				Toggles.DeleteFigureFE:SetValue(false)
			else
				for v in pairs(Figures) do
					if not v.Parent then
						Figures[v] = nil
					elseif not v:GetAttribute("Deleted") then
						local Root = v:FindFirstChild("Root")
						local okOwn, owned = false, false
						if Root and Root:IsA("BasePart") then
							okOwn, owned = pcall(IsNetworkOwner, Root)
						end
						if Root and Root:IsA("BasePart") and okOwn and owned then
							local bf = Root:FindFirstChild("BodyForce")
							if bf and bf:IsA("BodyForce") then
								bf.Force = Vector3.new(0, -50000, 0)
							else
								Root:PivotTo(CFrame.new(0, -50000, 0))
							end
							for _, part in ipairs(v:GetDescendants()) do
								if part:IsA("BasePart") and part.CanCollide then
									part.CanCollide = false
									part.Anchored = false
								end
							end
							if Root.Position.Y < -1000 then
								Notify("Deleted Figure Successfully", 4)
								v:SetAttribute("Deleted", true)
							end
						end
					end
				end
			end
		end

		if AnchorState.invoking and (os.clock() - AnchorState.startedAt) > 5 then
			AnchorState.invoking = false
		end

		if Toggles.AutoAnchorSolver.Value and next(Anchors) ~= nil and AutoAnchorSolver > 0.1 and not AnchorState.invoking and hrp then
			AutoAnchorSolver = 0
			local mainUI = LocalPlayer:FindFirstChild("PlayerGui") and LocalPlayer.PlayerGui:FindFirstChild("MainUI")
			local Hint = mainUI and mainUI:FindFirstChild("AnchorHintFrame")
			if Hint and Hint:IsA("GuiObject") and Hint.Visible then
				local anchorCodeLbl = Hint:FindFirstChild("AnchorCode")
				local codeLbl = Hint:FindFirstChild("Code")
				if anchorCodeLbl and anchorCodeLbl:IsA("TextLabel") and codeLbl and codeLbl:IsA("TextLabel") then
					local ID = string.gsub(anchorCodeLbl.Text, "%s+", "")
					local rawCode = string.gsub(tostring(codeLbl.Text), "%s+", "")
					local now = os.clock()
					if ID ~= "" and rawCode ~= "" then
						for v in pairs(Anchors) do
							if not v.Parent then
								Anchors[v] = nil
							elseif not v:GetAttribute("Activated") and v:IsA("PVInstance") then
								local sign = v:FindFirstChild("Sign")
								local signLbl = sign and sign:FindFirstChild("TextLabel")
								local signText = (signLbl and signLbl:IsA("TextLabel")) and string.gsub(signLbl.Text, "%s+", "") or ""
								if signText == ID then
									local Dis = (hrp.Position - v:GetPivot().Position).Magnitude
									if Dis <= 11 then
										local lastTry = AnchorCooldowns[v]
										local retryDelay = (Dis <= 8) and 1.1 or 0.35
										if not lastTry or (now - lastTry) >= retryDelay then
											local AnchorRemote = v:FindFirstChild("AnchorRemote") or v:FindFirstChildOfClass("RemoteFunction")
											if AnchorRemote and AnchorRemote:IsA("RemoteFunction") then
												local adder = tonumber(v:GetAttribute("Adder")) or 0
												local candidates = { rawCode }
												if adder ~= 0 and Dis <= 8 then
													local plusCode, minusCode = "", ""
													for i = 1, #rawCode do
														local d = tonumber(string.sub(rawCode, i, i))
														if d then
															plusCode ..= tostring(((d + adder) % 10 + 10) % 10)
															minusCode ..= tostring(((d - adder) % 10 + 10) % 10)
														end
													end
													if plusCode ~= "" and plusCode ~= rawCode then
														table.insert(candidates, plusCode)
													end
													if minusCode ~= "" and minusCode ~= rawCode and minusCode ~= plusCode then
														table.insert(candidates, minusCode)
													end
												end
												local idx = AnchorAttemptIdx[v] or 1
												if idx > #candidates then idx = 1 end
												local candidate = candidates[idx]
												AnchorCooldowns[v] = now
												AnchorState.invoking = true
												AnchorState.startedAt = now
												task.spawn(function()
													local ok, accepted = pcall(AnchorRemote.InvokeServer, AnchorRemote, candidate)
													AnchorState.invoking = false
													if HubUnloaded or Library.Unloaded then return end
													if ok and (accepted == true or v:GetAttribute("Activated") == true) then
														AnchorAttemptIdx[v] = 1
														Notify("Anchor " .. candidate, 1.5)
													elseif Dis <= 8 then
														AnchorAttemptIdx[v] = (idx % #candidates) + 1
													else
														AnchorAttemptIdx[v] = 1
													end
												end)
											end
										end
									else
										AnchorAttemptIdx[v] = 1
									end
									break
								end
							end
						end
					end
				end
			end
		end

		if Toggles.AutoMinecart and Toggles.AutoMinecart.Value and hrp then
			AutoMinecartCtrl.Step(char, hrp)
		else
			AutoMinecartCtrl.Stop()
		end

		if Toggles.InfItems.Value and InfItemsDelay > 0.15 then
			InfItemsDelay = 0
			for Prompt in pairs(Stored) do
				if not Prompt.Parent then
					Stored[Prompt] = nil
				else
					InfPrompt(Prompt)
				end
			end
		end

		if Toggles.NotifyLibraryCode.Value and NotifyCode > 5 then
			NotifyCode = 0
			if LatestRoom.Value == 50 and (Floor.Value == "Hotel" or Floor.Value == "BeforePlus" or Floor.Value == "Fools") then
				local Code = GetLibraryCode()
				if Code then
					Notify("Code " .. Code, 4)
				end
			end
		end

		if Toggles.Flight.Value and hrp and hum and Camera then
			if char:GetAttribute("Climbing") == true then
				local fv = hrp:FindFirstChild("FlightVelocity")
				if fv then fv:Destroy() end
			else
				local fvObj = hrp:FindFirstChild("FlightVelocity")
				local fv: BodyVelocity
				if fvObj and fvObj:IsA("BodyVelocity") then
					fv = fvObj
				else
					local created = Instance.new("BodyVelocity")
					created.MaxForce = MAX_FORCE_VEC
					created.Velocity = Vector3.zero
					created.Name = "FlightVelocity"
					created.P = math.huge
					created.Parent = hrp
					fv = created
				end
				if TrackedState.oldAccelSaved and hrp.CustomPhysicalProperties ~= OldAccel then
					hrp.CustomPhysicalProperties = OldAccel
				end
				local moveDir = hum.MoveDirection
				local flatLook = Camera.CFrame.LookVector * FLAT_MASK
				if flatLook.Magnitude < 0.001 then
					flatLook = Camera.CFrame.UpVector * FLAT_MASK * math.sign(-Camera.CFrame.LookVector.Y)
				end
				if flatLook.Magnitude > 0.001 then
					local flatCam = CFrame.lookAt(Vector3.zero, flatLook)
					local localInput = flatCam:VectorToObjectSpace(moveDir)
					fv.Velocity = Camera.CFrame:VectorToWorldSpace(localInput) * Options.FlightSpeed.Value
				else
					fv.Velocity = Vector3.zero
				end
			end
		end

		if Toggles.Godmode.Value and RemotesFolder then
			CaptureGodmodeBaseline(char)
			if RemotesFolder.Name == "RemotesFolder" then
				if Toggles.FigureHearing and not Toggles.FigureHearing.Value then
					GodmodeBaseline.autoCrouch = true
					Notify("Enabled Figure Hearing Automatically cause Godmode needs it", 3)
					Toggles.FigureHearing:SetValue(true)
				end
				local col = char:FindFirstChild("Collision")
				local colPart = char:FindFirstChild("CollisionPart")
				local isClimbing = char:GetAttribute("Climbing") == true

				if isClimbing then
					if hum and GodmodeBaseline.hipHeight ~= nil and hum.HipHeight ~= GodmodeBaseline.hipHeight then
						hum.HipHeight = GodmodeBaseline.hipHeight
					end
					if colPart and colPart:IsA("BasePart") and GodmodeBaseline.colPartCollide ~= nil then
						colPart.CanCollide = GodmodeBaseline.colPartCollide
					end
					if GodmodeBaseline.rootMotor and GodmodeBaseline.rootMotor.Parent and GodmodeBaseline.rootOrigC0 then
						if GodmodeBaseline.rootMotor.C0 ~= GodmodeBaseline.rootOrigC0 then
							GodmodeBaseline.rootMotor.C0 = GodmodeBaseline.rootOrigC0
						end
					end
				else
					if hum and hum.HipHeight ~= -1.5 then
						hum.HipHeight = -1.5
					end
					if GodmodeBaseline.rootMotor and GodmodeBaseline.rootMotor.Parent and GodmodeBaseline.rootOrigC0 then
						local baseHip = (GodmodeBaseline.hipHeight and GodmodeBaseline.hipHeight > 0) and GodmodeBaseline.hipHeight or 2
						local liftY = baseHip - (-1.5)
						if liftY > 0 then
							local targetC0 = CFrame.new(0, liftY, 0) * GodmodeBaseline.rootOrigC0
							if GodmodeBaseline.rootMotor.C0 ~= targetC0 then
								GodmodeBaseline.rootMotor.C0 = targetC0
							end
						end
					end
					if colPart and colPart:IsA("BasePart") and colPart.CanCollide then
						colPart.CanCollide = false
					end
					if col and col:IsA("BasePart") then
						if col.Size ~= GODMODE_COL_SIZE then
							col.Size = GODMODE_COL_SIZE
						end
						local crouch = col:FindFirstChild("CollisionCrouch")
						if crouch and crouch:IsA("BasePart") then
							if crouch.Size ~= GODMODE_CROUCH_SIZE then
								crouch.Size = GODMODE_CROUCH_SIZE
							end
							if crouch.CanCollide then
								crouch.CanCollide = false
							end
						end
					end
				end
			end
			if (Floor.Value == "Fools" or RemotesFolder.Name == "Bricks") and not Toggles.NoClip.Value then
				GodmodeBaseline.autoNoClip = true
				Toggles.NoClip:SetValue(true)
			end
		end

		if Toggles.BypassSpeed.Value and (not CollisionClone or not CollisionClone.Parent) then
			EnsureCollisionClone(char)
		end

		if Toggles.NoScenes.Value and LatestRoom.Value == 100 and (Floor.Value == "Hotel" or Floor.Value == "BeforePlus") then
			Toggles.NoScenes:SetValue(false)
		end

		if not HookMeta and Toggles.FigureHearing.Value and RemotesFolder then
			local crouch = RemotesFolder:FindFirstChild("Crouch")
			if crouch and crouch:IsA("RemoteEvent") then crouch:FireServer(true) end
		end

		if Toggles.InfCrucifix.Value and not infCrucifixBusy and not Toggles.Godmode.Value and hrp and RemotesFolder then
			local dropRemote = RemotesFolder:FindFirstChild("DropItem")
			local Tool = char:FindFirstChild("Crucifix")
			if Tool and dropRemote and dropRemote:IsA("RemoteEvent") then
				local Origin = hrp.Position
				for Entity, MaxRange in pairs(ActiveCrucifixTargets) do
					if not Entity.Parent then
						ActiveCrucifixTargets[Entity] = nil
					elseif Entity:IsA("Model") and Entity.PrimaryPart then
						local Target = Entity.PrimaryPart.Position
						local Dist = (Origin - Target).Magnitude
						if Dist < (MaxRange + 40) then
							InfParams.FilterDescendantsInstances = { char, Entity }
							local Hit = workspace:Raycast(Origin, Target - Origin, InfParams)
							if not Hit then
								infCrucifixBusy = true
								task.spawn(function()
									pcall(function()
										dropRemote:FireServer(Tool)
										local FireFunc = Firepp or fireproximityprompt
										local StartTime = tick()
										repeat
											task.wait(0.01)
											local Drops = workspace:FindFirstChild("Drops")
											local closestDrop: Instance? = nil
											local closestDist = 15
											if Drops then
												for _, d in ipairs(Drops:GetChildren()) do
													if d.Name == "Crucifix" and d:IsA("PVInstance") then
														local dist = GetDistanceToPlayer(d:GetPivot().Position)
														if dist < closestDist then
															closestDist = dist
															closestDrop = d
														end
													end
												end
											end
											local Prompt = closestDrop and closestDrop:FindFirstChildOfClass("ProximityPrompt")
											if Prompt and FireFunc then pcall(FireFunc, Prompt) end
										until char:FindFirstChild("Crucifix") or (tick() - StartTime) > 1.2 or Library.Unloaded
									end)
									infCrucifixBusy = false
								end)
								break
							end
						end
					end
				end
			end
		end

		if Toggles.AutoLibraryCode.Value and LatestRoom.Value == 50 and (Floor.Value == "Hotel" or Floor.Value == "BeforePlus" or Floor.Value == "Fools") and PL and PL:IsA("RemoteEvent") and AutoLibTimer > 0.25 then
			AutoLibTimer = 0
			local Code = GetLibraryCode()
			if Code then
				local hasBlank = string.find(Code, "_", 1, true) ~= nil
				if Toggles.BruteForceLibCode.Value and hasBlank then
					local Bruted = ""
					for i = 1, #Code do
						local ch = string.sub(Code, i, i)
						Bruted ..= (ch == "_" and tostring(math.random(0, 9)) or ch)
					end
					PL:FireServer(Bruted)
				elseif not hasBlank then
					PL:FireServer(Code)
				end
			end
		end

		if Toggles.DoorReach.Value and DoorReach > 0.2 then
			DoorReach = 0
			local Rooms = workspace:FindFirstChild("CurrentRooms")
			local Room = Rooms and Rooms:FindFirstChild(tostring(tonumber(LatestRoom.Value) or 0))
			local Door = Room and Room:FindFirstChild("Door")
			local doorObj = Door and Door:FindFirstChild("Door")
			local doorPos = GetInstancePosition(doorObj)
			if doorPos and Door and Door.Parent and Door.Parent.Name ~= "101" and GetDistanceToPlayer(doorPos) < 30 then
				local clientOpen = Door:FindFirstChild("ClientOpen")
				if clientOpen and clientOpen:IsA("RemoteEvent") then clientOpen:FireServer() end
			end
		end

		if Toggles.NoAcc.Value and not Toggles.Flight.Value and hrp then
			if hrp.CustomPhysicalProperties ~= NO_ACC_PROPS then
				hrp.CustomPhysicalProperties = NO_ACC_PROPS
			end
		end

		if Toggles.EnableJump.Value then
			if not char:GetAttribute("CanJump") then
				char:SetAttribute("CanJump", true)
			end
		end

		if Toggles.Player.Value and PlayerESP > 1 then
			PlayerESP = 0
			RefreshPlayersESP()
		end

		if Toggles.AntiAlma and Toggles.AntiAlma.Value then
			local eyeMain = ClientBypass.cachedEyeMain
			local eyeInput = ClientBypass.cachedEyeInput
			if not (eyeMain and eyeInput and eyeMain:IsDescendantOf(LocalPlayer) and eyeInput:IsDescendantOf(LocalPlayer)) then
				local pg = LocalPlayer:FindFirstChild("PlayerGui")
				local mui = pg and pg:FindFirstChild("MainUI")
				local mf = mui and mui:FindFirstChild("MainFrame")
				local esg = mf and mf:FindFirstChild("EyeStaringGame")
				local eye = esg and esg:FindFirstChild("Eye")
				local em = eye and eye:FindFirstChild("EyeMain")
				local ei = eye and eye:FindFirstChild("EyePlayerInput")
				if em and em:IsA("GuiObject") and ei and ei:IsA("GuiObject") then
					ClientBypass.cachedEyeMain = em
					ClientBypass.cachedEyeInput = ei
					eyeMain, eyeInput = em, ei
				else
					ClientBypass.cachedEyeMain = nil
					ClientBypass.cachedEyeInput = nil
					eyeMain, eyeInput = nil, nil
				end
			end
			if eyeMain and eyeInput and eyeInput.Size ~= eyeMain.Size then
				eyeInput.Size = eyeMain.Size
			end
		end

		if Toggles.AntiCheatMani.Value and hrp then
			if Options.AntiCheatManiMethod.Value == "Velocity" then
				if not Toggles.NoClip.Value then
					antiCheatForcedNoclip = true
					Toggles.NoClip:SetValue(true)
				end
				local vm = hrp:FindFirstChild("VelocityMani")
				local bv: BodyVelocity
				if vm and vm:IsA("BodyVelocity") then
					bv = vm
				else
					local created = Instance.new("BodyVelocity")
					created.Name = "VelocityMani"
					created.Parent = hrp
					bv = created
				end
				bv.Velocity = hrp.CFrame.LookVector * 2
				bv.MaxForce = MAX_FORCE_VEC
			else
				char:PivotTo(char:GetPivot() * CFrame.new(0, 0, 10000))
			end
		end

		if hrp then
			AutoCollectGoldStep(char, hrp)
		end

		if AutoRoomsActive and hrp and hum then
			AutoRoomsCtrl.HeartbeatStep(char, hrp, hum)
		end
	end))

	if HookMeta then
		local wrap = (typeof(newcclosure) == "function") and newcclosure or function(f) return f end
		local Old
		Old = HookMeta(game, "__namecall", wrap(function(Self, ...)
			if HubUnloaded or Library.Unloaded or not isNamecallNeeded or typeof(Self) ~= "Instance" then
				return Old(Self, ...)
			end
			local Method = getnamecallmethod()
			if Method == "FireServer" then
				local name = Self.Name
				if Toggles.AntiSeekFlood and Toggles.AntiSeekFlood.Value and name == "Underwater" then
					if not CheckCaller or not CheckCaller() then
						local isUnderwater = ...
						if isUnderwater == true then
							return nil
						end
					end
				end
				if Toggles.AntiClockObserve and Toggles.AntiClockObserve.Value and name == "LookedAtRemote" then
					if not CheckCaller or not CheckCaller() then
						local p = Self.Parent
						if p and (p.Name == "ArchivesClock" or CollectionService:HasTag(p, "ArchivesClock")) then
							return nil
						end
					end
				end
				if Toggles.BypassSurgeDamage and Toggles.BypassSurgeDamage.Value and (Self == RealSurge or name == "SurgeRemote") then
					return nil
				end
				if Toggles.Screech and Toggles.Screech.Value and (Self == RealScreech or name == "Screech") then
					return nil
				end
				if IsA90Bypassed() and (Self == RealA90 or name == "A90") then
					return nil
				end
				if Toggles.Dread and Toggles.Dread.Value and name == "Dread" then
					return nil
				end
				if Toggles.AntiHaste and Toggles.AntiHaste.Value and name == "Remote"
				and Self.Parent and (Self.Parent.Name == "Haste" or Self.Parent.Name == "_Haste") then
					return nil
				end
				if Toggles.Halt and Toggles.Halt.Value and name == "ShadeResult" then
					return nil
				end
				if Toggles.AntiHide and Toggles.AntiHide.Value and name == "HideMonster" then
					return nil
				end
				if Toggles.AntiPortrait and Toggles.AntiPortrait.Value and name == "TwinResync" then
					return nil
				end
				if Toggles.FigureHearing and Toggles.FigureHearing.Value and name == "Crouch" then
					return Old(Self, true, true)
				end
				if name == "MotorReplication" then
					local _, arg2 = ...
					if (not RemotesFolder or RemotesFolder.Name == "RemotesFolder") and arg2 ~= nil and (not CheckCaller or not CheckCaller()) then
						LastSeenRVM = arg2
					end
					local char = LocalPlayer.Character
					if char and not char:GetAttribute("Hiding") and ShouldForceLookDown() then
						if RemotesFolder and RemotesFolder.Name ~= "RemotesFolder" then
							return Old(Self, 0, -90, 0, false)
						end
						local rvm = arg2
						if rvm == nil then
							rvm = (RequiredMainGame and RequiredMainGame.currentrvm ~= nil and RequiredMainGame.currentrvm)
							or (LastSeenRVM ~= nil and LastSeenRVM)
							or 0
						end
						LastLookDownSentAt = os.clock()
						return Old(Self, -850, rvm)
					end
				end
				if Toggles.AntiDrones and Toggles.AntiDrones.Value then
					if (name == "WalkedInto" or name == "ShoulderChecked") and Self.Parent and Self.Parent.Name == "Drones" then
						return nil
					end
				end
				if Toggles.AntiScribbles and Toggles.AntiScribbles.Value and name == "IfYoureExploitingDeleteThis" then
					return nil
				end
				if Toggles.AntiAlma and Toggles.AntiAlma.Value and name == "AlmaChangeState"
				and Self.Parent and (Self.Parent.Name == "Alma" or Self.Parent.Name == "_DespawningAlma") then
					local stateName = ...
					if stateName == "AttackWindup" or stateName == "Attacking" or stateName == "IsInMinigame" then
						return nil
					end
				end
			end
			return Old(Self, ...)
		end))
	end

	local WatchedDescendantNames = {
		TriggerEventCollision = true,
		Seek_Arm = true,
		ChandelierObstruction = true,
		DuckBoard = true,
		SeekFloodline = true,
		SeekGuidingLight = true,
		FigureRig = true,
		FigureRagdoll = true,
		ElevatorBreaker = true,
		Snare = true,
		Lava = true,
		ScaryWall = true,
		Bridge = true,
		DoorFake = true,
		MinesAnchor = true,
		GloomEgg = true,
		GiggleCeiling = true,
		Eyes = true,
		Lookman = true,
		BackdoorLookman = true,
		TerminalRemote = true,
		LaptopRemote = true,
		ForgetMeNotVineDoors = true,
	}

	local function ShouldSkipDescendantFast(v: Instance, n: string): boolean
		return n == "ESPHighlight"
		or v:IsA("BillboardGui") or v:IsA("Highlight")
		or v:IsA("Weld") or v:IsA("WeldConstraint") or v:IsA("ManualWeld")
		or v:IsA("Motor6D") or v:IsA("Decal") or v:IsA("Texture")
		or v:IsA("Attachment") or v:IsA("Sound") or v:IsA("ParticleEmitter")
		or v:IsA("Light") or v:IsA("Beam") or v:IsA("Trail")
		or v:IsA("Animation") or v:IsA("Animator") or v:IsA("SpecialMesh")
		or v:IsA("SurfaceAppearance") or v:IsA("NoCollisionConstraint") or v:IsA("PathfindingModifier")
	end

	table.insert(Connections, workspace.DescendantAdded:Connect(function(v)
		if HubUnloaded or Library.Unloaded or not v.Parent then return end
		local n = v.Name
		if ShouldSkipDescendantFast(v, n) then
			return
		end

		if ESPHooks.OnDescendantAdded then
			ESPHooks.OnDescendantAdded(v)
		end
		if not v.Parent then return end

		if v:IsA("ProximityPrompt") then
			TrackedState.prompts[v] = true
			AutoInteractController.Track(v)
			if IsGoldPrompt(v) then
				GoldPrompts[v] = true
			end
			if ArchivesCtrl.OnPromptAdded then
				ArchivesCtrl.OnPromptAdded(v)
			end
			if Toggles.PromptClip.Value then
				if v:GetAttribute("Clip") == nil then v:SetAttribute("Clip", v.RequiresLineOfSight) end
				v.RequiresLineOfSight = false
			end
			if Toggles.PromptReach.Value then
				if v:GetAttribute("Range") == nil then v:SetAttribute("Range", v.MaxActivationDistance) end
				v.MaxActivationDistance = (tonumber(v:GetAttribute("Range")) or v.MaxActivationDistance) * 2
			end
			if Toggles.InstaInteract.Value then
				if v:GetAttribute("Duration") == nil then v:SetAttribute("Duration", v.HoldDuration) end
				v.HoldDuration = 0
			end
			if Toggles.InfItems.Value and IsInfItemTarget(v) then
				Stored[v] = true
			end
			return
		end

		if HidingPlaces[n] then
			Closets[v] = true
		end

		local antiLagOn = Toggles.AntiLag.Value and v:IsA("BasePart")
		local isWatched = WatchedDescendantNames[n] or (Toggles.AutoMinecart.Value and string.find(n, "MinecartNode", 1, true) ~= nil)
		if not antiLagOn and not isWatched then
			return
		end

		if v.Parent:FindFirstChildOfClass("Humanoid") then return end
		if (n == "Candle" and v.Parent.Name == "Candle")
		or (v.Parent.Parent and v.Parent.Parent.Name == "Candle") then
			return
		end

		if antiLagOn and v:IsA("BasePart") then
			if v:GetAttribute("Mat") == nil then
				v:SetAttribute("Mat", v.Material)
			end
			v.Material = Enum.Material.Plastic
			TrackedState.matParts[v] = true
		end

		if not isWatched then return end

		if (n == "Eyes" or n == "Lookman" or n == "BackdoorLookman") and IsValidLookEntity(v) then
			if n == "Eyes" then
				ActiveEyes[v] = true
			else
				ActiveBackdoorLookman[v] = true
			end
			SendLookDownReplication(LocalPlayer.Character, true)
			return
		elseif n == "TerminalRemote" or n == "LaptopRemote" then
			if ArchivesCtrl.OnWatchedAdded then
				ArchivesCtrl.OnWatchedAdded(v, n)
			end
		elseif n == "ForgetMeNotVineDoors" and Toggles.ArchivesFMNESP and Toggles.ArchivesFMNESP.Value then
			task.delay(0.45, function()
				if not HubUnloaded and not Library.Unloaded and ArchivesCtrl.RefreshFMNESP then
					ArchivesCtrl.RefreshFMNESP()
				end
			end)
		elseif n == "TriggerEventCollision" and Toggles.DeleteSeekFE.Value then
			task.spawn(function()
				Notify("Deleting Seek", 3)
				local Part = v:FindFirstChild("Collision")
				local waited = 0
				while not Part and v.Parent and not HubUnloaded and not Library.Unloaded
				and Toggles.DeleteSeekFE and Toggles.DeleteSeekFE.Value and waited < 5 do
					waited += task.wait(0.05)
					Part = v:FindFirstChild("Collision")
				end
				if Part and v.Parent and not HubUnloaded and not Library.Unloaded and Toggles.DeleteSeekFE and Toggles.DeleteSeekFE.Value then
					Notify("DONT OPEN NEXT DOOR", 1)
					task.wait(0.1)
					if HubUnloaded or Library.Unloaded or not v.Parent then return end
					local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
					if hrp and hrp:IsA("BasePart") and FireTouch then
						for _, Item in ipairs(v:GetChildren()) do
							if Item.Name == "Collision" and Item:IsA("BasePart") then
								FireTouch(hrp, Item, 0)
								task.wait()
								if HubUnloaded or Library.Unloaded then return end
								FireTouch(hrp, Item, 1)
							end
						end
					end
					task.wait(0.5)
					if HubUnloaded or Library.Unloaded then return end
					local Success = true
					for _, Item in ipairs(v:GetChildren()) do
						if Item.Name == "Collision" then
							Success = false
							break
						end
					end
					Notify(Success and "Deleted Seek Successfully Open Next Door" or "Failed To Delete Seek Open Next Door", 3)
				end
			end)
		elseif (n == "Seek_Arm" or n == "ChandelierObstruction") and Toggles.SeekObf.Value then
			for _, i in ipairs(v:GetChildren()) do
				if i:IsA("BasePart") then SetPartCanTouch(i, false) end
			end
		elseif n == "DuckBoard" and Toggles.AutoMinecart.Value then
			DuckBoards[v] = true
		elseif Toggles.AutoMinecart.Value and string.find(n, "MinecartNode", 1, true) then
			Nodes[v] = true
		elseif n == "SeekFloodline" and Toggles.AntiSeekFlood.Value and v:IsA("BasePart") then
			v.CanCollide = true
			TrackedState.floodlines[v] = true
		elseif n == "SeekGuidingLight" and Toggles.ShowPath.Value and v:IsA("BasePart") then
			ShowSeekPath(v)
		elseif (n == "FigureRig" or n == "FigureRagdoll") and Toggles.DeleteFigureFE.Value then
			Figures[v] = true
		elseif n == "ElevatorBreaker" and Toggles.AutoBreaker.Value then
			task.spawn(Breaker, v)
		elseif n == "Snare" and Toggles.Snare.Value then
			task.spawn(function()
				local waited = 0
				while not v:FindFirstChild("Hitbox") and v.Parent and waited < 1.5 do
					waited += task.wait(0.05)
				end
				local hb = v:FindFirstChild("Hitbox")
				if hb and Toggles.Snare and Toggles.Snare.Value then SetPartCanTouch(hb, false) end
			end)
		elseif n == "Lava" and Toggles.AntiLava.Value and v:IsA("BasePart") then
			SetPartCanTouch(v, false)
		elseif n == "ScaryWall" and Toggles.AntiWall.Value then
			for _, i in ipairs(v:GetChildren()) do
				if i:IsA("BasePart") then SetPartCanTouch(i, false) end
			end
		elseif n == "Bridge" then
			if Toggles.RealBridge.Value and v:IsA("BasePart") and v.CanCollide == false then
				v.Transparency = 1
			end
			if Toggles.FixBrokenBridge.Value then
				FixBridge(v)
			end
		elseif n == "DoorFake" and Toggles.Dupe.Value and v.Parent and v.Parent.Name == "SideroomDupe" then
			task.spawn(function()
				local hidden = v:FindFirstChild("Hidden") or v:WaitForChild("Hidden", 2)
				if hidden and Toggles.Dupe and Toggles.Dupe.Value then SetPartCanTouch(hidden, false) end
			end)
		elseif n == "MinesAnchor" and Toggles.AutoAnchorSolver.Value then
			Anchors[v] = true
		elseif n == "GloomEgg" and Toggles.GloomEggDamage.Value then
			task.spawn(function()
				local waited = 0
				while not v:FindFirstChildWhichIsA("BasePart") and v.Parent and waited < 2 do
					waited += task.wait(0.05)
				end
				if v.Parent and Toggles.GloomEggDamage and Toggles.GloomEggDamage.Value then
					for _, i in ipairs(v:GetChildren()) do
						if i:IsA("BasePart") then SetPartCanTouch(i, false) end
					end
				end
			end)
		elseif n == "GiggleCeiling" and Toggles.Giggle.Value then
			task.spawn(function()
				local waited = 0
				while not v:FindFirstChild("Hitbox") and v.Parent and waited < 2 do
					waited += task.wait(0.05)
				end
				local hb = v:FindFirstChild("Hitbox")
				if hb and Toggles.Giggle and Toggles.Giggle.Value then SetPartCanTouch(hb, false) end
			end)
		end
	end))

	table.insert(Connections, workspace.DescendantRemoving:Connect(function(v)
		local n = v.Name
		if ShouldSkipDescendantFast(v, n) then
			return
		end
		AutoInteractController.Untrack(v)
		if ArchivesCtrl.OnRemoved then
			ArchivesCtrl.OnRemoved(v)
		end
		if ESPHooks.OnDescendantRemoving then
			ESPHooks.OnDescendantRemoving(v)
		end
		ActiveEyes[v] = nil
		ActiveBackdoorLookman[v] = nil
		Closets[v] = nil
		if v:IsA("ProximityPrompt") then
			TrackedState.prompts[v] = nil
			Stored[v] = nil
			GoldPrompts[v] = nil
		elseif v:IsA("BasePart") then
			TrackedState.touchParts[v] = nil
			TrackedState.matParts[v] = nil
			TrackedState.floodlines[v] = nil
			TrackedState.bridgeBarriers[v] = nil
		end
		Figures[v] = nil
		Anchors[v] = nil
		DuckBoards[v] = nil
		Nodes[v] = nil
	end))

	do
		local MenuGroup = Tabs.Settings:AddLeftGroupbox("UI Settings")
		local UtilityBox = Tabs.Settings:AddRightGroupbox("Hub Utilities")
		MenuGroup:AddLabel("Menu bind"):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu keybind" })
		Library.ToggleKeybind = Options.MenuKeybind
		MenuGroup:AddToggle("ShowKeybinds", { Text = "Show Keybinds Overlay", Default = false }):OnChanged(function()
			if Library.KeybindFrame then
				Library.KeybindFrame.Visible = Toggles.ShowKeybinds.Value
			end
		end)
		MenuGroup:AddToggle("ShowCustomCursor", {
			Text = "Custom Cursor (Lag)",
			Default = false,
			Callback = function(Value)
				Library.ShowCustomCursor = Value
				if Library.Toggled then
					if Value then
						UserInputService.MouseIconEnabled = false
					else
						UserInputService.MouseIconEnabled = true
						UserInputService.MouseIcon = ""
					end
				end
			end,
		})
		MenuGroup:AddDivider()
		MenuGroup:AddToggle("PlayNotifySound", {
			Text = "Play Notification Sound",
			Default = true,
			Callback = function(Value)
				PlaySound = Value
			end,
		})
		MenuGroup:AddDropdown("NotificationSide", {
			Values = { "Left", "Right" },
			Default = "Right",
			Text = "Notification Side",
			Callback = function(Value)
				Library:SetNotifySide(Value)
			end,
		})
		MenuGroup:AddButton("Test Notification", function()
			Notify("Hello World", 2)
		end)
		MenuGroup:AddDropdown("Library", {
			Values = { "Obsidian", "Linoria" },
			Default = genv.ScriptLibrary,
			Text = "Library",
			Callback = function(Value)
				local val = tostring(Value)
				if tostring(genv.ScriptLibrary) ~= val then
					genv.ScriptLibrary = val
					Notify("Please Unload Script and Execute Again to Take Effect", 4)
				end
			end,
		})
		MenuGroup:AddDropdown("RenderESPSpeed", {
			Values = { "10", "30", "60", "90", "120", "144", "240" },
			Default = Library.IsMobile and 2 or 6,
			Text = "ESP Rendering Speed",
			Callback = function(Value)
				local num = tonumber(Value)
				if num then
					ESPLibrary:SetRenderingSpeed(num)
				end
			end,
		})
		MenuGroup:AddDivider()
		MenuGroup:AddDropdown("DPIDropdown", {
			Values = { "50%", "75%", "100%", "125%", "150%", "175%", "200%" },
			Default = "100%",
			Text = "DPI Scale",
			Callback = function(Value)
				Value = Value:gsub("%%", "")
				local DPI = tonumber(Value)
				if DPI then Library:SetDPIScale(DPI) end
			end,
		})

		UtilityBox:AddButton({
			Text = "Unload Hub",
			Func = function()
				local wasAutoRooms = AutoRoomsActive
				local wasFreecam = (Toggles.Freecam and Toggles.Freecam.Value) or (workspace:FindFirstChild("FreecamPart") ~= nil)
				local hadCrouchMod = (Toggles.BypassSpeed and Toggles.BypassSpeed.Value)
				or (Toggles.FigureHearing and Toggles.FigureHearing.Value)
				or (Toggles.Godmode and Toggles.Godmode.Value)
				local hadCustomSpeed = (Toggles.EnableMovementSpeed and Toggles.EnableMovementSpeed.Value)
				or (Toggles.EnableClimbingSpeed and Toggles.EnableClimbingSpeed.Value)
				LocalPlayer:SetAttribute("NovaLoaded", nil)
				HubUnloaded = true
				AutoRoomsActive = false
				isNamecallNeeded = false
				bypassSpeedRunning = false
				AnchorState.invoking = false
				MenuOpenCached = false
				MenuWasOpen = false
				AutoRoomsCtrl.Stop()
				AutoMinecartCtrl.Reset()
				ControlsMoveOverride.Reset()
				AutoInteractController.Cleanup()
				ClearCharPartCaches()
				HeartbeatSolver.Reset()
				pcall(ArchivesCtrl.Cleanup)
				pcall(WaterBypass.Cleanup)
				pcall(MinecartNodesCtrl.Cleanup)
				pcall(HaltPathCtrl.Cleanup)
				pcall(NestAnchorPathCtrl.Cleanup)

				if camChildConn then
					pcall(function() camChildConn:Disconnect() end)
					camChildConn = nil
				end
				if camRemovedConn then
					pcall(function() camRemovedConn:Disconnect() end)
					camRemovedConn = nil
				end
				table.clear(CameraFogTargets.cc)
				table.clear(CameraFogTargets.atmos)
				table.clear(CameraFogTargets.smoke)
				if jumpStateConn then
					pcall(function() jumpStateConn:Disconnect() end)
					jumpStateConn = nil
				end
				if ClimbCtrl.conn then
					pcall(function() ClimbCtrl.conn:Disconnect() end)
					ClimbCtrl.conn = nil
				end
				for _, con in pairs(Connections) do
					pcall(function() con:Disconnect() end)
				end
				table.clear(Connections)
				DisconnectAllTransientConns()

				pcall(UpdateMinecartESPSuppression, false)
				if ESPHooks and ESPHooks.ClearAll then
					pcall(ESPHooks.ClearAll)
				end

				pcall(function()
					if DronesFXTable and OrigDroneShoulderChecked then
						DronesFXTable.PlayerShoulderChecked = OrigDroneShoulderChecked
					end
					for _, v in ipairs(workspace:GetChildren()) do
						if v.Name == "Drones" or v.Name == "DronesStampede" then
							SetDroneColliderState(v, false)
						end
					end
				end)

				pcall(function()
					UserInputService.MouseIcon = OrigMouseIcon or "rbxassetid://2833720882"
					UserInputService.MouseIconEnabled = (OrigMouseIconEnabled ~= nil) and OrigMouseIconEnabled or false
					UserInputService.MouseBehavior = OrigMouseBehavior or Enum.MouseBehavior.LockCenter
				end)

				pcall(function()
					ClientBypass.RestoreAllRemoteConns()
					local hf = ClientBypass.hookFunc
					if hf then
						for fn, info in pairs(ClientBypass.hookedFns) do
							if type(info.old) == "function" then
								pcall(hf, fn, info.old)
							end
						end
					end
					if ClientBypass.gimmickLightingTbl and ClientBypass.origAlmaAmount and not ClientBypass.hookedFns[ClientBypass.origAlmaAmount] then
						ClientBypass.gimmickLightingTbl.AlmaAmount = ClientBypass.origAlmaAmount
					end
					ClientBypass.gimmickLightingTbl = nil
					ClientBypass.origAlmaAmount = nil
					ClientBypass.activeSkipCutsceneId = nil
					ClientBypass.cachedEyeMain = nil
					ClientBypass.cachedEyeInput = nil
					table.clear(ClientBypass.hookedFns)

					for _, entry in pairs(ClientBypass.entityTableOrigs) do
						entry.tbl.stuff = entry.origStuff
					end
					table.clear(ClientBypass.entityTableOrigs)

					for inst, origName in pairs(ClientBypass.fallbackRenamed) do
						if inst and inst.Parent then
							inst.Name = origName
						end
					end
					table.clear(ClientBypass.fallbackRenamed)
					table.clear(ClientBypass.blockedPortraitIds)
					table.clear(ClientBypass.seenPortraitIds)
					table.clear(ClientBypass.activeShakeHandles)

					if ClientBypass.hookedCamShaker then
						if ClientBypass.origShakeOnce then
							ClientBypass.hookedCamShaker.ShakeOnce = ClientBypass.origShakeOnce
						end
						if ClientBypass.origStartShake then
							ClientBypass.hookedCamShaker.StartShake = ClientBypass.origStartShake
						end
						if ClientBypass.origShake then
							ClientBypass.hookedCamShaker.Shake = ClientBypass.origShake
						end
						ClientBypass.hookedCamShaker = nil
					end

					if HookedMainGameTbl and OrigTargetCamDir then
						HookedMainGameTbl.targetCameraTowardsDirection = OrigTargetCamDir
						HookedMainGameTbl = nil
					end

					if RequiredMainGame and ClientBypass.lastFOV ~= 70 then
						RequiredMainGame.fovtarget = 70
						RequiredMainGame.fovspring = 70
						ClientBypass.lastFOV = 70
					end
					if Camera then
						Camera.FieldOfView = 70
					end
				end)

				pcall(function()
					FakeScreech:Destroy()
					if RealScreech and RealScreech.Parent then RealScreech.Name = "Screech" end
					FakeA90:Destroy()
					if RealA90 and RealA90.Parent then RealA90.Name = "A90" end
					FakeSurge:Destroy()
					if RealSurge and RealSurge.Parent then
						RealSurge.Name = "SurgeRemote"
						if RemotesFolder and RealSurge.Parent ~= RemotesFolder then
							RealSurge.Parent = RemotesFolder
						end
					end
					if RemoteListener then
						local Cutscene = RemoteListener:FindFirstChild("Cutscenes") or RemoteListener:FindFirstChild("Cutscenes_")
						if Cutscene then Cutscene.Name = "Cutscenes" end
					end
				end)

				if getcons then
					for _, con: any in pairs(getcons(LocalPlayer.Idled) :: { any }) do
						if con.Enable then pcall(con.Enable, con) end
					end
				end

				pcall(function()
					local fcPart = workspace:FindFirstChild("FreecamPart")
					if fcPart then fcPart:Destroy() end
					if wasFreecam then
						local charInst = LocalPlayer.Character
						local root = charInst and charInst:FindFirstChild("HumanoidRootPart")
						if root and root:IsA("BasePart") and charInst and not charInst:GetAttribute("Climbing") and not charInst:GetAttribute("Hiding") then
							root.Anchored = false
						end
					end
					local minZoom = LocalPlayer:GetAttribute("fc_om")
					local maxZoom = LocalPlayer:GetAttribute("fc_ox")
					if type(minZoom) == "number" then LocalPlayer.CameraMinZoomDistance = minZoom end
					if type(maxZoom) == "number" then LocalPlayer.CameraMaxZoomDistance = maxZoom end
				end)

				pcall(function()
					for v in pairs(TrackedState.prompts) do
						if v.Parent then
							local oldDur = v:GetAttribute("Duration")
							if type(oldDur) == "number" then v.HoldDuration = oldDur; v:SetAttribute("Duration", nil) end
							local oldRange = v:GetAttribute("Range")
							if type(oldRange) == "number" then
								v.MaxActivationDistance = oldRange
								v:SetAttribute("Range", nil)
							end
							local oldClip = v:GetAttribute("Clip")
							if oldClip ~= nil then v.RequiresLineOfSight = (oldClip == true); v:SetAttribute("Clip", nil) end
							if v:GetAttribute("InfItems") then RestorePrompt(v) end
						end
					end
					table.clear(TrackedState.prompts)

					for v in pairs(TrackedState.matParts) do
						if v.Parent then
							local oldMat = v:GetAttribute("Mat")
							if oldMat ~= nil then v.Material = oldMat; v:SetAttribute("Mat", nil) end
						end
					end
					table.clear(TrackedState.matParts)

					for v in pairs(TrackedState.touchParts) do
						if v.Parent then
							local oldTouch = v:GetAttribute("OldCanTouch")
							if oldTouch ~= nil then v.CanTouch = (oldTouch == true); v:SetAttribute("OldCanTouch", nil) end
						end
					end
					table.clear(TrackedState.touchParts)

					for v in pairs(TrackedState.floodlines) do
						if v.Parent then v.CanCollide = false end
					end
					table.clear(TrackedState.floodlines)

					for v in pairs(TrackedState.bridgeBarriers) do
						if v.Parent then v:Destroy() end
					end
					table.clear(TrackedState.bridgeBarriers)
				end)

				pcall(function()
					if LightingState.oldFogEnd ~= nil then
						Lighting.FogEnd = LightingState.oldFogEnd
						LightingState.oldFogEnd = nil
					end
					if LightingState.oldFogStart ~= nil then
						Lighting.FogStart = LightingState.oldFogStart
						LightingState.oldFogStart = nil
					end
					for v in pairs(LightingState.cachedAtmospheres) do
						if v.Parent then
							local oldDensity = v:GetAttribute("OldDensity")
							if type(oldDensity) == "number" then v.Density = oldDensity; v:SetAttribute("OldDensity", nil) end
							local oldHaze = v:GetAttribute("OldHaze")
							if type(oldHaze) == "number" then v.Haze = oldHaze; v:SetAttribute("OldHaze", nil) end
							local oldGlare = v:GetAttribute("OldGlare")
							if type(oldGlare) == "number" then v.Glare = oldGlare; v:SetAttribute("OldGlare", nil) end
						end
					end
					RestoreCameraFogEffects(Camera)
					if LightingState.fullBrightSaved then
						Lighting.Ambient = LightingState.origAmbient
						Lighting.OutdoorAmbient = LightingState.origOutdoorAmbient
						Lighting.Brightness = LightingState.origBrightness
						Lighting.GlobalShadows = LightingState.origGlobalShadows
						LightingState.fullBrightSaved = false
					end
					local rooms = workspace:FindFirstChild("CurrentRooms")
					if rooms then
						for _, v in ipairs(rooms:GetChildren()) do
							if v:GetAttribute("NovaSavedAmbient") then
								v:SetAttribute("Ambient", v:GetAttribute("OldAmbient"))
								v:SetAttribute("OldAmbient", nil)
								v:SetAttribute("NovaSavedAmbient", nil)
							else
								local oldAmb = v:GetAttribute("OldAmbient")
								if oldAmb ~= nil then
									v:SetAttribute("Ambient", oldAmb)
									v:SetAttribute("OldAmbient", nil)
								end
							end
						end
					end
				end)

				pcall(function()
					if CollisionClone then CollisionClone:Destroy(); CollisionClone = nil end
					if SeekPath then SeekPath:Destroy() end
				end)

				pcall(function()
					local char = LocalPlayer.Character
					if char then
						if Toggles.Godmode and Toggles.Godmode.Value then
							RestoreGodmodeState(char)
						end
						RestoreNoClipState(char)
						RestoreThirdPersonVisuals(char)

						local hum = char:FindFirstChildOfClass("Humanoid")
						local hrp = char:FindFirstChild("HumanoidRootPart")
						if hum then
							if hadCustomSpeed then
								hum.WalkSpeed = (char:GetAttribute("Climbing") == true and ClimbCtrl.preClimbWalkSpeed) or 15
							end
							if wasAutoRooms and hrp and hrp:IsA("BasePart") then hum:MoveTo(hrp.Position) end
						end
						ClimbCtrl.preClimbWalkSpeed = nil
						char:SetAttribute("CanJump", false)

						if hrp and hrp:IsA("BasePart") then
							if TrackedState.oldAccelSaved then
								hrp.CustomPhysicalProperties = OldAccel
								OldAccel = nil
								TrackedState.oldAccelSaved = false
							end
							local vm = hrp:FindFirstChild("VelocityMani")
							if vm then vm:Destroy() end
							local fv = hrp:FindFirstChild("FlightVelocity")
							if fv then fv:Destroy() end
						end
					end
				end)

				pcall(function()
					if hadCrouchMod and RemotesFolder then
						local crouchEv = RemotesFolder:FindFirstChild("Crouch")
						if crouchEv and crouchEv:IsA("RemoteEvent") then
							crouchEv:FireServer(false)
						end
					end
					local liveMods = ReplicatedStorage:FindFirstChild("LiveModifiers")
					if liveMods and liveMods:FindFirstChild("Jammin") then
						local health = MainGame and MainGame:FindFirstChild("Health")
						local jam = health and health:FindFirstChild("Jam")
						if jam and jam:IsA("Sound") then jam.Playing = true end
						local mainSnd = SoundService:FindFirstChild("Main")
						local jamming = mainSnd and mainSnd:FindFirstChild("Jamming")
						if jamming and jamming:IsA("SoundEffect") then jamming.Enabled = true end
					end
				end)

				if Library.KeybindFrame then
					local pos = Library.KeybindFrame.Position
					genv.NovaHub_KeybindPos = { pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset }
				end
				Library:Unload()
				ESPLibrary:Unload()
			end,
		})
	end

	if ThemeManager then
		ThemeManager:SetLibrary(Library)
		ThemeManager:SetFolder("NovaHub")
	end
	if SaveManager then
		SaveManager:SetLibrary(Library)
		SaveManager:IgnoreThemeSettings()
		SaveManager:SetIgnoreIndexes({ "MenuKeybind", "Library" })
		SaveManager:SetFolder("NovaHub/DOORS")
		SaveManager:BuildConfigSection(Tabs["Settings"])
	end
	if ThemeManager then
		ThemeManager:ApplyToTab(Tabs["Settings"])
	end
	Notify("Successfully Loaded for Game | DOORS", 4)
end
