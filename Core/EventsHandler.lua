local ADDON_NAME, addon = ...

---@class EventsHandler
---@field frame Frame the frame used to register events
---@field eventMap table<string, {mods: table<string>, units: table<string, boolean>}> map of events to modules and units
---@field registeredStates table<string, boolean> map of registered state names
---@field statesUpdate table<string, table<string, function>> map of event to map of addon state to update function
---@field statesMonitor table<string, table<string, function>> map of addon state to map of module to monitor function
local EventsHandler = {}

---Initialize the EventsHandler instance
function EventsHandler:Initialize()
    self.frame = CreateFrame("Frame")
    self.eventMap = {}
    self.registeredStates = {}
    self.statesUpdate = {}
    self.statesMonitor = {}

    -- automatically register these events
    self.frame:RegisterEvent("ADDON_LOADED")
    self.frame:RegisterEvent("PLAYER_ENTERING_WORLD")

    addon.core.EventsHandler = self
end

---Handle events dispatched to modules
---@param event string event name
---@param ... unknown other args passed to the handler
local function DispatchEvent(self, event, ...)
    -- let state update first
    for name, func in pairs(self.statesUpdate[event] or {}) do
        local delta = func(...)
        for _, monitorFunc in pairs(self.statesMonitor[name] or {}) do
            monitorFunc(delta)
        end
    end
end

---Register a WoW event
---@param event string event name
---@param frame Frame the frame used to hook the event
---@param mod string module name/key
---@param unit nil|string|table<string>? if this is a unit event, the unit name or units list
function EventsHandler:RegisterEvent(event, frame, mod, unit)
    if not self.eventMap[event] then
        self.eventMap[event] = { mods = {}, units = {} }
    end

    table.insert(self.eventMap[event].mods, mod)

    if unit then
        if type(unit) == "table" then
            for _, u in ipairs(unit) do
                self.eventMap[event].units[u] = true
            end
            frame:RegisterUnitEvent(event, unpack(unit))
        else
            self.eventMap[event].units[unit] = true
            frame:RegisterUnitEvent(event, unit)
        end
    else
        frame:RegisterEvent(event)
    end
end

---Unregister a WoW event
---@param event string event name
---@param frame Frame the frame to unregister from
---@param unit nil|string|table<string>? if this is a unit event, the unit name or units list
function EventsHandler:UnregisterEvent(event, frame, unit)
    if unit then
        if type(unit) == "table" then
            frame:UnregisterUnitEvent(event, unpack(unit))
        else
            frame:UnregisterUnitEvent(event, unit)
        end
    else
        frame:UnregisterEvent(event)
    end
end

---Register addon state to the core
---@param event string event name
---@param unit nil|string|table<string>? if this is a unit event, the unit name or units list
---@param name string name of the addon state
---@param updateFunc function function used to update the addon state when the event is triggered
function EventsHandler:RegisterState(event, unit, name, updateFunc)
    if not self.statesUpdate[event] then
        self.statesUpdate[event] = {}
    end

    self.statesUpdate[event][name] = updateFunc

    if unit then
        if type(unit) == "table" then
            self.frame:RegisterUnitEvent(event, unpack(unit))
        else
            self.frame:RegisterUnitEvent(event, unit)
        end
    else
        self.frame:RegisterEvent(event)
    end

    if not self.registeredStates[name] then
        self.registeredStates[name] = true
    end
end

---Register a module to an addon state, call the monitor function when the state is updated
---@param stateName string name(key) of the addon state
---@param moduleName string name(key) of the module
---@param monitorFunc function function used to monitor the addon state
function EventsHandler:RegisterStateMonitor(stateName, moduleName, monitorFunc)
    if not self.statesMonitor[stateName] then
        self.statesMonitor[stateName] = {}
    end

    self.statesMonitor[stateName][moduleName] = monitorFunc
end

---Unregister a state monitor
---@param stateName string name of the addon state
---@param moduleName string name of the module
function EventsHandler:UnregisterStateMonitor(stateName, moduleName)
    if self.statesMonitor[stateName] then
        self.statesMonitor[stateName][moduleName] = nil
    end
end

---Get event info
---@param event string event name
---@return table? eventInfo
function EventsHandler:GetEventInfo(event)
    return self.eventMap[event]
end

---Get state event info
---@param event string event name
---@return table? stateEventInfo
function EventsHandler:GetStateEventInfo(event)
    return self.statesUpdate[event]
end

---Get all states info
---@return table statesInfo
function EventsHandler:GetStatesInfo()
    return self.registeredStates
end

---Get all state monitors info
---@return table stateMonitorsInfo
function EventsHandler:GetStatesMonitorInfo()
    return self.statesMonitor
end

---Initialize addon states (called after DBHandler validation)
function EventsHandler:InitializeStates()
    addon.states = {}

    -- interface number
    addon.states["interfaceNumber"] = select(4, GetBuildInfo())
    self:RegisterState("ADDON_LOADED", nil, "interfaceNumber", function() end)

    -- encounter info
    addon.states["encounterInfo"] = {encounterID = 0, encounterName = "", success = 0}
    self:RegisterState("ENCOUNTER_START", nil, "encounterInfo", function (...)
        local encounterID, encounterName = ...
        addon.states["encounterInfo"] = {encounterID = encounterID, encounterName = encounterName, success = 0}
    end)
    self:RegisterState("ENCOUNTER_END", nil, "encounterInfo", function (...)
        addon.states["encounterInfo"] = {encounterID = 0, encounterName = "", success = select(5, ...)}
    end)

    -- instance Info
    local GetInstanceState = function()
        local _, _, difficultyID, _, _, _, _, instanceID = GetInstanceInfo()
        addon.states["instanceInfo"] = {difficultyID = difficultyID, instanceID = instanceID}
    end
    self:RegisterState("PLAYER_ENTERING_WORLD", nil, "instanceInfo", GetInstanceState)
    self:RegisterState("ZONE_CHANGED_NEW_AREA", nil, "instanceInfo", GetInstanceState)
end

addon.EventsHandler = EventsHandler
