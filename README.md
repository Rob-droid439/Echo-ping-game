# Echo Cartograph — 3D Cartograph Game

Description:
------------
3D Version of my 2D Cartograph game that I purely started out of curiosity on how far I can come with AI, transposing the game idea into this more complex dimension.
Cyberpunk-esque future dystopia third person game,
where the no-named protagonist has to escape his city,
which has been taken over by AI.
Whilst trying to exit the city, he also has to avoid and escape the evil robot droids, that try to chase him.
Since he was a future-robot-mechanic (obviously), he has an echogun, which sends out ping waves that allow him to detect the droids to help his exit.

So, your standard dystopian social media-terminator cliché in which there is an AI that destroys humanity,
packaged in a game with many levels and great graphics.

Port des Java-2D-Originals (`IT Projekt RobertSchmauz Cratgograph`):
Sonar-Ping als Kernmechanik, Droiden als Gegner, Powerups als Progression.
Stand: lauffähiger Prototyp mit Hauptmenü, Pause, Echo-Kompass und
Fang-Cinematic; kein Content-Lock.

## UI- und Menü-Flow (Stufe 12, 2026-12-06)

- **Hauptmenü** (`scenes/main_menu.tscn`, `run/main_scene`): prozedurale
  Shader-Skyline (Schwarz/Violett, Maus-Parallaxe), Titel „ECHO /
  CARTOGRAPH“, primärer Start-Button (`NEUER RUN ›`), Steuerungs-Sheet und
  Beenden. Start setzt den Run zurück (`run_state.reset_run()`) und lädt
  Level 1. `MenuAmbiente.wav` läuft als Loop mit Fade-in und fadet beim
  Start aus. Screenshots: `reports/menu_main.png`, `menu_controls.png`.
- **Designsystem** (`scenes/menu_style.gd`): eine Quelle für Palette
  (Near-Black, Violett/Blau, `DANGER`), Fonts (Bahnschrift/Segoe/Cascadia),
  Panels, Buttons, Keycaps und Motion (Press-Feedback, kurze Tweens).
  Hauptmenü, Pause, Steuerungs-Sheet, HUD, Game Over und Victory nutzen es.
- **Pause** (`scenes/pause_menu.tscn`, Layer 10 in beiden Levels): `ESC`
  öffnet/schließt, pausiert den Tree und zeigt Zeit/Kontakte/Ping-Stacks.
  Aktionen: Fortsetzen, Level neu laden, Steuerung, Hauptmenü, Beenden.
  Fokus liegt auf FORTSETZEN, der Zeiger wird dorthin gesetzt; Game-Over-
  und Victory-Menüs blockieren ESC. Screenshots: `reports/pause_menu.png`,
  `pause_menu_l2.png`.
- **Echo-Kompass** (`scenes/echo_compass.gd`, im HUD): erscheint nach jedem
  Ping für 7 s, Band ±90° um die Blickrichtung, Distanz in m, Azimut in Grad
  und Rand-Chevron, wenn der Ausgang hinter dem Spieler liegt. Ziel ist die
  `exit`-Gruppe. Screenshots: `reports/echo_compass.png`,
  `echo_compass_l2.png`.
- **Fang-Cinematic** (`scenes/game_over.gd`, `catch_fx.gdshader`): beim
  Kontakt stürzt der Droid auf die Brust des Spielers, eine eigene
  Cinematic-Kamera (Wand-Raycast) filmt den Fang, dazu Kamera-Punch,
  Slow-Mo (`Engine.time_scale` ca. 0,2), Glitch/Scanlines, Letterbox und
  der Titel „ERWISCHT“. Die Inszenierung läuft in Echtzeit
  (`Time.get_ticks_msec`), danach folgt das Game-Over-Menü mit Retry
  (schneller Respawn inkl. Droid-/HUD-Reset), Level neu laden und
  Hauptmenü. Screenshots: `reports/catch_impact.png`, `catch_clear.png`,
  `catch_menu.png`, `catch_menu_l2.png`.

## Gameplay

