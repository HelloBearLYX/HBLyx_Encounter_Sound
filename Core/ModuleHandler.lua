local ADDON_NAME, addon = ...

---@class ModuleHandler
---@field modules table<string, table> map of module key to module instance
---@field registeredMods table<string, table> map of module key to module initialize and event register function
---@field totalMods number total number of registered modules
---@field loadedMods number total number of loaded modules
---@field testMode boolean whether addon is in test mode
---@field frame Frame frame used to hook PLAYER_ENTERING_WORLD
local ModuleHandler = {}

---Call UpdateStyle on every currently loaded module
---@param self ModuleHandler
local function UpdateAllModulesStyle(self)
    for mod, _ in pairs(self.modules) do
        self:GetSafeUpdate(mod)()
    end
end

---Initialize the module handler
function ModuleHandler:Initialize()
    self.modules = {}
    self.registeredMods = {}
    self.totalMods = 0
    self.loadedMods = 0
    addon.testMode = false

    addon.core.ModuleHandler = self

    -- move all UpdateStyle calls to "PLAYER_ENTERING_WORLD" to make sure all addons have loaded their medias
    self.frame = CreateFrame("Frame")
    self.frame:SetScript("OnEvent", function()
        UpdateAllModulesStyle(self)
    end)
    addon.core:RegisterEvent("PLAYER_ENTERING_WORLD", self.frame, "Core-ModuleHandler")
end

---Register module to the manager (not initialized yet)
---@param mod string module key
---@param name string localized display name of the module
---@param initializeFunc function function used to initialize module
function ModuleHandler:RegisterModule(mod, name, initializeFunc)
    self.registeredMods[mod] = {name = name, initialize = initializeFunc}
    self.totalMods = self.totalMods + 1
end

---Check if the module has been loaded
---@param mod string module key
---@return boolean if the module is loaded
function ModuleHandler:HasModuleLoaded(mod)
    return self.modules[mod] and self.modules[mod].enabled
end

---Load (initialize and register events) the module
---@param mod string module key
---@return boolean if the module is loaded after this call
function ModuleHandler:LoadModule(mod)
    local loadedAlready = self:HasModuleLoaded(mod)

    if not loadedAlready and self.registeredMods[mod] and addon.db[mod]["Enabled"] then
        local success, result = pcall(self.registeredMods[mod].initialize)
        self.modules[mod] = success and result or nil
        if not success then
            addon.Utility:print(string.format("|cffff0000%s failed to load|r: %s", mod, tostring(result)))
            return false
        end

        if result == nil then
            return false
        end

        self.modules[mod].enabled = true

        if self.modules[mod].RegisterEvents then
            self.modules[mod]:RegisterEvents()
        end

        if self.modules[mod].UpdateStyle then
            self.modules[mod]:UpdateStyle()
        end

        self.loadedMods = self.loadedMods + 1
        return true
    end

    return loadedAlready
end

---Unload a module
---@param mod string module key
---@return boolean if the module was unloaded
function ModuleHandler:UnloadModule(mod)
    if self:HasModuleLoaded(mod) then
        self.modules[mod].enabled = false
        self.loadedMods = self.loadedMods - 1
        return true
    end
    return false
end

---Load all registered modules that have Enabled set to true
function ModuleHandler:LoadAllModules()
    for mod, _ in pairs(self.registeredMods) do
        self:LoadModule(mod)
    end
end

---Retrieve a module instance
---@param mod string module key
---@return table? module the module instance or nil
function ModuleHandler:GetModule(mod)
    return self.modules[mod]
end

---Retrieve the localized display name of a module
---@param mod string module key
---@return string? name the localized module name
function ModuleHandler:GetModuleName(mod)
    return self.registeredMods[mod] and self.registeredMods[mod].name or nil
end

---Get a safe update function for a module (no-throw)
---@param mod string module key
---@return function safeUpdate
function ModuleHandler:GetSafeUpdate(mod)
    return function()
        if self:HasModuleLoaded(mod) then
            local module = self:GetModule(mod)
            if module and module.UpdateStyle then
                pcall(module.UpdateStyle, module)
            end
        end
    end
end

---Toggle a module on or off
---@param mod string module key
function ModuleHandler:ToggleModule(mod)
    if addon.db[mod] == nil then
        addon.db[mod] = {}
    end

    addon.db[mod]["Enabled"] = not (addon.db[mod]["Enabled"] or false)

    if addon.db[mod]["Enabled"] then
        self:LoadModule(mod)
    else
        if self:HasModuleLoaded(mod) then
            addon.Utility:ShowReloadPopup()
        end
    end
end

---Get a list of all registered module keys
---@return table modules array of module keys
function ModuleHandler:GetModuleList()
    local list = {}
    for mod, _ in pairs(self.registeredMods) do
        table.insert(list, mod)
    end
    return list
end

---Get a list of all loaded module keys
---@return table modules array of loaded module keys
---@return number count number of loaded modules
function ModuleHandler:GetLoadedModulesList()
    local list = {}
    for mod, _ in pairs(self.modules) do
        if self:HasModuleLoaded(mod) then
            table.insert(list, mod)
        end
    end
    return list, #list
end

---Get a list of all unloaded module keys
---@return table modules array of unloaded module keys
---@return number count number of unloaded modules
function ModuleHandler:GetUnloadedModulesList()
    local list = {}
    for mod, _ in pairs(self.registeredMods) do
        if not self:HasModuleLoaded(mod) then
            table.insert(list, mod)
        end
    end
    return list, #list
end

---Toggle global test mode for all modules
---@param on? boolean whether to turn on or off (toggle if not provided)
function ModuleHandler:TestMode(on)
    if on == nil then
        on = not addon.testMode
    end

    addon.testMode = on

    for mod, _ in pairs(self.modules) do
        self:TestModule(mod, on)
    end
end

---Toggle test mode for a specific module
---@param mod string module key
---@param on? boolean whether to turn on or off (toggle if not provided)
function ModuleHandler:TestModule(mod, on)
    if on == nil then
        on = not addon.testMode
    end

    local module = self:GetModule(mod)
    if module and module.Test then
        pcall(module.Test, module, on)
    end
end

---Check if test mode is currently on
---@return boolean if test mode is on
function ModuleHandler:IsTestOn()
    return addon.testMode
end

addon.ModuleHandler = ModuleHandler
