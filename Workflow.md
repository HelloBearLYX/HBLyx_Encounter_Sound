# HBLyx_Encounter_Sound 5.0 插件开发指南

## 概述

HBLyx_Encounter_Sound 现已升级到 5.0 架构，采用了完全模块化和解耦的设计。本指南详细说明新架构的工作原理、文件结构和数据维护方法。

---

## 1. 插件工作原理

### 核心流程

1. **启动阶段**（`ADDON_LOADED` 事件）
   - `Core/Initialize.lua` 中的引导代码执行
   - 初始化四个核心处理器（DBHandler、EventsHandler、ModuleHandler）
   - 配置环境（LSM、Popup Dialogs、Slash 命令、LDB）
   - 验证数据库结构

2. **数据管理**（`DBHandler`）
   - 管理所有模块的配置数据
   - 验证数据库结构和默认值
   - 重置或更新过期的配置

3. **事件系统**（`EventsHandler`）
   - 注册并监听游戏事件（如 `ENCOUNTER_START`、`ENCOUNTER_END`）
   - 管理状态更新和监听器
   - 初始化全局状态（如 `instanceInfo`、`encounterInfo`）

4. **模块生命周期**（`ModuleHandler`）
   - 注册模块（启用/禁用时）
   - 加载模块（调用 `Initialize()`、`RegisterEvents()`）
   - 管理模块卸载和测试模式

5. **GUI 和配置**（`Configs/GUIUtility.lua`）
   - 提供 UI 组件工厂函数
   - 管理配置面板渲染
   - 处理用户交互

---

## 2. 新 5.0 架构结构

### 文件布局

```
HBLyx_Encounter_Sound/
├── HBLyx_Encounter_Sound.toc    # 加载配置（新 5.0 格式）
├── embeds.xml                    # 库加载
│
├── Core/                         # 核心处理器（NEW！）
│   ├── core.xml                 # 加载顺序定义
│   ├── Utility.lua              # 工具函数（Utilities → Utility 重命名）
│   ├── DBHandler.lua            # 数据库管理
│   ├── EventsHandler.lua        # 事件和状态管理
│   ├── ModuleHandler.lua        # 模块注册和生命周期
│   └── Initialize.lua           # 启动、配置、斜杠命令、LDB
│
├── Locales/                      # 多语言支持
│   ├── locales.xml              # 加载顺序（NEW！）
│   ├── enUS.lua
│   └── zhCN.lua
│
├── data.lua                      # 静态数据表（副本、首领等）
│
├── GUI/                          # UI 组件库（已改进）
│   ├── gui.xml                  # 加载顺序
│   ├── UICore.lua               # 核心 UI 系统
│   ├── Window.lua               # 窗口组件
│   ├── VerticalTabGroup.lua     # 标签组件
│   ├── ColorPickerPopup.lua     # 颜色选择器弹窗（NEW！）
│   ├── InfoContainer.lua        # 信息容器（NEW！）
│   └── [其他组件...]
│
├── Modules/                      # 功能模块
│   ├── modules.xml              # 加载顺序（NEW！）
│   ├── EncounterSound.lua       # 音效模块
│   ├── GossipHelper.lua         # Gossip 助手
│   ├── AuraHelper.lua           # Aura 助手
│   ├── Countdown.lua            # 倒计时
│   └── [其他模块...]
│
├── Configs/                      # 配置面板和 GUI
│   ├── configs.xml              # 加载顺序（NEW！）
│   ├── GUIUtility.lua           # UI 组件工厂（NEW！）
│   ├── EncounterSound.lua       # 音效配置面板
│   ├── GossipHelper.lua         # Gossip 配置面板
│   └── [其他配置...]
│
├── Media/                        # 资源文件
└── developer.lua                 # 开发者工具
```

### 加载顺序（来自 `.toc` 文件）