- 3rd-person controller (D-Rig: `D_Anim_Idle` / `D_Anim_Walk` / `D_Anim_Sprint`) + SpringArm camera. Walk 3.5 m/s (0.7x), Sprint 7.5 m/s (1.5x) with own 16f run cycle (lean, flight phase), FOV-kick + lean, Walk-rate 0.7 vs foot-slide. Ping = nur Arm-Blowback an der Gun (Bone-Override, 0.28 s), Beine laufen weiter — kein Vollkörper-Wurf mehr (`D_Anim_PingCast` gelöscht).
- Sonar-ping (`E`): expanding ring-cross (2 horizontal + 2 vertikal = 3D-Kugel-Silhouette) + spark scatter (160 GPU-Partikel, Kugel-Emission im Front-Tempo, Alpha-Rampe) + gedimmter light flash (1,6 statt 4,0; Ring-Emission 0,9/0,7), base radius 25 m, base expand speed 15.625 m/s (~1.6 s), cooldown 1.33 s.
  - Reveal through walls (X-ray): everything in group `echo_receiver` hit by the wavefront gets a `PingMarker` + `E_Anim_Alert` + HUD contact.
  - Droids hear the ping (see AI below) via group `active_ping` + `get_radius()`.
- Ping powerups (port from 2D/Java `PowerUp.java` + `PingManager`): green diamonds, max 7 stacks run-wide (`run_state.gd`, survives scene change), each +7.5 % radius / +15 % speed. HUD shows `PING +n/7`.
  - Stufe 10a: Pickup zeigt das 2D-Original-Icon als Quad-Badge (1×1, `assets/sprites/powerup_icon.png`, OmniLight „Glow") statt schlichter Box — User-Abnahme 2026-11-12: Symbol gut (Nachweis: `reports/probe_evidence.md` §8).
  - Level 1: 3 pickups, Level 2: 3 pickups.
- Droid AI (port from Java `EnemyAI` + `HearingModel` + `Enemy`, `scenes/droid_ai.gd` / `e_droid.tscn`):
  - Patrol: random waypoints in per-droid roam radius (`@export roam_radius`: L1 9 m open plaza, L2-A 4 m / L2-B 5 m tight slots) + pause, speed 3.5 m/s with variance. Rig-pivot achszentriert (Zentrier-Offset in `Rig/Model`-Kind, Yaw starr um Körperachse — vorher schwenkte das Mesh bis ~6 m und wirkte wie Teleport-Springen).
  - Waypoint validation (no navmesh, stage 1): ground ray below + free line-of-sight from bot, else re-roll (max 8 tries, then direction sampling). Rejects counted in debug stats.
  - Wall feelers: 3 short raycasts (front/left/right, 2 m) steer the heading away instead of frontal wall-sliding; dead ends trigger sampling resolve.
  - Stuck-resolve with direction sampling (3 candidates, freest wins) instead of fixed sidestep; `test_move` guard before moves (anti wall-clip); `STUCK_TIME` 0.3 s kept.
  - Hearing: ping suspicion with latency (0.06–0.2 s), falloff², wavefront gaussian, 0.88 occlude damping, threshold 0.12 → `HEARD` with position uncertainty (1.5 m → 0.25 m by signal strength). `HEARD` targets are clamped to last free position before walls (no charging at walls that hid the ping).
  - Vision: 28° cone (`DOT 0.8829`), 9 m range, line-of-sight raycast → `SEEN` exact.
  - Chase: `SEEN` exact / `HEARD` clamped with scatter, strafe jitter, sampling stuck-resolve.
  - Stufe 9 (2026-10-21): Chase-Vorhalt — `SEEN`-Ziel = Live-Position + Planar-
    geschwindigkeit × 0.45 s (Distanz-Blend ab 2 m, Offset ≤ 2.2 m), der Droid
    schneidet den Bogen ab statt hinten her zutrödeln. Callouts: eigener
    `HEARD`/`SEEN`-Einstieg weitersagt an Droiden in 16 m (`receive_callout`,
    Empfänger-Drohnen legen HEARD auf die Gegend ± 2 m, SEEN-Empfänger
    ignorieren; keine Ketten). Patrol-Memory: IDLE wählt mit 40 % Chance einen
    validierten Wegpunkt nahe der letzten Alert-Position (max 2×).
    Regression: `tests/regression_droid_awareness.gd`.
  - Catch: touch in `SEEN` (<1.6 m + LOS + |dy| < 2 m, 1.2 s spawn grace) startet die Fang-Cinematic (s. UI-Abschnitt), danach das Game-Over-Menü; headless/ohne Droiden greift der direkte Respawn-Fallback.
  - Debug metrics: `get_debug_stats()` → stucks / waypoint_rejects / feeler_turns (`@export debug_log` prints resolves).
     - Navmesh (stage 2, active): `NavigationRegion3D` per level with headless-baked mesh (`assets/nav/L1_navmesh.tres` 627 polys from 275 `-col` bodies, `L2_navmesh.tres` 434 polys from 145; `tools/bake_navmesh.gd`, agent H 2.4 / R 0.6 / climb 0.3). `NavigationAgent3D` child (r 0.5 / h 2.4) drives CHASE/HEARD via `get_next_path_position()` (`use_navmesh = true` on all droids); patrol stays waypoint (`nav_steps` metric proves the split). Fallback = stage-1 behavior. Agent workflow rules: `claude.md`.
  - Level 1: 1 droid, Level 2: 2 droids (`E_Droid_A/B`), all in `echo_receiver`.
- Exit: `Area3D` at tunnel mouth → `change_scene_to_file` (L1 → L2).
- HUD (`sonar_hud.tscn`): `SONAR [E]` cooldown bar, `KONTAKTE: n`, `PING +n/7`, Echo-Kompass nach jedem Ping (s. UI-Abschnitt).

## Controls

- `WASD`: move camera-relative
- `Shift`: sprint (1.5x, only with movement input)
- Mouse: look (captured in-game; pause releases the pointer, click re-captures)
- `Space`: jump
- `E`: sonar ping
- `ESC`: Pause öffnen/schließen (Tree pausiert, Zeiger frei)

## Project layout

- `scenes/main_menu.tscn` / `main_menu.gd` — Startmenü (`run/main_scene`), Shader-Skyline, Menümusik, Steuerungs-Sheet
- `scenes/level_1.tscn`, `level_2.tscn` — Levels (Pause-Menü, HUD, Game Over, Victory)
- `scenes/player.tscn` / `player.gd` — protagonist, group `player`, `respawn()`, Cinematic-Hooks
- `scenes/sonar_ping.tscn` / `sonar_ping.gd` — ping, groups `active_ping`, `echo_receiver` scan
- `scenes/e_droid.tscn` / `droid_ai.gd` — droid, group `echo_receiver`
- `scenes/ping_powerup.tscn` / `ping_powerup.gd`, `run_state.gd` — powerup stacks
- `scenes/sonar_hud.tscn` / `sonar_hud.gd`, `echo_compass.gd`, `ping_marker.gd`, `exit_trigger.gd`, `night_env.tres`
- `scenes/pause_menu.tscn` / `pause_menu.gd` — ESC-Pause, Layer 10
- `scenes/game_over.tscn` / `game_over.gd`, `catch_fx.gdshader` — Fang-Cinematic + Game-Over-Menü
- `scenes/victory.tscn` / `victory.gd` — Victory-Menü nach Level 2
- `scenes/menu_style.gd`, `menu_bg.gdshader`, `controls_overlay.tscn` / `.gd` — UI-Designsystem, Menü-Hintergrund, Steuerungs-Sheet
- `assets/maps/`: `EchoCart_L1.glb`, `EchoCart_L2.glb`, `D_Protagonist.glb`, `E_Droid.glb`, `FX_SonarPing_Ring.glb`
- `assets/sky/echo_night.hdr` — night env
- `assets/audio/` — SFX aus dem 2D-Original + `MenuAmbiente.wav` (wav, LFS), Helper `scenes/sfx.gd`
- `tools/` — git-ignored headless verifiers (`verify_stufe1.gd`, `bake_navmesh.gd`, Probe-/Screenshot-Helper; `facade_audit.gd` ist tracked)

## Hitbox-Winding-Fix + Walkproof (2026-10-21)

Die inversen Faces an 38 `colonly`-Proxies + 92 `col`-Collidern (Winding nach
aussen gedreht) sorgten dafuer, dass man ins Wreck-Auto und andere Body-
Proxies **hineinlaufen** konnte. Fix in der `.blend` (nicht in importierten
Nodes), Re-Export beider Karten, Node-Namensmengen identisch zum Vorher-State
(L1 916, L2 567 Nodes). Empirischer Beweis (headless Walk-Tests mit der echten
player.gd-Bewegungslogik, `reports/probe_evidence.md`):

- West-Zulauf auf das Auto: Stop bei x = 35.672 (Westface 36.095).
- Um das Auto: Nordflanke frei laufbar (bis x = 36.839), keine unsichtbare Wand.
- Ost-Zulauf: Stop bei x = 42.319 (Ostface 41.905).
- Korridor-Raster 33.0–36.5: frei bis zur Westface, kein anderer Blocker.

Abnahmefotos: `reports/proof_l1_car_stop.png`, `proof_l1_bollard_moved.png`,
`proof_l1_spawn.png`, `proof_l1_exit.png`, `proof_l2_spawn.png`,
`proof_l2_exit.png`.

Nach-Justage (2026-10-21): Der Poller `L1_Bollard_6` (inkl. Band + `colonly`)
hielt sich in den Nordflanken-Laufweg zum Auto (+7.8 X versetzt, 41.6 → 49.4,
auf der Poller-Linie y = 30.55). Navmesh L1 neu gebacken (885 Polys), Audit
weiterhin 0 P0/0 P1, Walkproof A/B/C weiter PASS.

## Map-Anbau West +34 m — Layout zurück auf ×1.3 (2026-10-21)

Stufe 8 ersetzt Stufe 7 (linear ×1.4, verworfen): Beide Karten um einen
**34 m langen bewohnten West-Anbau** (x ≈ −34..0) erweitert, sonst gilt
der verifizierte ×1.3-Stand — deshalb sind `scenes/level_*.tscn` und
`tests/regression_m1_door.gd` auf e4d0cd3 revertiert und die GLBs
getauscht worden.

- GLBs: `EchoCart_L1.glb` 1002 Nodes, `EchoCart_L2.glb` 657 Nodes
  (vorher 916 / 567); Anbau-Nodes `*_Anx` verifiziert.
- Audits: L1 colliders 309 / meshes 966 / unpaired 0 / P0 0 / **P1 2**
  (beides FX-Deko-Gruppen ohne Collider, by design), Killbox-Sweep
  613 Punkte / 0 illegitime Blocks; L2 colliders 186 / meshes 643 /
  0 P0 / 0 P1.
- Navmesh neu gebacken: L1 1037 Polys / 1146 Verts, L2 1014 Polys /
  1162 Verts (agent climb 0.45).
- Walkproof (`tools/probe_around.gd`, Fenster ×1.3): West-Stop 35.672
  (Fenster 35.400–35.900), Nordflanke frei bis 36.839 (Schwelle
  36.800), Ost-Stop 42.319 (Fenster 42.000–42.600) — PASS.
  Regressionen: sprint PASS, m1_door 5 PASS (Tür-Durchgang SEEN,
  Distanz 1.02 m, kein Catch durch Wand), droid_pivot 2 PASS.
  Details: `reports/probe_evidence.md` Abschnitt 6.
- Ops-Lektion: nach GLB-Austausch `.godot/imported/*.glb-*` und
  `*.glb.import` löschen + Reimport erzwingen — ein alter Cache lädt
  sonst unsichtbar die ×1.4-Szene weiter (Nodes 916 statt 1002).
- Abnahmefotos: `reports/proof_l1_spawn.png`, `proof_l1_car_stop.png`
  (Stop (35.67, 33) vor der Westface 36.095), `proof_l1_bollard_ping.png`
  (Bollard mit Pink-Band auf der Poller-Linie z = 30.55),
  `proof_l1_exit.png`, `proof_l1_annex.png` (Blick nach Westen in den
  Anbau), `proof_l2_spawn.png`, `proof_l2_exit.png`, `proof_l2_annex.png`.

## Spawn-Abstand maximiert — Stufe 10b (2026-10-24)

Player-Spawns beider Level maximal weit vom Exit gerückt:

- **L1**: Playerspawn `(-30, 0.8026, 33)` an der Anbau-Westkante —
  Spawn→Exit-Distanz **111,8 m** (vorher 63,4 m auf der Plaza).
- **L2**: Playerspawn `(-20, 0.4523, 85)` auf dem Westplateau
  (begehbares Band z ≈ 74..119, Boden Y = 0) — Spawn→Exit-Distanz
  **105,0 m** (vorher 75,9 m). Droiden-Spawns unverändert.
- Abnahmefotos: `reports/proof_l1_spawn.png` (Anbau-Westkante, Blick
  Richtung Exit, yaw −1.67), `reports/proof_l2_spawn.png`
  (Westplateau, Blick Richtung Exit, yaw −1.817).
- `tests/regression_sprint.gd` ist damit spawn-unabhängig: Frame 3 setzt
  den Spieler fest auf die Test-Linie `(23, 0.8026, 33)`, Rotation.y
  −1.5708 (Blick +X, Main Street z = 33) — Lane frei 23→35.3 bewiesen
  (Block-Marke 35.7). weiterhin **14× PASS**.
- Spawn-Kandidaten-Sweep als wiederverwendbarer Probe hinterlegt:
  `tools/spawn_probe_v2.gd` (Boden-Rays + 8-Richtungs-Freiheits-Scan per
  Level über User-Args), Lane-Trace: `tools/lane_probe.gd`.

## Fassaden (2026-12-27)

- Blender-Quellen: `D:\Dev\Games\EchoCartograph_Source\blender\Cartograph_facades.py`,
  `Cartograph_facade_textures.py` (Texturen), `Cartograph_facade_shots.py` (Abnahmekameras).
- Ziel: hochwertige, leicht gealterte Cyberpunk-Fassaden in gedecktem Beton-, Stahl-,
  Anthrazit- und Blaugrauton; keine Neon-/Pastellgrundtöne.
- 504 Fassadenflächen (L1 314, L2 190) nutzen sechs Materialfamilien:
  `M_Facade_ConcreteNeutral`, `M_Facade_ConcreteWarm`, `M_Facade_MetalDark`,
  `M_Facade_MetalBlueGray`, `M_Facade_DoorDark`, `M_Facade_GlassDark` (nur L2).
- PBR-Basis: metrische UVs (`UV_FacadeMeter`, 4-m-Kachel), 11 eigene 512-px-PNGs
  (Albedo + Normal, Glas ohne Normal-Map) unter `assets/maps/arttex/art_facade_*.png`.
  Paneel-, Fugen-, Regen-, Sockel- und Rostdetails sind direkt in die Familien-Texturen
  gebacken; separate `panel`/`damage`-Masken gibt es nicht mehr.
- Materialaufbau glTF-sicher als Principled/`StandardMaterial3D` mit `doubleSided`
  und wiederholender Textur; `-col`-Meshes sind sichtbare Fassadenwände, `-colonly`-Proxys
  blieben unberührt. Gebäudegeometrie, Türen, Exits, Spawns, Kollisionskörper und Navmesh
  sind unverändert (Node-/Kollisionsmengen identisch zur Baseline).
- Abnahme: `reports/facade_implementation.md` (Bericht mit 6 Vorher/Nachher-Bildpaaren
  `reports/facade_{before,after}_*.png`), Audit `tools/facade_audit.gd`
  (`Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tools/facade_audit.gd`
  erwartet `FACADE_AUDIT_RESULT: OK`, Exitcode 0).

## Collision (Blender → Godot)

Naming in Blender drives the glTF import, no manual work in Godot:

- `*-col` on meshes → concave/trimesh static bodies (walls, terrain, borders).
- `*-colonly` on proxy boxes → invisible colliders (bollards, barrels, wrecks,
  curbs etc.). Empty `-col` nodes do **not** survive glTF export (Blender writes
  no display type) — hence mesh proxies.
- No suffix = no collision (deco, lights, sensors).

Export from `Cartograph 3D.blend` (selection per level collection, minus
`L1_Volume` fog helper which must stay out) to `assets/maps/EchoCart_L1.glb` /
`EchoCart_L2.glb`. Blender-Quelle + Generatoren:
`D:\Dev\Games\EchoCartograph_Source\blender\` (siehe dortige `README.md`).
L1 buildings walkable (hollow ground floor), L2 buildings
backdrop (2 m slabs), ruins walkable.
Layout pass 2026-09-24 (Blender-measured): L1 spawn→M1 corridor cleared —
`BrokenSlab_0` cluster (24,-19)→(24,-23.5), `DebrisPile_0` (20,-20)→(18,-25),
visual+`-colonly` proxy moved together (location offset, still aligned).
Droid slimmed ~10 % (capsule r0.45/h2.16, rig 1.62, eye 1.1, marker 2.75).
Passage pass same day: all 8 L1 doors 1.8→2.6 m (sides ±0.4, lintel/step
scaled, leaves parked clear), exits 2.4/2.0→3.2/2.8 m; curbs' proxies
deleted, steps/sills/cables decollided (visuals kept), all walking plates
lowered to 0.02 (no more curb/step lip-blocks for CharacterBodies without
step-up). Navmesh rebaked R0.3 (voxel math: R0.45 seals doors, s. claude.md).
Door chase proven end-to-end (M1 door test: SEEN through door, 0 stucks).
Spawn distances already safe (L1 36 m, L2 25 m, rule ≥12 m);
tight L2 slots fixed via small roam radii instead of moving spawns.
Vermessung 2026-09-27 (Blender, Weltkoordinaten): 7/8 L1-Türen 2,60 m frei,
M1 nur 2,43 m → FrameR +0,1 / Lintel +0,05 = 2,53 m (Lintel-Überlapp je 4 cm,
UK 2,60 m ≥ Bot-Top 2,16 m); S1-Öffnung 2,70 m (Torblatt seitlich geparkt);
Exits 3,2/2,8 m, Tunnel 3,0 m; Transit-Probs 0 (alle Türmitten ±1,5 m frei);
Droid-Spawns: L1-Plaza 9-m-Roam mit nur Ground <3 m, L2-Slots 4/5 m mit
7/9 Bodies im Roam (Validator + Fühler fangen das, Verifier grün).

## Run / verify

- Godot 4.7, Forward Plus, Jolt Physics, D3D12, MSAA 3D 2x. Open folder in editor and press Play (main scene: Hauptmenü → Level 1).
- Headless AI check:
  `Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tools/verify_stufe1.gd`
  expects 13× `PASS` + `RESULT: OK` (`patrol bewegt`, `stuck-resolves ≤ 3`,
  `patrol ohne Navmesh`, `roam_radius` per droid, `hearing`, `chase nutzt
  Navmesh-Pfad`, `vision SEEN`, `catch mit LOS`, `l2 patrol`,
  `l2 hearing`, `l2 chase nutzt Navmesh`). Prints patrol metrics
  (stucks/rejects/feeler_turns/nav_steps) per level.
  Stand 2026-12-27: 10× PASS, 3× FAIL — alle Funktionsprüfungen PASS, nur die
  veralteten `roam_radius`-Hardcodes (9,0/4,0/5,0 statt Szene 11,7/5,2/6,5)
  schlagen fehl (vorbestehende Testdrift, nicht fassadenbedingt).
  (Legacy `tools/verify_droid.gd` with 9× `PASS` superseded.)
- Fassaden-Audit:
  `Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tools/facade_audit.gd`
  expects `FACADE_AUDIT_RESULT: OK`, Exitcode 0 (Surface-Materialien, 512-px-Texturen/
  Normalen, PBR-/DoubleSided-Einstellungen, metrische UVs, Legacy-Referenzen,
  Laufzeit-Kollisionen und GLB-`-col`-/`-colonly`-Suffixe; L1 314 / L2 190 Fassadenflächen).
- Door + catch regression:
  `Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/regression_m1_door.gd`
  expects 5× `PASS` + `RESULT: OK` (M1-Tür-Chase per Navmesh mit 0 stucks,
  kein Catch durch die Wand).
- Sprint + pivot regression:
  `res://tests/regression_sprint.gd` expects 14× `PASS` (3,5/7,5 m/s,
  Sprint-Clip, Walk-Rate, FOV, Ping-im-Sprint + Blowback, Release-Idle);
  `res://tests/regression_droid_pivot.gd` expects 2× `PASS` (Yaw starr).
