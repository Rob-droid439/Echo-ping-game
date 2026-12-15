# Fassaden-Umsetzung — Abnahme

## Exportierte Stufen

### Stufe A — Materialbasis
- Neue Beton-Materialfamilien: neutral und warm
- Neue Metallmaterialien: anthrazit und gedämpftes Stahlblaugrau
- Gedimmtes Glas und dunkles Tür-/Technikmetall
- Fenstersets wurden von leuchtenden/pastelligen Varianten auf gedimmte neutrale Glaswerte reduziert
- Exportierte GLBs: `EchoCart_L1.glb`, `EchoCart_L2.glb`

### Stufe B — Fugen und Verwitterung
- Neue PBR-Texturen:
  - `art_facade_panel.png` mit metrischen Fugen und Wartungsnähten
  - `art_facade_damage.png` mit Regenstreifen, Sockelschmutz und selektiven Rostspuren
- Meter-UVs für sichtbare Fassadenbauteile
- Beton- und Metall-Slots erhalten Paneel- und Schadensmasken
- Neon-/Pastellfenster werden nicht als Fassadengrundton verwendet

## Kollisions-Audit

- L1: 349 StaticBody3D / 349 CollisionShape3D
- L2: 229 StaticBody3D / 229 CollisionShape3D
- Keine `Floor3D_Art_*`-Objekte
- Keine Fahrrad-/Regal-Namen in der Levelinstanz
- Keine Gebäudegeometrie oder Kollisionsobjecte wurden bei der Materialumstellung entfernt

## Lauf-/Regression-Audit

- Sprint-Regression: `RESULT: OK (0 Fehler)`
- M1-Door-Regression wurde ausgeführt; kein Wand-Catch gemeldet
- Der Verifikator meldet weiterhin zwei separate M1-Hearing-/Reach-Metrikfehler ohne Wand-Catch
- Die Navmesh-Dateien bleiben unverändert, da keine Fassadengeometrie verändert wurde

## Relevanter Commit-Stand

- `ce846bb` — Stufe-A-GLBs
- `85bc078` — Stufe-B-PBR-Texturen und GLBs
- `fe40aa4` — Godot-Fassaden-/Kollisions-Audit
