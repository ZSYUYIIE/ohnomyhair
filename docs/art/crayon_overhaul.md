# Crayon UI restoration

The campaign uses white paper, empty space, hand lettering, pink twin tails and a blue forward quiff. Eyes are dots and the generated characters have no mouths. All interface text remains English. Yellow marks selection and primary actions.

The title is now a responsive, hand-lettered composition assembled from the recovered generated story illustration. The friends are the largest subjects, followed by the scissors, then the small assistant. PLAY has an irregular yellow loop. The chapter map uses four recovered generated prop cutouts, a dashed route and a single yellow selection ring. Only the selected chapter name and GO appear below the route. Locked stops explain how to unlock them.

The paper HUD contains portraits, hearts and room markers. The entire unchanged room is fitted below the header; white side gutters hide neighboring rooms. Contextual hints appear individually near the players; the complete guide remains available through F1/H and pause. Pause, help, story collections, results and cutscenes share the hand-lettered paper theme.

## Recovered art and provenance

The generated character strips, portraits, runtime props, enemies and all 11 opening and 7 ending images are reused from the uploaded crayon work. Patrick Hand is restored byte-for-byte from google/fonts (blob fb45ccdbd344ab7f9f4ae98792521405e48cda3e) with its SIL Open Font License.

The original generated title image and some source atlases did not survive the temporary workspace reset and had not been uploaded. They are not represented as recovered originals. The title is reconstructed in `scenes/ui/crayon_cover.gd` using recovered assets; the missing scissors cutout reuses the generated runtime scissors image. Missing shared drawing helpers, chapter UI and theme integration have been reconstructed from their callers and the agreed design. The shipped game does not depend on the lost master atlases.

Level geometry, collision scenes, input timing, abilities, progress/save rules and cutscene timings remain unchanged. Existing gameplay and navigation regressions plus renderer layout/mouse tests run in `.github/workflows/crayon-validation.yml`. Check that workflow's result for engine validation; this document does not claim a manual controller playthrough.