- Droid awareness regression:
  `res://tests/regression_droid_awareness.gd` expects 6× `PASS`
  (Hearing/Vision/Callouts/Chase-Vorhalt).

## Development

- Git with LFS (`*.glb`, `*.hdr`, `*.png`, `*.jpg`). `.godot/` and `tools/` ignored.
- Parallel-work rule: don't save editor scenes while the agent touches files
  (editor state would overwrite disk) — reconcile via commits instead.
- `addons/godot_mcp` installed (editor ↔ AI bridge; wiring open).

## Known prototype limits

- Navmesh baked (stage 2): CHASE/HEARD pathfind around walls and through
  1.6 m doors; patrol stays waypoint-based by design. Stairs/upper floors
  are in the mesh — chase up steps can grind (stuck-resolve catches it).
  Catch = Fang-Cinematic + Game-Over-Menü (Retry/Reload/Hauptmenü); ohne
  Droiden/Spieler greift der direkte Respawn-Fallback.
- Audio (2D-Original, `assets/audio/`): Ping / PingNotReady (Cooldown) /
  Pickup / AlertYellow-Red (HEARD/SEEN, positional) / GameOver / GameWon /
  LevelTransition / Walking_Idle, dazu `MenuAmbiente.wav` als Menü-Loop.
  Lautstärke noch ungetunt (Playtest).
- L2 buildings have no interiors.

Tech:
------------
Visual design: Blender 5.2
GameEngine: Godot 4.7
