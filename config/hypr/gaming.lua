-- Gaming module for Hyprland
-- Auto-tags game windows (`game` / `tearing`), applies fullscreen optimizations,
-- loads persistent DMS override rules, toggles tearing/VRR & DMS power/DND hooks,
-- and keeps Steam, Wine launcher, and AION2 DPS meter window rules together.

local dataHome = os.getenv('XDG_DATA_HOME')
if not dataHome or dataHome == '' then dataHome = os.getenv('HOME') .. '/.local/share' end

local overridesFile = dataHome .. '/hyprland/game-overrides.tsv'

local function notifyGaming(title, body)
  local safeTitle = title:gsub("'", "'\\''")
  local safeBody = body:gsub("'", "'\\''")
  hl.exec_cmd(
    string.format(
      "sh -c 'if command -v dms >/dev/null 2>&1; then dms ipc call toast infoWith '''%s''' '''%s''' \"\" gaming; elif command -v notify-send >/dev/null 2>&1; then notify-send '''%s''' '''%s'''; fi'",
      safeTitle,
      safeBody,
      safeTitle,
      safeBody
    )
  )
end

------------------------------
---- GAME WINDOW TAGGING -----
------------------------------

hl.window_rule({
  name = 'proton-game-tag',
  match = {
    xdg_tag = 'proton-game',
  },
  tag = '+game',
})

hl.window_rule({
  name = 'steam-apps-tag',
  match = {
    initial_class = 'steam_app_.*',
  },
  tag = '+game',
})

hl.window_rule({
  name = 'gamescope-tag',
  match = {
    class = '^gamescope$',
  },
  tag = '+game',
})

hl.window_rule({
  name = 'minecraft-tag',
  match = {
    class = 'Minecraft.*',
  },
  tag = '+game',
})

hl.window_rule({
  name = 'native-and-emu-games-tag',
  match = {
    class = '(?i)^(cs2|dota2|hl2_linux|osu!|ryujinx|yuzu|rpcs3|dolphin-emu|retroarch|sober|aion.*)$',
  },
  tag = '+game',
})

------------------------------
---- SHARED GAME RULES -------
------------------------------

-- Fullscreen optimizations applied to `game` and `tearing` tagged windows
local gameRules = {
  border_size = 0,
  rounding = 0,
  decorate = false,
  force_rgbx = true,
  sync_fullscreen = true,
  no_anim = true,
  no_blur = true,
  no_dim = true,
  no_max_size = true,
  no_shadow = true,
  no_glow = true,
  no_wobble = true,
  persistent_size = true,
  opaque = true,
  fullscreen_state = '2 2',
  no_shortcuts_inhibit = false,
}

-- Tearing = everything above + immediate frame presentation
local tearingExtras = {
  immediate = true,
}

local function applyGameRules(tag, extras)
  local rule = {
    name = tag .. '-games',
    match = { tag = tag, fullscreen = true },
  }

  for key, value in pairs(gameRules) do
    rule[key] = value
  end

  for key, value in pairs(extras or {}) do
    rule[key] = value
  end

  hl.window_rule(rule)

  -- Non-fullscreen/windowed game defaults (stays on whichever workspace it was launched on)
  hl.window_rule({
    name = tag .. '-game-windows',
    match = { tag = tag },
    content = 'game',
    center = true,
    idle_inhibit = 'always',
    no_shortcuts_inhibit = false,
  })
end

applyGameRules('game')
applyGameRules('tearing', tearingExtras)

-- Gamescope micro-compositor always runs fullscreen with immediate presentation
hl.window_rule({
  name = 'gamescope-instance',
  match = { class = '^gamescope$' },
  fullscreen = true,
  immediate = true,
})

------------------------------------------
---- LAUNCHERS, STEAM & GAME OVERLAYS ----
------------------------------------------

