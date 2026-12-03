local ADDON_NAME, addon = ...
local L = LibStub("AceLocale-3.0"):GetLocale(ADDON_NAME)

---@class Utility
addon.Utility = {}

-- MARK: Enums

---@enum anchor anchor_To = anchor_From
addon.Utility.Anchors = {
	LEFT = "LEFT",
	RIGHT = "RIGHT",
	TOP = "TOP",
	BOTTOM = "BOTTOM",
	TOPLEFT = "TOPLEFT",
	BOTTOMLEFT = "BOTTOMLEFT",
	TOPRIGHT = "TOPRIGHT",
	BOTTOMRIGHT = "BOTTOMRIGHT",
}

---@enum growDirection the direction to grow from anchor point
addon.Utility.Grows = {
	LEFT = "LEFT",
	RIGHT = "RIGHT",
	UP = "UP",
	DOWN = "DOWN",
}

---@enum soundChannel sound channel
addon.Utility.SoundChannels = {
	Master = L["SoundChannel"]["Master"],
	SFX = L["SoundChannel"]["SFX"],
	Music = L["SoundChannel"]["Music"],
	Ambience = L["SoundChannel"]["Ambience"],
	Dialog = L["SoundChannel"]["Dialog"],
}

---@enum frameStrata frame strata
addon.Utility.FrameStrata = {
	BACKGROUND = "BACKGROUND",
	LOW = "LOW",
	MEDIUM = "MEDIUM",
	HIGH = "HIGH",
	DIALOG = "DIALOG",
	FULLSCREEN = "FULLSCREEN",
	FULLSCREEN_DIALOG = "FULLSCREEN_DIALOG",
}

---@enum groupRole group role
addon.Utility.GroupRoles = {
	TANK = L["GroupRole"]["TANK"],
	HEALER = L["GroupRole"]["HEALER"],
	DAMAGER = L["GroupRole"]["DAMAGER"],
}

---@enum chatChannel chat channel
addon.Utility.ChatChannels = {
	SAY = "SAY",
	PARTY = "PARTY",
	RAID = "RAID",
	YELL = "YELL",
}

-- MARK: print

---Use addon's identifier to print
---@param message string message to print
function addon.Utility:print(message)
	print("|cff8788eeHBES|r: " .. message)
end

---Debug print
---@param message string debug message
---@param callback function? additional function to call after print
function addon.Utility:debug(message, callback)
	addon.Utility:print("|cffff0000[Debug]|r " .. message)
	if callback then
		callback()
	end
end

-- MARK: RGB Handle

---Convert a Hex string into a RGBa
---@param hex string a hex color string(6 or 8)
---@return number r red
---@return number g green
---@return number b blue
---@return number a alpha
function addon.Utility:HexToRGB(hex)
	if string.len(hex) == 8 then
		return tonumber("0x" .. hex:sub(3, 4)) / 255, tonumber("0x" .. hex:sub(5, 6)) / 255, tonumber("0x" .. hex:sub(7, 8)) / 255, tonumber("0x" .. hex:sub(1, 2)) / 255
	end

	return tonumber("0x" .. hex:sub(1, 2)) / 255, tonumber("0x" .. hex:sub(3, 4)) / 255, tonumber("0x" .. hex:sub(5, 6)) / 255
end

---Convert a RGBa(seperated) into a Hex string
---@param r number red
---@param g number green
---@param b number blue
---@param a number? alpha
---@return string hex hex color string
function addon.Utility:RGBToHex(r, g, b, a)
	if a then
		return format("%02x%02x%02x%02x", a * 255, r * 255, g * 255, b * 255)
	end

	return format("%02x%02x%02x", r * 255, g * 255, b * 255)
end

---Convert a RGBa(list) into a Hex string
---@param rgba table a table contains r, g, b, a
---@return string hex hex color string
function addon.Utility:RGBTableToHex(rgba)
	return self:RGBToHex(unpack(rgba))
end

-- MARK: Popup

---Set up a popup dialog by StaticPopupDialogs
---@param dialogName string the unique name of the dialog
---@param text string the text to show in the dialog
---@param show? boolean whether to show the popup immediately
---@param extraFields? table extra fields to pass to the dialog
function addon.Utility:SetPopupDialog(dialogName, text, show, extraFields)
	StaticPopupDialogs[dialogName] = {
		text = text,
		button1 = extraFields and extraFields.button1 or L["OK"],
		button2 = extraFields and extraFields.button2 or nil,
		OnButton1 = extraFields and extraFields.OnButton1 or nil,
		OnButton2 = extraFields and extraFields.OnButton2 or nil,
		timeout = 0,
		whileDead = true,
		hideOnEscape = true,
		preferredIndex = 3,
	}

	if show then
		StaticPopup_Show(dialogName)
	end
end

---Show reload UI popup dialog
function addon.Utility:ShowReloadPopup()
	StaticPopup_Show(ADDON_NAME .. "RLNeeded")
end

-- MARK: Frame Utilities

---Drag-to-move overlay for frames during test mode
---@param frame Frame frame to manage
---@param dbTable table database table to store position
---@param xKey string key for x position in dbTable
---@param yKey string key for y position in dbTable
---@param anchorFrom string anchor point
---@param label string? label for the edit frame
---@param modKey string? module key for right-click to open GUI
---@param updateFunc function? callback when position changes
function addon.Utility:ShowEditFrame(frame, dbTable, xKey, yKey, anchorFrom, label, modKey, updateFunc)
	-- Implementation for drag-to-move functionality
	-- This would typically create an overlay frame allowing position adjustment
end

---Hide the edit frame overlay
---@param frame Frame frame to hide edit overlay from
function addon.Utility:HideEditFrame(frame)
	-- Implementation to hide edit overlay
end

-- MARK: Sound and Color Utilities

---Get anchor points from a direction
---@param direction string the direction: "UP", "DOWN", "LEFT", "RIGHT"
---@return string anchorFrom anchor point from direction
---@return string anchorTo anchor point to direction
function addon.Utility:GetGrowAnchors(direction)
	if direction == "UP" then
		return "BOTTOM", "TOP"
	elseif direction == "DOWN" then
		return "TOP", "BOTTOM"
	elseif direction == "LEFT" then
		return "RIGHT", "LEFT"
	elseif direction == "RIGHT" then
		return "LEFT", "RIGHT"
	end
end

---Raid marker icons
addon.Utility.RaidMarkers = {
	"|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:0|t",
	"|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_2:0|t",
	"|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_3:0|t",
	"|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_4:0|t",
	"|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_5:0|t",
	"|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_6:0|t",
	"|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_7:0|t",
	"|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_8:0|t",
}
