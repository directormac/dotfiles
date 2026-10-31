-- https://wiki.hypr.land/configuring/core/monitors/

hl.monitor({ output = '', mode = 'preferred', position = 'auto', scale = 'auto' })

--- https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/#rules

local workspaces = {
  { id = '1', default_name = '一', is_default = true, persistent = true },
  {
    id = '2',
    default_name = '二',
    on_created_empty = function(ws) hl.exec_cmd('ghostty', { workspace = ws.addressable_name, maximize = true }) end,
  },
  { id = '3', default_name = '三', layout = 'scrolling' },
  {
    id = '4',
    default_name = '四',
    on_created_empty = function() hl.exec_cmd('dms ipc call spotlight toggle') end,
  },
  { id = '5', default_name = '五' },
  { id = '6', default_name = '六', is_default = true, persistent = true },
  { id = '7', default_name = '七' },
  { id = '8', default_name = '八' },
  { id = '9', default_name = '九' },
  { id = '10', default_name = '十' },
}

local created_empty_handlers = {}
for _, ws in ipairs(workspaces) do
  if ws.on_created_empty then created_empty_handlers[ws.id] = ws.on_created_empty end
end

hl.on('workspace.created', function(ws)
  if not ws or not ws.is_empty then return end
  local key = ws.id and tostring(ws.id) or ws.addressable_name
  local handler = created_empty_handlers[key]
  if handler then handler(ws) end
end)

if cfg.hostname == 'super' then
  -- "urgent": "",
  -- "focused": "",
  -- "default": ""

  hl.config({ misc = { vrr = 3 }, render = { cm_auto_hdr = 0 } })

  local primary = 'DP-2'
  local secondary = 'DP-3'

  hl.monitor({
    output = primary,
    mode = '2560x1440@164.96',
    position = '0x0',
    scale = 1.0,
  })

  hl.monitor({
    output = secondary,
    mode = '2560x1440@143.97',
    position = '2560x0',
    scale = 1.0,
  })

  for i, ws in ipairs(workspaces) do
    -- Lua 1-indexed math: 1,2,3,4,5 go to DP-2. 6,7,8,9,10 go to DP-3.
    local monitor_target = (i <= 5) and primary or secondary
    hl.workspace_rule({
      workspace = ws.id,
      default_name = ws.default_name,
      monitor = monitor_target,
      persistent = ws.persistent or false,
      default = ws.is_default or false,
      layout = ws.layout or 'dwindle',
    })
  end
else
  for i, ws in ipairs(workspaces) do
    hl.workspace_rule({
      workspace = ws.id,
      default_name = ws.default_name,
      persistent = ws.persistent or false,
      default = (i == 1),
      layout = ws.layout or 'dwindle',
    })
  end
end
