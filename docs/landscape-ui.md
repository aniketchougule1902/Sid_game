# Landscape instrument layout

The portrait HUD takes its visual vocabulary from the original Gemini Neon High board. The wide layout uses the native Dot-generated landscape reference independently of the portrait layout, keeping the playable view unobstructed.

- Top left: act, chapter objective, crossing count and any player-authored memory knot.
- Top center: fixed north-up compass, which provides orientation but never reveals the route.
- Top right: local life indicators and pause.
- Bottom left: real movement stick; bottom right: equally styled cardinal gate controls with disabled states for unavailable gates. Every interactive target remains at least 48 logical pixels.
- Art direction: muted oxidized bronze, engraved directional marks, dark smoked glass and restrained green patina instead of glossy toy-like buttons. Wide primary actions use dark jade with an aged brass edge.
- No design illustration is used as simulated gameplay. The runtime world remains actual custom Android OpenGL 3 geometry, materials and continuous character animation.

Landscape and portrait are both supported; the layout adapts to available safe area rather than forcing rotation.
