# Scissors cursor

Crayon scissors with steel blades and red handles, like chapter 2's, drawn by `tools/art/make_cursor.py` into
`assets/art/ui/cursor/`: `scissors_open.png` and `scissors_closed.png`. Both are transparent
64×64 images with one dark outline and a thin rim of paper for dark backgrounds.

The fixed blade tip at (5, 4) is the hotspot in both poses. Left mouse down closes
the scissors; release opens them. The persistent `ScissorsCursor` autoload works
across scene changes and paused menus, and resets the pose when focus is lost.
Both the arrow and button-hover cursor shapes use the scissors.

The implementation uses Godot's [native custom cursor API](https://docs.godotengine.org/en/stable/tutorials/inputs/custom_mouse_cursor.html).
Textures change only when the pose changes.
