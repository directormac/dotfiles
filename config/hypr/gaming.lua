-- Gaming configuration for Hyprland
-- Window rules, Steam & Proton optimizations, gamemode auto-switching,
-- and gamemode submap keybindings (positioning, float/tile, screenshots, recording).

local Utils = require('utils')
local modkey = cfg.modkey or 'SUPER'

--------------------------------------------------------------------------------
-- 1. GAME WINDOW RULES
--------------------------------------------------------------------------------

-- Gamescope micro-compositor
hl.window_rule({
  name = 'gamescope-instance',
  match = { class = '^gamescope$' },
  fullscreen = true,
  immediate = true, -- Allow tearing for minimum input latency / direct scanout
  no_shortcuts_inhibit = false, -- Allow gamescope to capture and handle shortcut inhibition
  idle_inhibit = 'always', -- Inhibit display sleep while in-game
})

-- Steam Proton, Wine, and native Linux games
hl.window_rule({
  name = 'steam-proton-and-native-games',
  match = {
    class = '(?i)^(steam_app_.*|cs2|dota2|hl2_linux|osu!|ryujinx|yuzu|rpcs3|dolphin-emu|retroarch|sober|aion.*)$',
  },
  immediate = true, -- Allow tearing / direct scanout when fullscreen
  no_shortcuts_inhibit = false, -- Allow SDL/Proton/XWayland pointer & shortcut grabs
  idle_inhibit = 'fullscreen', -- Only inhibit idle when actually fullscreen (not on launchers)
})