```
embeds.xml
  ↓
Locales/locales.xml (enUS.lua → zhCN.lua)
  ↓
Core/core.xml (Utility.lua → DBHandler.lua → EventsHandler.lua → ModuleHandler.lua → Initialize.lua)
  ↓
data.lua
  ↓
GUI/gui.xml (UICore.lua → ... → VerticalTabGroup.lua)
  ↓
Modules/modules.xml (所有模块 *.lua 文件)
  ↓
Configs/configs.xml (GUIUtility.lua → 所有配置面板 *.lua)
  ↓
developer.lua
```

---

## 3. 核心架构详解

### 3.1 Core 目录结构（新增）

#### `Utility.lua` - 工具函数库
- **用途**：提供全局工具函数，所有模块可用
- **内容**：
  - 颜色转换（HexToRGB、RGBToHex）
  - 枚举定义（Anchors、Grows、SoundChannels、FrameStrata 等）
  - 打印函数（print、debug）
  - 弹窗对话框管理
  - 拖动帧工具
  - Raid Markers 图标

#### `DBHandler.lua` - 数据库管理
- **用途**：管理所有模块的保存设置
- **职责**：
  - 注册模块的默认配置（`RegisterDBDefaults(mod, defaults)`）
  - 验证数据库结构（`ValidateDatabase()` 在启动时调用）
  - 检测首次运行并初始化数据库
  - 验证模块数据并重置不匹配的类型

#### `EventsHandler.lua` - 事件和状态管理
- **用途**：统一处理所有游戏事件和自定义状态
- **职责**：
  - 注册游戏事件（`RegisterEvent(event, frame, mod, unit)`）
  - 注册自定义状态（`RegisterState(event, unit, name, updateFunc)`）
  - 管理状态监听器（`RegisterStateMonitor(stateName, moduleName, monitorFunc)`）
  - 初始化全局状态（`InitializeStates()`）

#### `ModuleHandler.lua` - 模块管理
- **用途**：管理模块的注册、加载、卸载和生命周期
- **职责**：
  - 注册模块（`RegisterModule(mod, name, initializeFunc)`）
  - 加载已启用的模块（`LoadModule(mod)`）
  - 卸载模块（`UnloadModule(mod)`）
  - 管理测试模式（`TestMode()`、`TestModule(mod)`）
  - 提供模块查询（`GetModule()`、`GetModuleList()` 等）

#### `Initialize.lua` - 启动和配置
- **用途**：引导整个插件启动流程
- **流程**：
  1. 初始化所有处理器
  2. 注册 `ADDON_LOADED` 事件处理
  3. 验证数据库
  4. 配置环境（LSM、Popups、斜杠命令）
  5. 注册 LDB 小地图图标
  6. 加载所有模块

### 3.2 GUI 文件夹（已改进）

#### 新增组件
- **`ColorPickerPopup.lua`** - 颜色选择器弹窗组件
- **`InfoContainer.lua`** - 信息显示容器（双行显示，label + content）

#### GUI 组件工厂（Configs/GUIUtility.lua）
所有 UI 组件都通过工厂函数创建：
```lua
addon.GUI:CreateToggleCheckBox(parent, label, value, callback)
addon.GUI:CreateSlider(parent, label, minVal, maxVal, value, callback)
addon.GUI:CreateDropdown(parent, label, options, value, callback)
addon.GUI:CreateColorPicker(parent, label, hexColor, callback)
addon.GUI:CreateSoundSelect(parent, label, sound, callback)
addon.GUI:CreateButton(parent, label, callback)
-- 等等...
```

### 3.3 核心 API 统一（Facade 模式）

所有对 `addon.core` 的调用都被转发到相应的处理器：

```lua
-- ModuleHandler 的方法
addon.core:RegisterModule(mod, name, func)
addon.core:LoadModule(mod)
addon.core:GetModule(mod)
addon.core:TestMode()

-- EventsHandler 的方法
addon.core:RegisterEvent(event, frame, mod, unit)
addon.core:RegisterState(event, unit, name, updateFunc)

-- DBHandler 的方法
addon.core:RegisterDBDefaults(mod, defaults)
addon.core:ValidateDatabase()

-- Utility 的方法（转发）
addon.core:ShowReloadPopup()
```

---

## 4. 模块开发指南

### 4.1 模块文件结构

