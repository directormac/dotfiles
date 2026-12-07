local M = {}

---Resolve an axis value to logical pixels, returning nil on invalid input.
---  number             -> absolute pixels (no range limit)
---  "5%" / "-10%"      -> percentage of `extent`, restricted to -100%..100%
---  "120"              -> absolute pixels
---  anything malformed -> nil (caller should no-op)
---@param value number|string
---@param extent number logical size of the axis, in pixels
---@return number|nil
local function to_pixels(value, extent)
  if type(value) == 'number' then return value end

  if type(value) == 'string' then
    local num = value:match('^(-?%d*%.?%d+)%%$')
    if num then
      local pct = tonumber(num)
      if pct >= -100 and pct <= 100 then return pct / 100 * extent end
      return nil -- percentage out of range
    end
    return tonumber(value) -- plain absolute pixels, or nil if malformed
  end

  return nil
end

---Like `hl.dsp.window.resize`, but `x`/`y` also accept percentage strings
---("5%", "-10%") resolved against the active monitor's logical size at the moment
---the bind fires. Invalid or out-of-range values are ignored (no resize happens).
---
---  module.window.resize({ x = "5%", y = 0, relative = true })
---  module.window.resize({ x = "50%", y = "50%" })  -- exact size, half the monitor
---
---@param opts { x: number|string, y: number|string, relative?: boolean, window?: HL.WindowSelector }
---@return function dispatcher
function M.resize(opts)
  return function()
    local monitor = hl.get_active_monitor()
    if not monitor then return end

    -- monitor.width/height are physical pixels; resize works in logical pixels.
    local scale = monitor.scale
    local x = to_pixels(opts.x, monitor.width / scale)
    local y = to_pixels(opts.y, monitor.height / scale)
    if x == nil or y == nil then return end

    hl.dispatch(hl.dsp.window.resize({
      x = x,
      y = y,
      relative = opts.relative,
      window = opts.window,
    }))
  end
end
---Toggle floating state of active window, automatically centering it when floated.
---@return function dispatcher
function M.toggle_float()
  return function()
    local win = hl.get_active_window()
    if not win then return end

    if (win.fullscreen or 0) ~= 0 or (win.fullscreen_client or 0) ~= 0 then
      hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = 0 }))
      if not win.floating then hl.dispatch(hl.dsp.window.float({ action = 'set', window = win })) end
      hl.dispatch(hl.dsp.window.center({ window = win }))
      return
    end

    if win.floating then
      hl.dispatch(hl.dsp.window.float({ action = 'unset', window = win }))
    else
      hl.dispatch(hl.dsp.window.float({ action = 'set', window = win }))
      hl.dispatch(hl.dsp.window.center({ window = win }))
    end
  end
end

---Smart window move:
---  - When floating: centers the window on the monitor
---  - When tiled (dwindle): moves window in the given direction (left/right/up/down)
---  - When tiled (scrolling): moves column left/right ('swapcol l/r') or moves window
---@param direction 'left'|'right'|'up'|'down'
---@return function dispatcher
function M.move(direction)
  return function()
    local win = hl.get_active_window()
    if not win then return end

    if win.floating then
      hl.dispatch(hl.dsp.window.center({ window = win }))
      return
    end

    local ws = hl.get_active_workspace()
    local layout = (ws and ws.tiled_layout) or hl.get_config('general.layout')

    if layout == 'scrolling' and (direction == 'left' or direction == 'right') then
      local dir = (direction == 'left') and 'l' or 'r'
      hl.dispatch(hl.dsp.layout('swapcol ' .. dir))
    else
      hl.dispatch(hl.dsp.window.move({ direction = direction, window = win }))
    end
  end
end

local RESOLUTION_PRESETS = {
  { w = 1280, h = 720, label = '1280x720 (720p 16:9)' },
  { w = 1600, h = 900, label = '1600x900 (900p 16:9)' },
  { w = 1920, h = 1080, label = '1920x1080 (1080p 16:9)' },
  { w = 2560, h = 1440, label = '2560x1440 (1440p QHD)' },
}

---Cycle active window through common gaming/desktop resolutions and center it.
---If the window is tiled, automatically floats it first.
---@param presets? { w: number, h: number, label: string }[]
---@return function dispatcher
function M.cycle_resolution(presets)
  presets = presets or RESOLUTION_PRESETS
  return function()
    local win = hl.get_active_window()
    if not win then return end
    if (win.fullscreen or 0) ~= 0 or (win.fullscreen_client or 0) ~= 0 then
      hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = 0 }))
    end

    if not win.floating then hl.dispatch(hl.dsp.window.float({ action = 'set', window = win })) end

    local cur_w = (win.size and win.size.x) or 0
    local cur_h = (win.size and win.size.y) or 0

    local next_idx = 1
    for i, p in ipairs(presets) do
      if math.abs(cur_w - p.w) <= 16 and math.abs(cur_h - p.h) <= 16 then
        next_idx = (i % #presets) + 1
        break
      end
    end

    local target = presets[next_idx]
    hl.dispatch(hl.dsp.window.resize({
      x = target.w,
      y = target.h,
      relative = false,
      window = win,
    }))
    hl.dispatch(hl.dsp.window.center({ window = win }))
    hl.exec_cmd(string.format("hyprctl notify 1 1500 'rgb(cba6f7)' 'Resolution: %s'", target.label))
  end
end

return M
