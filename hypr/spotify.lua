-- yash.spotify: hide Spotify on close instead of quitting it.
--
-- The bar widget reads playback from Spotify's MPRIS feed, which disappears
-- when the app quits. With this file loaded, SUPER + W on a Spotify window
-- moves it to a hidden special workspace, so playback (and the widget) keep
-- going. Every other window closes as usual, and SUPER + Q still closes any
-- window, Spotify included. The widget's "Open Spotify" brings the window back;
-- its "Quit Spotify" button also quits.
--
-- Load it after Omarchy's defaults, e.g. at the end of ~/.config/hypr/hyprland.lua:
--   dofile(os.getenv("HOME") .. "/.config/omarchy/plugins/yash.spotify/hypr/spotify.lua")

local function active_window_is_spotify()
  local window = hl.get_active_window()
  return window ~= nil and (window.class or ""):lower() == "spotify"
end

local function close_or_hide_spotify()
  if active_window_is_spotify() then
    hl.dispatch(hl.dsp.window.move({ workspace = "special:spotify", follow = false }))
  else
    hl.dispatch(hl.dsp.window.close())
  end
end

local function close_spotify()
  hl.dispatch(hl.dsp.window.close())
end

o.rebind("SUPER + W", "Close window (hides Spotify)", close_or_hide_spotify)
o.rebind("SUPER + Q", "Close window", close_spotify)
