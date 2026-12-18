# Crayon reference artwork

The approved three 1672 × 941 reference sheets are kept intact under
`assets/art/reference/`: `title.webp`, `map.webp`, and `level.webp`.
They were provided with the UI revision request. Do not replace them with
procedural approximations or stretch their characters to collision rectangles.

The title uses the complete approved painting. Its PLAY and about hit regions
share the same fitted reference canvas. The chapter map draws individual atlas
regions, while selection, chapter labels, completion checks and locks remain
controlled by Progress. It does not display a static screenshot of game progress.

All live lettering uses Schoolbell through UiTheme, including player tags,
About, help and story captions. The Apache License is next to the font.
Artwork lettering remains part of the original reference sheets.

CG panels are displayed using their visible ink bounds. Captions follow the
illustration, with no page counter. The opening and ending retain their existing
input grace periods, skip controls and authored timing.

Game physics and room geometry are unchanged. Trolley, dryer and door artwork
have independent, aspect-preserving display bounds. Dye and gel use diagonal
crayon hatching; their collision shapes are unchanged.

Run the existing regression suite and `tests/test_ui_layout.gd` with a renderer.
The latter saves actual title, map selections, help, CG and room screenshots in
`.godot/ui-layout/`, at 1280×720, ultrawide and portrait window sizes. GitHub
Actions publishes those PNGs as the `crayon-ui-captures` artifact.
