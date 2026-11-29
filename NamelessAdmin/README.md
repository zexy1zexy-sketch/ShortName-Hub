# Nameless Admin

Standalone client utility panel, kept on the `nameless-admin` branch so it does not alter the ShortName Hub main branch.

## Loadstring

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/zexy1zexy-sketch/ShortName-Hub/refs/heads/nameless-admin/NamelessAdmin/loader.lua"))()
```

## UI
- Dark charcoal panel with purple outlines, based on the supplied visual reference.
- Compact icon-grid navigation.
- Draggable window and close control.
- Home actions, Commands, Player information, Camera and Audio sections.
- Command bar toggled with RightControl (keyboard).

## Implemented local commands
`help`, `commands`, `speed [number]`, `jump [number]`, `gravity [number]`, `fly`, `noclip`, `fullbright`, `fov [number]`, `info`, `reset`, `hidegui`, `showgui`, `rejoin`.

## Scope and limitations
This is a client-side utility panel. It does not grant server administrator permissions, execute remote events, or control other players. Server moderation commands must be implemented and permission-checked by the owner inside their own Roblox experience. Some controls are keyboard-oriented; mobile touch movement for flight needs a dedicated on-screen joystick and is not included in this first build.

The command catalog discussed separately is not represented as 510 fully implemented commands here. Only commands listed above are implemented in this version.