模块位于 `Modules/<ModuleName>.lua`，配置面板位于 `Configs/<ModuleName>.lua`。

### 4.2 编写模块

**Modules/MyModule.lua:**
```lua
local ADDON_NAME, addon = ...
local L = LibStub("AceLocale-3.0"):GetLocale(ADDON_NAME)

local MyModule = {
    modName = "MyModule",
    -- 其他属性
}

-- 初始化（必须）
function MyModule:Initialize()
    -- 返回 nil 表示初始化失败（如职业不符）
    -- 返回 self 表示成功
    return self
end

-- 注册事件（可选）
function MyModule:RegisterEvents()
    addon.core:RegisterEvent("ENCOUNTER_START", CreateFrame("Frame"), self.modName)
    -- 或注册状态监听
    addon.core:RegisterStateMonitor("instanceInfo", self.modName, function(delta)
        -- 处理状态变化
    end)
end

-- 更新样式（可选）
function MyModule:UpdateStyle()
    -- 加载媒体后调用（在 PLAYER_ENTERING_WORLD）
end

-- 测试模式（可选）
function MyModule:Test(on)
    if on then
        -- 启用测试模式
    else
        -- 禁用测试模式
    end
end

-- 注册模块
addon.core:RegisterModule(MyModule.modName, L["MyModuleSettings"], function() return MyModule:Initialize() end)
```

### 4.3 编写配置面板

**Configs/MyModule.lua:**
```lua
local ADDON_NAME, addon = ...
local L = LibStub("AceLocale-3.0"):GetLocale(ADDON_NAME)

local MOD_KEY = "MyModule"

-- 注册默认配置
addon.core:RegisterDBDefaults(MOD_KEY, {
    Enabled = true,
    Option1 = "default_value",
    Option2 = 100,
})

-- 配置面板渲染函数
local function RenderPanel(container)
    -- container 自动处理布局

    addon.GUI:CreateToggleCheckBox(
        container,
        L["EnableFeature"],
        addon.db[MOD_KEY].Enabled,
        function(value)
            addon.db[MOD_KEY].Enabled = value
            ReloadUI()
        end
    )

    addon.GUI:CreateSlider(
        container,
        L["Volume"],
        0, 100,
        addon.db[MOD_KEY].Option2,
        function(value)
            addon.db[MOD_KEY].Option2 = value
        end
    )

    return container
end

-- 注册配置面板
addon.GUI:RegisterModule(MOD_KEY, RenderPanel)
```

---

## 5. 数据文件（data.lua）维护

### 5.1 数据结构

#### `addon.data.MAP_ENCOUNTER_EVENTS` - 副本和首领数据

```lua
addon.data.MAP_ENCOUNTER_EVENTS = {
    [mapID] = {
        name = "副本名称",  -- 由 EJ_GetInstanceInfo 获取
        encounters = {
            [encounterID] = {
                order = 1,                  -- 首领顺序
                events = {173, 174, 175},  -- 该首领的事件 ID
                journalID = 2769,          -- 副本日志 ID
                privateAuras = {            -- 该首领的法术 ID
                    1261276,
                    {1235865, 1276586},     -- 数组表示相关法术组
                    1239825,
                }
            },
            ["trash"] = {
                order = 5,
                privateAuras = {1238084, ...}
            }
        }
    }
}
```

#### `addon.data.INSTANCE_JOURNAL` - 副本日志映射

```lua
addon.data.INSTANCE_JOURNAL = {
    [journalID] = mapID,  -- 日志 ID → 地图 ID 映射
    [2859] = 1309,
}
```

#### `addon.data.SPELL_FLAGS` - 法术标志

```lua
addon.data.SPELL_FLAGS = {
    [0] = {flag = "图标或颜色代码", text = L["翻译键"]},  -- 坦克
    [1] = {flag = "...", text = L["SpellFlagDamager"]},   -- 输出
    [2] = {flag = "...", text = L["SpellFlagHealer"]},    -- 治疗
    -- ...
    [14] = {flag = "|cffffffffT|r", text = L["SpellFlagTextWarning"]},  -- 文字警告
}
```