-- AION2 DPS meter overlay: keep the meter HUD floating, pinned, and frameless.
-- Note: on Wayland an app cannot draw over a *truly* fullscreen game — run AION2
-- maximized/borderless (Super+F) or windowed for the meter to be visible.
hl.window_rule({
  name = 'aion-dps-meter-overlay',
  match = {
    class = '(?i)^(a2tools-dps-meter|com\\.a2tools\\.dps-meter)$',
    title = '^A2Tools DPS Meter$',
  },
  float = true,
  pin = true,
  no_blur = true,
  no_shadow = true,
  border_size = 0,
})

-- AION2 DPS meter plugin HUD widgets (titled "<Plugin> · <widget>"):
-- float, pin, and render frameless like the main overlay.
hl.window_rule({
  name = 'aion-dps-meter-widgets',
  match = {
    class = '(?i)^(a2tools-dps-meter|com\\.a2tools\\.dps-meter)$',
    title = '.* · .*',
  },
  float = true,
  pin = true,
  no_blur = true,
  no_shadow = true,
  border_size = 0,
})

-- AION2 DPS meter secondary windows (Settings, History, Details, Plugins dock):
-- float without pinning over games or forcing center (the app restores placement).
hl.window_rule({
  name = 'aion-dps-meter-dialogs',
  match = {
    class = '(?i)^(a2tools-dps-meter|com\\.a2tools\\.dps-meter)$',
    title = 'negative:(^A2Tools DPS Meter$|.* · .*)',
  },
  float = true,
})

-- Float and center Wine/Proton installers, setup wizards, launchers, and utilities
-- so dwindle tiling doesn't stretch fixed-size dialogs or offset XWayland cursor rects
hl.window_rule({
  name = 'wine-installers-and-launchers',
  match = {
    class = '(?i)^(.*(setup|install|unins|autorun|launcher|updater|patcher|crash|winecfg|explorer|regedit|taskmgr|protontricks|winetricks).*\\.exe)$',
  },
  float = true,
  center = true,
})

-- Main Steam application window launches maximized
hl.window_rule({
  name = 'steam-main-maximized',
  match = {
    class = '^steam$',
    title = '^Steam$',
  },
  maximize = true,
})

-- Steam secondary windows (Sign in, Friends List, Settings, Chat, etc.)
-- launch floating with natural size and placement
hl.window_rule({
  name = 'steam-secondary-floating',
  match = {
    class = '^steam$',
    title = 'negative:^Steam$',
  },
  float = true,
  persistent_size = true,
})

-- Ensure Steam main window maximizes reliably even when title updates asynchronously
hl.on('window.open', function(w)
  if w.class ~= 'steam' then return end

  local function maximize_if_main(win)
    if win.title == 'Steam' or win.initial_title == 'Steam' then
      hl.dispatch(hl.dsp.window.fullscreen({ mode = 'maximized', window = win }))
      return true
    end
    return false
  end

  if maximize_if_main(w) then return end

  local sub
  sub = hl.on('window.title', function(tw)
    if tw.address ~= w.address then return end
    if tw.title == 'Steam' then
      sub:remove()
      hl.dispatch(hl.dsp.window.fullscreen({ mode = 'maximized', window = tw }))
    end
  end)
end)

------------------------------
---- GAME OVERRIDES MENU -----
------------------------------

local function escapeRegex(s) return (s:gsub('[%^%$%(%)%.%[%]%*%+%?%-{}|\\]', '\\%0')) end

local function loadOverrides()
  local f = io.open(overridesFile, 'r')
  if not f then return end

  for line in f:lines() do
    local class, flags = line:match('^(.-)\t(.*)$')

    if class and class ~= '' then
      local match = { class = '^' .. escapeRegex(class) .. '$' }

      for flag in flags:gmatch('[^,]+') do
        if flag == 'game' or flag == 'tearing' then
          hl.window_rule({
            name = class .. '-override-' .. flag,
            match = match,
            tag = '+' .. flag,
          })
        elseif flag == 'no_vrr' then
          hl.window_rule({
            name = class .. '-override-no_vrr',
            match = match,
            no_vrr = true,
          })
        end
      end
    end
  end

  f:close()
end

loadOverrides()

-- DMS-backed game override menu for focused window (falls back to window picker if empty)
hl.bind(modkey .. ' + SHIFT + G', hl.dsp.exec_cmd('game-override-menu'), {
  desc = 'Game overrides menu (DMS)',
})

