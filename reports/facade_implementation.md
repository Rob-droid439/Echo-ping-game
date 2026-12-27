# Fassaden-Umsetzung — Abnahme (Stand 2026-12-27)

## Ergebnis

Der Fassadenplan `FASSADEN_PLAN.md` ist für beide Level umgesetzt: sichtbare
Fassadenflächen nutzen sechs gedeckte Materialfamilien mit metrischen UVs und
eigenen 512-px-PBR-Texturen (4-m-Kachel), inklusive in die Familien gebackener
Paneel-, Fugen- und Verwitterungsdetails. Die Fassaden sind vollständig
texturiert; Neon-/Pastellüberladung oder weiße Fassadenreste sind nicht mehr
vorhanden.

Gebäudegrundrisse, Höhen, Türen, Exits, Spawns, Spielwege, Kollisionsobjekte
und Navmesh wurden nicht verändert. `-col`-Meshes sind sichtbare Fassadenwände
und wurden ausschließlich materialseitig angepasst; `-colonly`-Proxys blieben
unberührt. Die GLB-Node- und Kollisionsmengen sind identisch zur Baseline.

## Material- und Textursystem

- Generator: `D:\Dev\Games\EchoCartograph_Source\blender\Cartograph_facade_textures.py`
- Blender-Fassadenlogik: `D:\Dev\Games\EchoCartograph_Source\blender\Cartograph_facades.py`
- Abnahmekameras: `D:\Dev\Games\EchoCartograph_Source\blender\Cartograph_facade_shots.py`
- Gespeicherter Blender-Stand: `D:\Dev\Games\EchoCartograph_Source\blender\Cartograph 3D.blend`
  (Backup vor der Korrektur: `backups\Cartograph 3D.before_facade_fix_20261227_004620.blend`)

Erzeugt werden genau **11 PNGs** unter `assets/maps/arttex/`:

- `art_facade_concrete_neutral` + `_nor` (metallic 0,0 / roughness 0,86)
- `art_facade_concrete_warm` + `_nor` (metallic 0,0 / roughness 0,88)
- `art_facade_metal_dark` + `_nor` (metallic 0,55 / roughness 0,52)
- `art_facade_metal_bluegray` + `_nor` (metallic 0,55 / roughness 0,50)
- `art_facade_door_dark` + `_nor` (metallic 0,60 / roughness 0,50)
- `art_facade_glass_dark` (metallic 0,25 / roughness 0,16, bewusst ohne Normal-Map)

Alle Albedos sind 512×512 px und metrisch als 4-m-Kachel angelegt; Normalen
sind Non-Color. Paneelfugen, Ankerpunkte, Risse, Regenstreifen, Feuchte und
Rost sind direkt in die Familien-Albedos und -Normalen gebacken. Separate
`facade_panel`-/`facade_damage`-Masken gibt es nicht mehr.

In Blender ist jede Familie als einfacher Principled-Aufbau umgesetzt:
`UV Map (UV_FacadeMeter) → Image Texture → Base Color` sowie
`Normal Map → Normal`. Das ist ohne Mix-Nodes glTF-exportierbar und wird in
Godot als `StandardMaterial3D` mit `doubleSided` (`cull_mode = 2`),
`uv1_scale = (1, 1, 1)` und wiederholender Textur geladen.

### Zuordnung und Flächenmengen

| Familie | Material | L1 | L2 | Summe |
|---|---|---:|---:|---:|
| Beton neutral | `M_Facade_ConcreteNeutral` | 78 | 38 | 116 |
| Beton warm | `M_Facade_ConcreteWarm` | 101 | 8 | 109 |
| Metall anthrazit | `M_Facade_MetalDark` | 86 | 20 | 106 |
| Metall blaugrau | `M_Facade_MetalBlueGray` | 44 | 34 | 78 |
| Tür/Technik dunkel | `M_Facade_DoorDark` | 5 | 8 | 13 |
| Glas dunkel | `M_Facade_GlassDark` | 0 | 82 | 82 |
| **Summe** | | **314** | **190** | **504** |

