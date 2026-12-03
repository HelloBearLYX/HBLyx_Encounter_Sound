local ADDON_NAME, addon = ...
local L = LibStub("AceLocale-3.0"):GetLocale(ADDON_NAME)

--[[
    5.0 Core Structure Refactor
    This file reorganizes addon initialization by:
    - Making utility methods (Utility) load with core (before modules)
    - Separating event and state management (EventsHandler)
    - Separating module management (ModuleHandler)
    - Managing addon db directly (DBHandler)
    - Initializing configuration in core itself

    Load order: Core/core.xml → data.lua → GUI/gui.xml → Modules/modules.xml → Configs/configs.xml
]]--

---@class Core
---@field EventsHandler table the event handler instance
---@field ModuleHandler table the module handler instance
---@field DBHandler table the database handler instance
local Core = {}
addon.core = Core

-- MARK: Facade/Delegation

---Forward addon.core:<methodName>(...) calls to the sub-handler that actually implements it.
---This keeps existing call sites across Modules/Configs/GUI working against a single addon.core API.
---@param handlerField string field on Core holding the sub-handler instance
---@param methodName string name of the method to forward
local function Delegate(handlerField, methodName)
	Core[methodName] = function(self, ...)
		return self[handlerField][methodName](self[handlerField], ...)
	end
end

for _, methodName in ipairs({
	"RegisterModule", "HasModuleLoaded", "LoadModule", "UnloadModule", "LoadAllModules",
	"GetModule", "GetModuleName", "GetSafeUpdate", "ToggleModule", "GetModuleList",
	"GetLoadedModulesList", "GetUnloadedModulesList", "TestMode", "TestModule", "IsTestOn",
}) do
	Delegate("ModuleHandler", methodName)
end

for _, methodName in ipairs({
	"RegisterEvent", "UnregisterEvent", "RegisterState", "RegisterStateMonitor", "UnregisterStateMonitor",
	"GetEventInfo", "GetStateEventInfo", "GetStatesInfo", "GetStatesMonitorInfo",
}) do
	Delegate("EventsHandler", methodName)
end

for _, methodName in ipairs({
	"RegisterDBDefaults", "ValidateModuleDatabase", "ValidateDatabase",
}) do
	Delegate("DBHandler", methodName)
end

---Show the "reload needed" popup (owned by Utility, forwarded here)
function Core:ShowReloadPopup()
	addon.Utility:ShowReloadPopup()
end

-- MARK: Slash Commands

---Register in-game Slash Command
local function SetUpSlashCommand()
	SLASH_HBES1 = "/hbes"
	SlashCmdList["HBES"] = function(message)
		local command, rest = strsplit(" ", message, 2)
		if command == "" then
			if addon.GUI and addon.GUI.isOpened then
				addon.GUI:CloseGUI()
			else
				addon.GUI:OpenGUI()
			end
		elseif command == "test" then
			if not rest or rest == "" then
				addon.Utility:print(L["NoSuchEncounterToTest"])
				return
			end

			addon.core:GetModule("EncounterSound"):TestSound(tonumber(rest))
		elseif command == "dev" or command == "developer" then
			addon.Developer:DisplayAddonInfo()
		elseif command == "lura" then
			if addon.core:HasModuleLoaded("LuraHelper") then
				local luraHelper = addon.core:GetModule("LuraHelper")
				luraHelper:Activate(not luraHelper:IsActivate())
			end
		end
	end
end

-- MARK: LibDataBroker (Minimap Icon)

---Register the LibDataBroker (LDB) object for the addon
local function RegisterLDB()
	local ldb = LibStub("LibDataBroker-1.1"):NewDataObject(ADDON_NAME, {
		type = "data source",
		text = ADDON_NAME,
		label = "|cff8788ee" .. ADDON_NAME .. "|r",
		icon = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\HBLyx.png",
		OnClick = function(_, button)
			if button == "LeftButton" then
				addon.GUI:OpenGUI()
			elseif button == "RightButton" then
				addon.core:TestMode()
			end
		end,

		OnTooltipShow = function(tooltip)
			tooltip:AddLine("|cff8788ee" .. ADDON_NAME .. "|r")
			tooltip:AddLine(string.format("|cff00ff00%s|r: %s", L["LeftButton"], L["ConfigPanel"]))
			tooltip:AddLine(string.format("|cff00ff00%s|r: %s", L["RightButton"], L["EditMode"]))
		end,
	})
	LibStub("LibDBIcon-1.0"):Register(ADDON_NAME, ldb, addon.db["MinimapIcon"])
end

-- MARK: Configuration Setup

---Configure the basic environment for the addon
local function ConfigureEnvironment()
    -- set up RLNeeded popup dialog
    addon.Utility:SetPopupDialog(ADDON_NAME .. "RLNeeded", L["ReloadNeeded"], false, {button1 = L["Reload"], button2 = CLOSE, OnButton1 = ReloadUI})

    -- set up LibSharedMedia and default media for the addon
    addon.LSM = LibStub("LibSharedMedia-3.0")
    addon.LSM:Register("sound", "[HBES] Notification", "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\noti.ogg")
    addon.DEFAULTS = {
        font = addon.LSM:Fetch("font", addon.LSM:GetDefault("font")) or "Fonts\\FRIZQT__.TTF",
    }
end

-- MARK: Initialize Handlers

---Initialize all core handlers
local function InitializeHandlers()
	addon.DBHandler:Initialize()
	addon.EventsHandler:Initialize()
	addon.ModuleHandler:Initialize()
end

-- MARK: Initialize Core

---Initialize the core of the addon
function Core:Initialize()
    addon.version = C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version")

    self.DBHandler:ValidateDatabase()
    self.EventsHandler:InitializeStates()
    
    RegisterLDB()
    SetUpSlashCommand()
    
    self.ModuleHandler:LoadAllModules()

    addon.Utility:print(L["WelecomeSetting"])
end

---Configure the addon (called before Initialize during ADDON_LOADED)
function Core:Configure()
    ConfigureEnvironment()
end

-- MARK: Bootstrap

-- Initialize all handlers when this file loads
InitializeHandlers()

-- Hook ADDON_LOADED event to call Core:Configure and Core:Initialize
local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("ADDON_LOADED")
initFrame:SetScript("OnEvent", function(self, event, name)
    if name == ADDON_NAME then
        Core:Configure()
        Core:Initialize()
        self:UnregisterEvent(event)
    end
end)