------------------------------
---- GAME TAG / TRACKING -----
------------------------------

local GAME_TAGS = { 'game', 'tearing' }
local TEARING_TAGS = { 'tearing' }

local function hasAnyTag(win, wanted)
  if not win or not win.tags then return false end
  for _, tag in ipairs(win.tags) do
    for _, name in ipairs(wanted) do
      if tag == name or tag == name .. '*' then return true end
    end
  end
  return false
end

-- Calls setActive(true) when the first matching window appears and
-- setActive(false) when the last one closes. Also rebuilds after a reload.
local function trackTaggedWindows(tags, setActive)
  local tracked, active = {}, false

  local function update()
    local now = next(tracked) ~= nil
    if now ~= active then
      active = now
      setActive(now)
    end
  end

  hl.on('window.open', function(win)
    if hasAnyTag(win, tags) then
      tracked[win.address] = true
      update()
    end
  end)

  hl.on('window.close', function(win)
    if tracked[win.address] then
      tracked[win.address] = nil
      update()
    end
  end)

  for _, win in ipairs(hl.get_windows()) do
    if hasAnyTag(win, tags) then tracked[win.address] = true end
  end
  update()
end

----------------------------
---- GAME TEARING HOOK -----
----------------------------

local tearingEnabled = false
local stateFile = '/tmp/hypr-tearing-state'

local function stateFileExists()
  local file = io.open(stateFile, 'r')
  if file then
    file:close()
    return true
  end
  return false
end

local function enableTearing()
  if tearingEnabled then return end

  local wasAlreadyEnabled = stateFileExists()

  hl.config({
    general = { allow_tearing = true },
    misc = { vrr = 0 },
    render = { direct_scanout = 0 },
  })

  local f = io.open(stateFile, 'w')
  if f then f:close() end

  if not wasAlreadyEnabled then notifyGaming('Gaming Mode', 'Tearing Enabled // VRR Disabled') end

  tearingEnabled = true
end

local function disableTearing()
  if not tearingEnabled then return end

  hl.config({
    general = { allow_tearing = false },
    misc = { vrr = 3 },
    render = { direct_scanout = 2 },
  })

  os.remove(stateFile)
  notifyGaming('Gaming Mode', 'Tearing Disabled // VRR Enabled')

  tearingEnabled = false
end

trackTaggedWindows(TEARING_TAGS, function(on)
  if on then
    enableTearing()
  else
    disableTearing()
  end
end)

-------------------------------------
---- GAME PERFORMANCE & DND HOOK ----
-------------------------------------

local gamePerfEnabled = false

local function setGamePerf(enabled)
  if enabled == gamePerfEnabled then return end
  gamePerfEnabled = enabled

  if enabled then
    hl.exec_cmd(
      "sh -c 'if command -v dms >/dev/null 2>&1; then dms ipc call powerprofile set performance; dms ipc call notifications enableDoNotDisturbIndefinitely; dms ipc call inhibit enable; else command -v powerprofilesctl >/dev/null 2>&1 && powerprofilesctl set performance; command -v noctalia >/dev/null 2>&1 && noctalia msg notification-dnd-set on; fi'"
    )
  else
    hl.exec_cmd(
      "sh -c 'if command -v dms >/dev/null 2>&1; then dms ipc call powerprofile set balanced; dms ipc call notifications disableDoNotDisturb; dms ipc call inhibit disable; else command -v powerprofilesctl >/dev/null 2>&1 && powerprofilesctl set balanced; command -v noctalia >/dev/null 2>&1 && noctalia msg notification-dnd-set off; fi'"
    )
  end
end

trackTaggedWindows(GAME_TAGS, setGamePerf)

--------------------------------------
---- FLOATING FULLSCREEN CASE FIX ----
--------------------------------------

hl.on('window.fullscreen', function(w)
  if w == nil or not w.floating or w.fullscreen == 0 then return end
  if not hasAnyTag(w, GAME_TAGS) then return end
  hl.dispatch(hl.dsp.window.float({ window = w, action = 'unset' }))
end)