Zonenregeln: L1 `W*` → warm/neutral bzw. blaugrau, `S*` → neutral/dunkel,
`M*` → warm/dunkel; L2 `D*` → warm/blaugrau, `N*` → neutral/dunkel,
`Z*` → neutral/blaugrau. L1-Fensterbänke (`W_N_*`/`W_S_*`) sind horizontale
Betonbänder und gehören zur Betonfamilie; L2-Fenster (`WinN`/`WinS`/`WinS2`)
nutzen `M_Facade_GlassDark`. L1-`Panel*`/`Canopy`/`RoofTrim`/`TankLegs`/
`GateRail`/`Mast`/`VentC` sowie `Crown`/`Top` liegen auf der Metallfamilie,
`Step`/`Pad` auf Beton, `Tire_*` auf `M_Facade_DoorDark`.

Die L1-Hauptkörper `M2_Body-col`, `S2_Body-col`, `S3_Body-col`,
`W2_Body-col`, `W3_Body-col` und `CornerB-col`, die zuvor `M_Steel` bzw.
`M_Rust` nutzten, sind auf die Metallfamilie ihrer Zone gemappt:
`M2`/`S2`/`S3`/`CornerB` → `M_Facade_MetalDark`, `W2`/`W3` →
`M_Facade_MetalBlueGray`. Alle diese Objekte besitzen `UV_FacadeMeter`.

## Export- und GLB-Prüfung

`Cartograph_export_floors.py` exportierte beide Karten neu. Danach wurde der
Godot-Importcache der GLBs gelöscht und mit
`Godot_v4.7.2-stable_win64_console.exe --headless --path <repo> --import`
neu importiert (rc 0).

| Prüfung | L1 | L2 |
|---|---:|---:|
| GLB-Größe | 34.325.692 B | 32.443.012 B |
| Nodes (Baseline identisch) | 1.089 | 753 |
| Meshes (Baseline identisch) | 1.040 | 668 |
| Fassadenmaterialien (eindeutig) | 5 | 6 |
| Eingebettete Fassadenbilder | 10 | 11 |
| Fassadenflächen | 314 | 190 |
| `-col`-Nodes im GLB | 263 | 159 |
| `-colonly`-Nodes im GLB | 86 | 70 |

Geprüft wurde direkt am GLB-JSON und im Godot-Import:

- Node- und Mesh-Namensmengen sind identisch zur Baseline; keine neuen oder
  entfernten `-col`-/`-colonly`-Objekte.
- Jedes `M_Facade_*`-Material ist `doubleSided`, trägt eine eingebettete
  PNG-Base-Color-Textur und – außer `M_Facade_GlassDark` – eine Normal-Map mit
  korrekten Metallic-/Roughness-Faktoren.
- Alle Fassaden-Primitives besitzen `TEXCOORD_0`; die UVs sind metrisch und
  laufen außerhalb 0–1 (V-Flip des Exporters berücksichtigt).
- Keine Referenzen auf `art_facade_panel` oder `art_facade_damage`.
- In L1 wurde `M_DoorMetal` vollständig durch `M_Facade_DoorDark` ersetzt.

## Visuelle Abnahme

Alle zwölf Bilder wurden mit Blender 5.2.1 LTS / Eevee RT bei 1280×720,
32 Samples und identischen Kameras vor und nach der Umsetzung gerendert
(`Cartograph_facade_shots.py`). Die finalen Nachher-Bilder liegen in
`reports/facade_after_*.png`, die Vorher-Bilder in
`reports/facade_before_*.png`.

Visueller Befund: Betonflächen wirken ruhig und matt mit lesbaren Fugen und
zurückhaltender Verwitterung; Metallbänder und Kronen zeigen Struktur statt
reinem Dunkelgrau; die L2-Glasbänder sind dunkel und gedimmt statt emissiv;
weiße/untexturierte Fassadenreste oder Neonüberladung treten nicht auf. Das
untere L2-Band (`L2_LYR_*_Kick`, `M_Grime`) ist Bestand und wurde bewusst
nicht übermalt.

### L1 — Nahaufnahme Hauseingang M1