### 5.2 添加新副本

1. **获取副本 ID**（mapID 和 journalID）
2. **在 `MAP_ENCOUNTER_EVENTS` 中添加副本**：
   ```lua
   [1309] = {
       name = select(1, EJ_GetInstanceInfo(1309)) or "副本名称",
       encounters = { ... }
   }
   ```
3. **添加所有首领**，确保 `order` 值正确递增
4. **在 `INSTANCE_JOURNAL` 中添加映射**：
   ```lua
   [2859] = 1309,
   ```

### 5.3 添加新首领

1. 获取 `encounterID` 和 `journalID`
2. 获取该首领的所有 `eventID` 和 `spellID`
3. 在对应副本的 `encounters` 中添加条目
4. 确保 `order` 值正确

---

## 6. 重要概念

### 6.1 核心 API 层级

```
Module Code
    ↓
addon.core (Facade)
    ↓
├── ModuleHandler (模块管理)
├── EventsHandler (事件管理)
├── DBHandler (数据管理)
└── Utility (工具)
```

### 6.2 模块启用/禁用

- 模块只在 `addon.db[modKey]["Enabled"] == true` 时初始化
- 更改 Enabled 状态时：
  - 若启用：调用 `addon.core:LoadModule(modKey)`
  - 若禁用：显示"需要重载"对话框

### 6.3 状态系统

全局状态定义在 `EventsHandler:InitializeStates()` 中：
- `instanceInfo` - 当前副本信息（难度、ID）
- `encounterInfo` - 当前遭遇战信息（首领 ID、名称）
- `interfaceNumber` - 游戏版本号

模块可以监听这些状态的变化：
```lua
addon.core:RegisterStateMonitor("instanceInfo", "MyModule", function(delta)
    print("Instance changed:", delta)
end)
```

### 6.4 测试模式

- 全局：`addon.core:TestMode()` - 切换所有模块的测试模式
- 单模块：`addon.core:TestModule(mod)` - 切换特定模块的测试模式
- 查询：`addon.core:IsTestOn()` - 检查测试模式状态

---

## 7. 迁移指南（从旧版本）

### 旧 4.x 结构 → 新 5.0 结构

| 旧文件 | 新位置 | 变化 |
|-------|--------|------|
| `utilities.lua` | `Core/Utility.lua` | 重命名为 Utility |
| `configure.lua` | `Core/Initialize.lua` | 合并到初始化流程 |
| `main.lua` | `Core/Initialize.lua` | 合并到初始化流程 |
| `core.lua` | 拆分为 4 个处理器 | 完全重构 |
| `GUI.lua` | `Configs/GUIUtility.lua` | 组件工厂集中管理 |

### 代码兼容性

- 模块代码基本不变（`Initialize`、`RegisterEvents` 等方法保持）
- 对 `addon.core:*` 的调用完全兼容（通过 Facade）
- 对 `addon.Utilities:*` 的调用需改为 `addon.Utility:*`
- GUI 工厂函数调用保持兼容（`addon.GUI:Create*`）

---

## 8. 总结

**5.0 架构的核心优势：**
- ✅ **完全解耦**：四个独立的处理器各司其职
- ✅ **清晰的加载顺序**：通过 XML 文件管理
- ✅ **强大的 API 统一**：Facade 模式对外提供一致接口
- ✅ **灵活的模块系统**：模块可独立开发、加载、卸载
- ✅ **强大的事件系统**：支持游戏事件和自定义状态
- ✅ **现代化的 GUI**：模块化 UI 组件库

**开发工作流程：**
1. 编写模块（`Modules/<Name>.lua`）
2. 编写配置面板（`Configs/<Name>.lua`）
3. 更新数据（`data.lua`，如需要）
4. 在 `Configs/configs.xml` 或 `Modules/modules.xml` 中注册文件
5. 测试并验证功能

**主要维护任务：**
- 定期更新 `data.lua` 中的副本和首领数据
- 维护法术标志映射
- 监控模块的启用/禁用状态
- 通过斜杠命令 `/hbes` 管理插件