-- AION2 DPS meter overlay: keep it floating, pinned across workspaces, and
-- frameless/unblurred so the transparent meter isn't tiled or framed.
-- The class is lowercase on the native Wayland backend but "A2tools-dps-meter"
-- when launched with GDK_BACKEND=x11 (needed for WebKitGTK 2.54 to render),
-- so match case-insensitively.
-- Note: on Wayland an app cannot draw over a *truly* fullscreen game — run AION2
-- borderless/windowed (Super+F in gamemode) for the meter to be visible.
hl.window_rule({
  name = 'aion-dps-meter',
  match = {
    class = '(?i)^(a2tools%-dps%-meter)$',
  },
  float = true,
  pin = true,
  center = true,
  no_blur = true,
  border_size = 0,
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
-- launch floating with natural size and placement (not 50% width/height, not forced center)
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

--------------------------------------------------------------------------------
-- 2. GAMEMODE AUTO-DETECTION & STATE
--------------------------------------------------------------------------------

local is_gamemode_active = false
local is_manual_gamemode = false

local ignored_helper_patterns = {
  'setup',
  'install',
  'unins',
  'autorun',
  'redist',
  'vcredist',
  'dxsetup',
  'fitgirl',
  'dodi',
  'launcher',
  'updater',
  'patcher',
  'splash',
  'bootstrapper',
  'crash',
  'crs%-handler',
  'bugreport',
  'easyanticheat',
  'battleye',
  'winecfg',
  'explorer%.exe',
  'regedit',
  'control%.exe',
  'cmd%.exe',
  'taskmgr',
  'winedbg',
  'winetricks',
  'protontricks',
}

local known_games = {
  ['cs2'] = true,
  ['dota2'] = true,
  ['hl2_linux'] = true,
  ['osu!'] = true,
  ['ryujinx'] = true,
  ['yuzu'] = true,
  ['rpcs3'] = true,
  ['dolphin-emu'] = true,
  ['retroarch'] = true,
  ['sober'] = true,
  ['wow.exe'] = true,
  ['wowclassic.exe'] = true,
  ['aion.bin'] = true,
  ['aion.exe'] = true,
  ['aionclassic.exe'] = true,
  ['aion2.exe'] = true,
  ['aion'] = true,
  ['aion2'] = true,
  ['aion 2'] = true,
}

local function is_ignored_helper(win)
  local c = (win.class or ''):lower()
  local ic = (win.initial_class or ''):lower()
  local t = (win.title or ''):lower()
  local it = (win.initial_title or ''):lower()

  for _, pat in ipairs(ignored_helper_patterns) do
    if c:match(pat) or ic:match(pat) or t:match(pat) or it:match(pat) then return true end
  end
  return false
end

local function is_fullscreen_game(win)
  if not win or not win.class or win.class == '' then return false end
  local c = win.class:lower()
  local t = (win.title or ''):lower()

  -- Gamescope is always a fullscreen game micro-compositor
  if c == 'gamescope' then return true end

  -- Never isolate bindings for non-fullscreen windows (splash screens, launchers, installers, floating dialogs)
  if (win.fullscreen or 0) == 0 then return false end

  -- Never isolate bindings for installers, launchers, crash handlers, or Wine utilities even if maximized
  if is_ignored_helper(win) then return false end

  -- Steam Proton games (class is always "steam_app_<appid>")
  if c:match('^steam_app_') then return true end

  -- Known standalone native games & emulators
  if known_games[c] then return true end

  -- Fullscreen Windows executables via Wine / Proton / Bottles / Lutris / Heroic
  if c:match('%.exe$') or t:match('%.exe$') then return true end

  return false
end

-- Forward declaration of set_mouse_lock
local set_mouse_lock

local function set_gamemode(enabled, manual_toggle)
  if manual_toggle then is_manual_gamemode = enabled end
  if enabled and not is_gamemode_active then
    is_gamemode_active = true
    hl.dispatch(hl.dsp.submap('gamemode'))
    -- Lock mouse/monitor focus so cursor brushing the edge of a second monitor
    -- or background window activation doesn't steal focus and drop Wine's ClipCursor grab
    hl.config({
      input = {
        follow_mouse = 0,
      },
      misc = {
        mouse_move_focuses_monitor = false,
        focus_on_activate = false,
      },
    })
    hl.exec_cmd('dms ipc call notifications enableDoNotDisturbIndefinitely')
    if manual_toggle then
      hl.exec_cmd("hyprctl notify 5 2000 'rgb(a6e3a1)' 'GameMode: bindings & cursor focus isolated'")
    end
  elseif not enabled and is_gamemode_active then
    is_gamemode_active = false
    is_manual_gamemode = false
    if set_mouse_lock then set_mouse_lock(false) end
    hl.dispatch(hl.dsp.submap('reset'))
    hl.config({
      input = {
        follow_mouse = 1,
      },
      misc = {
        mouse_move_focuses_monitor = true,
        focus_on_activate = true,
      },
    })
    hl.exec_cmd('dms ipc call notifications disableDoNotDisturb')
    if manual_toggle then hl.exec_cmd("hyprctl notify 1 2000 'rgb(cba6f7)' 'GameMode: normal bindings restored'") end
  end
end

cfg.gamemode = {
  set = set_gamemode,
}

local function evaluate_gamemode()
  local win = hl.get_active_window()
  if is_fullscreen_game(win) then
    set_gamemode(true, false)
  elseif not is_manual_gamemode then
    set_gamemode(false, false)
  end
end

hl.on('window.active', function() evaluate_gamemode() end)
hl.on('window.fullscreen', function() evaluate_gamemode() end)
hl.on('window.close', function() evaluate_gamemode() end)

--------------------------------------------------------------------------------
-- 3. MOUSE BUTTON LOCK (LMB + RMB TOGGLE)
--------------------------------------------------------------------------------

local mouse_lock_active = false
set_mouse_lock = function(active)
  if mouse_lock_active == active then return end
  mouse_lock_active = active

  -- Hold LMB and RMB together, so both arrive as held-down buttons
  for _, button in ipairs({ 'mouse:272', 'mouse:273' }) do
    hl.dispatch(hl.dsp.send_key_state({
      mods = '',
      key = button,
      state = active and 'down' or 'up',
    }))
  end
end
cfg.gamemode_set_mouse_lock = set_mouse_lock

--------------------------------------------------------------------------------
-- 4. GAMEMODE BINDINGS & SUBMAP
--------------------------------------------------------------------------------

-- Toggle Gamemode / Passthrough manually from desktop
hl.bind(modkey .. ' + F1', function()
  if cfg.gamemode then
    cfg.gamemode.set(true, true)
  else
    hl.dispatch(hl.dsp.submap('gamemode'))
  end
end, { desc = 'Enter gamemode (disable Hyprland bindings)', dont_inhibit = true })

hl.define_submap('gamemode', function()
  -- Hold Super key to escape gamemode
  for _, super_key in ipairs({ 'Super_L', 'Super_R' }) do
    hl.bind(super_key, function()
      set_mouse_lock(false)
      if cfg.gamemode then
        cfg.gamemode.set(false, true)
      else
        hl.dispatch(hl.dsp.submap('reset'))
      end
    end, { desc = 'Exit gamemode (hold Super)', long_press = true, dont_inhibit = true })
  end

  -- Escape hatch: modkey + F1 to exit gamemode
  hl.bind(modkey .. ' + F1', function()
    set_mouse_lock(false)
    if cfg.gamemode then
      cfg.gamemode.set(false, true)
    else
      hl.dispatch(hl.dsp.submap('reset'))
    end
  end, { desc = 'Exit gamemode', dont_inhibit = true })

  -- Fullscreen & maximized mode toggles
  hl.bind(
    modkey .. ' + F',
    hl.dsp.window.fullscreen({ mode = 'maximized', action = 'toggle' }),
    { dont_inhibit = true }
  )
  hl.bind(
    modkey .. ' + SHIFT + F',
    hl.dsp.window.fullscreen({ mode = 'fullscreen', action = 'toggle' }),
    { dont_inhibit = true }
  )
  hl.bind(modkey .. ' + CTRL + F', function()
    local win = hl.get_active_window()
    if not win then return end
    if win.fullscreen_client == 2 then
      hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = 0 }))
    else
      hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = 2 }))
    end
  end, { desc = 'Toggle tiled fullscreen', dont_inhibit = true })

  hl.bind(modkey .. ' + SHIFT + Q', hl.dsp.window.close(), { dont_inhibit = true })

  -- Window positioning & floating adjustments (un-fullscreens if needed, floats & centers or tiles)
  hl.bind(
    modkey .. ' + SHIFT + Space',
    Utils.window.toggle_float(),
    { desc = 'Toggle float/tile (center when floated)', dont_inhibit = true }
  )
  hl.bind(modkey .. ' + C', hl.dsp.window.center(), { desc = 'Center window', dont_inhibit = true })
  hl.bind(
    modkey .. ' + ALT + R',
    Utils.window.cycle_resolution(),
    { desc = 'Cycle resolution presets', dont_inhibit = true }
  )
  hl.bind(modkey .. ' + ALT + P', hl.dsp.window.pin(), { desc = 'Pin floating companion window', dont_inhibit = true })
  hl.bind(modkey .. ' + mouse:272', hl.dsp.window.drag(), { mouse = true, dont_inhibit = true })
  hl.bind(modkey .. ' + mouse:273', hl.dsp.window.resize(), { mouse = true, dont_inhibit = true })

  -- Keyboard window resizing in gamemode
  hl.bind(
    modkey .. ' + equal',
    Utils.window.resize({ x = '5%', y = 0, relative = true }),
    { repeating = true, dont_inhibit = true }
  )
  hl.bind(
    modkey .. ' + minus',
    Utils.window.resize({ x = '-5%', y = 0, relative = true }),
    { repeating = true, dont_inhibit = true }
  )
  hl.bind(
    modkey .. ' + SHIFT + equal',
    Utils.window.resize({ x = 0, y = '5%', relative = true }),
    { repeating = true, dont_inhibit = true }
  )
  hl.bind(
    modkey .. ' + SHIFT + minus',
    Utils.window.resize({ x = 0, y = '-5%', relative = true }),
    { repeating = true, dont_inhibit = true }
  )

  -- Screenshots & Screen Recording inside gamemode
  hl.bind(
    'Print',
    hl.dsp.exec_cmd('dms screenshot full && hyprctl notify 1 1500 "rgb(a6e3a1)" "Screenshot Captured"'),
    { desc = 'Instant game screenshot to clipboard + file', dont_inhibit = true }
  )
  hl.bind(
    'CTRL + Print',
    hl.dsp.exec_cmd('dms ipc call quickCapture screenshot region copy'),
    { desc = 'Screenshot region to clipboard', dont_inhibit = true }
  )
  hl.bind(
    'ALT + Print',
    hl.dsp.exec_cmd('dms screenshot window && hyprctl notify 1 1500 "rgb(a6e3a1)" "Game Window Captured"'),
    { desc = 'Screenshot active window to clipboard + file', dont_inhibit = true }
  )
  hl.bind(
    'SHIFT + Print',
    hl.dsp.exec_cmd('dms ipc call quickCapture screenshot region edit'),
    { desc = 'Screenshot region to editor', dont_inhibit = true }
  )
  hl.bind(
    modkey .. ' + Print',
    hl.dsp.exec_cmd('dms ipc call quickCapture menu'),
    { desc = 'DMS Quick Capture Menu', dont_inhibit = true }
  )
  hl.bind(
    modkey .. ' + SHIFT + C',
    hl.dsp.exec_cmd('dms ipc call quickCapture menu'),
    { desc = 'DMS Quick Capture Menu', dont_inhibit = true }
  )
  hl.bind(
    modkey .. ' + ALT + Print',
    hl.dsp.exec_cmd(
      'sh -c \'if dms ipc call quickCapture recordStatus | grep -Fq \'"isRecording":true\'; then dms ipc call quickCapture recordStop && hyprctl notify 1 2000 "rgb(f38ba8)" "Screen Recording Stopped"; else dms ipc call quickCapture recordToggle full && hyprctl notify 1 2000 "rgb(a6e3a1)" "Screen Recording Started"; fi\''
    ),
    { desc = 'Toggle screen recording', dont_inhibit = true }
  )

  -- Toggle holding down both Left and Right Mouse Button via thumb button 275
  hl.bind(
    'ALT + mouse:275',
    function() set_mouse_lock(not mouse_lock_active) end,
    { desc = 'Toggle hold Left + Right Mouse Button', dont_inhibit = true }
  )

  -- Window movement in gamemode (tiling left/right, center when floated)
  local gamemode_move_binds = {
    { key = 'H', direction = 'left' },
    { key = 'L', direction = 'right' },
    { key = 'J', direction = 'down' },
    { key = 'K', direction = 'up' },
    { key = 'left', direction = 'left' },
    { key = 'right', direction = 'right' },
    { key = 'down', direction = 'down' },
    { key = 'up', direction = 'up' },
  }
  for _, bind in ipairs(gamemode_move_binds) do
    hl.bind(modkey .. ' + ' .. bind.key, hl.dsp.focus({ direction = bind.direction }), { dont_inhibit = true })
    hl.bind(
      modkey .. ' + SHIFT + ' .. bind.key,
      Utils.window.move(bind.direction),
      { desc = 'Move window ' .. bind.direction .. ' (center when floated)', dont_inhibit = true }
    )
  end

  -- Workspaces in gamemode:
  -- Switch workspaces with modkey + [0-9]
  -- Move active window to a workspace with modkey + SHIFT + [0-9]
  for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(modkey .. ' + ' .. key, hl.dsp.focus({ workspace = i }), {
      desc = 'Move to workspace ' .. key,
      dont_inhibit = true,
    })
    hl.bind(modkey .. ' + SHIFT + ' .. key, hl.dsp.window.move({ workspace = i }), {
      desc = 'Move window to workspace ' .. key,
      dont_inhibit = true,
    })
  end
end)