| Vorher | Nachher |
|---|---|
| ![L1 Nahaufnahme vorher](facade_before_L1_closeup.png) | ![L1 Nahaufnahme nachher](facade_after_L1_closeup.png) |

### L1 — Street-Level W1/W2

| Vorher | Nachher |
|---|---|
| ![L1 Street vorher](facade_before_L1_street.png) | ![L1 Street nachher](facade_after_L1_street.png) |

### L1 — Totale Wohnblöcke

| Vorher | Nachher |
|---|---|
| ![L1 Totale vorher](facade_before_L1_total.png) | ![L1 Totale nachher](facade_after_L1_total.png) |

### L2 — Nahaufnahme Block Z1

| Vorher | Nachher |
|---|---|
| ![L2 Nahaufnahme vorher](facade_before_L2_closeup.png) | ![L2 Nahaufnahme nachher](facade_after_L2_closeup.png) |

### L2 — Street-Level

| Vorher | Nachher |
|---|---|
| ![L2 Street vorher](facade_before_L2_street.png) | ![L2 Street nachher](facade_after_L2_street.png) |

### L2 — Totale

| Vorher | Nachher |
|---|---|
| ![L2 Totale vorher](facade_before_L2_total.png) | ![L2 Totale nachher](facade_after_L2_total.png) |

## Godot-Audit

Aufruf:

```powershell
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tools/facade_audit.gd
```

`tools/facade_audit.gd` prüft die tatsächlich gerenderten Oberflächen über
`MeshInstance3D.get_active_material(i)` (nicht nur Overrides), validiert
Texturen, Normalen, UVs und Materialeinstellungen und vergleicht die
Laufzeit-Kollisionsstruktur mit den `-col`-/`-colonly`-Namen im Quell-GLB.
Ergebnis: **`FACADE_AUDIT_RESULT: OK`**, Exitcode 0.

| Prüfung | L1 | L2 |
|---|---:|---:|
| `MeshInstance3D` | 1.003 | 683 |
| Surface-Materialien geprüft | 1.050 | 730 |
| Fehlende Materialien | 0 | 0 |
| Fassadenflächen | 314 | 190 |
| Eindeutige Fassadentexturen (Albedo + Normal) | 10 (5 + 5) | 11 (6 + 5) |
| Fassaden-UVs fehlend / nicht-finit | 0 / 0 | 0 / 0 |
| Fassadenflächen mit metrisch gekachelten UVs | 314 | 190 |
| Material-/Textur-/Einstellungsfehler | 0 / 0 / 0 | 0 / 0 / 0 |
| Alte `panel`/`damage`-Referenzen | 0 | 0 |
| `StaticBody3D` / `CollisionShape3D` | 349 / 349 | 229 / 229 |
| davon mit sichtbarem Mesh (ehemals `-col`) | 263 | 159 |
| davon ohne sichtbares Mesh (ehemals `-colonly`) | 86 | 70 |
| ungewöhnliche Kollisionskörper | 0 | 0 |
| `bad_art_names` / `bike_or_shelf_names` | 0 / 0 | 0 / 0 |

Die Laufzeitwerte 263/86 bzw. 159/70 stimmen exakt mit den `-col`- und
`-colonly`-Suffixen der Quell-GLBs überein. Godot entfernt beim Import das
Suffix und hängt die `StaticBody3D`-Kinder an das sichtbare `MeshInstance3D`
(ehemals `-col`) bzw. an einen leeren `Node3D` (ehemals `-colonly`); deshalb
zählt das alte Audit diese Namen nicht mehr und wies `colonly_names = 0` aus.

## Regressionen und Prüfungen

| Prüfung | Ergebnis | Hinweis |
|---|---|---|
| `tools/facade_audit.gd` | **OK**, 0 Fehler | Exitcode 0, echtes Surface-Material- und Kollisionsaudit |
| `tests/regression_m1_door.gd` | **5× PASS**, `RESULT: OK` | M1-Tür-Chase per Navmesh, 0 Stucks, kein Wand-Catch |
| `tests/regression_sprint.gd` | **14× PASS**, `RESULT: OK` | Gehen/Sprint, Clip, Rate, FOV, Ping/Blowback, Release |
| `tests/regression_droid_awareness.gd` | **6× PASS**, `RESULT: OK` | Callout und Vorhalt |
| `tests/regression_droid_pivot.gd` | **2× PASS**, `RESULT: OK` | Yaw starr um Körperachse |
| `tools/audit_knee.gd` | **7× PASS**, `RESULT: OK` | Knie Walk/Sprint je Bein plausibel |
| `tools/lane_probe.gd` | `RESULT: DONE` | Route 23 → 35,3 frei, Block-Marke 35,70 wie erwartet |
| `tools/verify_stufe1.gd` | 10× PASS, 3× FAIL | Siehe Hinweis unten |

Hinweis zu `verify_stufe1.gd`: Alle Funktionsprüfungen (Patrol, Stucks,
Hearing, Navmesh-Chase, Vision, Catch mit LOS, L2-Patrol/Hearing/Chase) sind
PASS. Die drei FAILs betreffen ausschließlich veraltete Hardcodes im
Verifier: er erwartet `roam_radius` 9,0 / 4,0 / 5,0, während die aktuellen
Szenen `level_1.tscn` 11,7 und `level_2.tscn` 5,2 / 6,5 konfigurieren. Das ist
eine bestehende Testdrift außerhalb des Fassaden-Scopes (weder Geometrie noch
KI wurden hier angefasst).

Zusatzbefund `tools/audit_hitbox.gd` (Lauf in ein temporäres Verzeichnis):
Das bestehende Geometrie-Audit meldet L1 349 Collider / 1003 Meshes und L2
229 Collider / 683 Meshes mit vorbestehenden P0/P1-Auffälligkeiten
(überwiegend 2–3-cm-Collider-Überstände an Bodenprops und alte
Straßenband-/Ruin-Findings). Diese bestehen unabhängig von der
Materialumstellung; die Fassadenarbeiten haben keine Collider-Geometrie
verändert. Die Node- und Kollisionsmengen der finalen GLBs sind identisch zur
Baseline.

## Bereinigung alter generierter Dateien

- Die vier nicht mehr verwendeten Masken `art_facade_panel(_nor).png` und
  `art_facade_damage(_nor).png` wurden aus Blender, `arttex`, Generator,
  Godot-Cache und GLBs entfernt.
- 16 alte `arttex`-Quellen (`art_{books,concrete,fabric,metal,paint,pcb,rubber,wood}[_nor].png`)
  samt `.import` wurden entfernt; in `assets/maps/arttex/` verbleiben genau
  die 11 `art_facade_*.png`.
- 32 veraltete extrahierte GLB-Sidecars
  (`EchoCart_L{1,2}_art_{books,concrete,fabric,metal,paint,pcb,rubber,wood}[_nor].png`)
  samt `.import` und Godot-Importcaches wurden entfernt. Sie waren nicht in
  den Abhängigkeiten der aktuellen GLBs/importierten Szenen.
- Die 21 neuen Sidecars `EchoCart_L1_art_facade_*.png` (10) und
  `EchoCart_L2_art_facade_*.png` (11) sind dagegen aktive, von Godot beim
  GLB-Import extrahierte und von den importierten Szenen referenzierte
  Texturen; sie gehören deshalb zum Godot-Assetstand (wie die bestehenden
  aktiven Sidecars `*_tmp*`, `*_metal_plate_*`, `*_corrugated_iron_*`).
- Nach der Bereinigung wurde der Godot-Import erneut ausgeführt (rc 0) und
  das Fassaden-Audit erneut bestätigt.

## Commit-Aufteilung

Die Änderungen sind in getrennte Commits aufgeteilt:

1. Fassadentexturen (`arttex/art_facade_*`, Entfernung der alten Masken)
2. Finale GLB-Exporte und aktive Godot-Fassaden-Sidecars
3. Bereinigung der ungenutzten Legacy-Texturen und -Sidecars
4. Godot-Fassaden-Audit (`tools/facade_audit.gd`)
5. Vorher-/Nachher-Renderings (`reports/facade_{before,after}_*.png`)
6. Abschlussbericht und README-Aktualisierung
