Context for agents:
----
Architecture:
- Remake: Das Spiel existiert bereits als fertiges Java-2D-Original und wird
  hier verbessert + nach 3D portiert. Original (NICHT im Repo):
  `D:\Dev\IT Projekt RobertSchmauz Cartograph\` — Java-Quellcode als
  Gameplay-Referenz (EnemyAI, HearingModel, PowerUp-/PingManager-Verhalten),
  Sounds direkt wiederverwenden aus `src/assets/SFX/` (Ping, PingNotReady,
  Ping_Powerup_Pickup, EnemyAlertYellow/Red, GameOver, GameWon,
  LevelTransition, Walking_Idle) + `src/assets/Musik/` (MenuAmbiente).
  Zielpfad im Repo: `assets/audio/` (wav → LFS, s. `.gitattributes`).
- Godot 4.7 (Forward Plus, Jolt Physics, D3D12) + Blender 5.2 (`Cartograph 3D.blend`
  liegt NICHT im Repo, sondern unter `D:\Dev\Games\EchoCartograph_Source\blender\`).
  Main scene `scenes/main_menu.tscn` (Start → Level 1), Levels `scenes/level_1|2.tscn`.
- Gameplay scripts (`scenes/`): `player.gd` (Third-Person + SpringArm + `E`-Ping,
  Cinematic-Lock/-Kamera), `droid_ai.gd` (Enemy-KI), `sonar_ping.gd`
  (`active_ping`), `ping_powerup.gd` + `run_state.gd` (max 7 Stacks,
  szenenübergreifend), `exit_trigger.gd`, `sonar_hud.gd` + `echo_compass.gd`
  (Echo-Kompass), `main_menu.gd`, `pause_menu.gd` (ESC, Layer 10),
  `game_over.gd` (Fang-Cinematic, pausiert erst mit dem Menü) / `victory.gd`
  (pausiert den Tree), `menu_style.gd` (UI-Designsystem).
- Droid-KI: Bot-Kapsel r0,45/h2,16 (~10 % slim), Patrol = validierte
  Zufalls-Wegpunkte (`@export roam_radius`: L1 9 m, L2-A 4 m, L2-B 5 m)
  + 3 Wand-Fühler + Sampling-Stuck-Resolve; CHASE/HEARD =
  Navmesh-Pfad (`use_navmesh`, `get_next_path_position()`); Catch nur mit LOS +
  |dy| < 2 m + 1,2 s Grace. Debug via `get_debug_stats()` (stucks/rejects/
  feeler_turns/nav_steps). Gameplay-Details: README.
- Level-Geometrie: `assets/maps/EchoCart_L*.glb` (Blender-Export pro
  Level-Collection, ohne `L1_Volume`-Nebelbox). Naming steuert Kollision:
  `*-col` = sichtbar + trimesh-StaticBody, `*-colonly` = unsichtbarer Proxy,
  Rest = Deko ohne Kollision. `level_*.tscn` sind ~3 KB klein — alles Schwere
  steckt in GLB + `assets/nav/*.tres`.
- Navmesh: `NavigationRegion3D` pro Level + `assets/nav/L1|L2_navmesh.tres`
  (Agent H 2,2 / Bake-R 0,3 bei Bot-R 0,45 / Climb 0,3 — Recast rundet
  Radius auf ganze Voxel AUF, R0,45 (= 2 Voxel) versiegelt Tueren!). Bake NUR headless:
  `tools/bake_navmesh.gd -- <level.tscn> <MapNode> <out.tres>`.
- `tools/` ist git-ignored (Verifier: `verify_stufe1.gd` erwartet 13× PASS +
  `RESULT: OK`; `bake_navmesh.gd`). Doku dazu in README. LFS: `*.glb/*.hdr/
  *.png/*.jpg`. Headless-Binary: `D:\Downloads\Godot_v4.7.2-stable_win64.exe\…_console.exe`.

#Gotchas:
-When told c p (with this syntax) -> commit and push everything including cohesive and unified msg in the grand scheme of things
-c p BEFORE the prompt = commit first, then continue with the prompt
-Be unfiltered and direct, guide the way if there is an objectively better one
-This is a private project, but open to the public
-Dont test unless really necessary
-SCENE SAFETY (hart gelernt, Session 2026-09-24): MCP-Szenen-Tools
 (add/move/setup_region/bake/…) und Editor-Save auf `level_*.tscn` /
 `e_droid.tscn` sind VERBOTEN — sie expandieren die GLB-Instanzen in die Datei
 (+20–34k Zeilen, Pfad-Konflikte `NavRegion/EchoCart…`, Format 3→4, rote
 Fehler-Nodes). Reparatur damals: `git checkout -- scenes/`. Regel: Szenen-Edits
 nur als Text-Edit bei GESCHLOSSENEN Editor-Tabs; vorher `git status`, nachher
 Dateigröße checken (~3 KB). Navmesh-Bakes nur headless (s. Architektur).
-test_move(t, motion) == true heisst BLOCKIERT (false = frei). Invertiert
 verbaut = ewiger Freeze (Bot bremst in Pause-Schleife, Metrik zeigt
 ~66 stucks/1200 Frames bei meanspeed 0). Bei Bewegungs-Bugs zuerst
 `get_debug_stats()` + Positionen samplen, dann Thesen testen.
-HEARD-Klemmung (`_clamp_target_to_los`) nur OHNE Navmesh — mit Pfad strandete
 sie den Bot draussen statt durch die Tuer. test_move-Guard nur mit
 Front-Fuehler-Doppelbestaetigung (Margin-Kontakt an Tuerkanten einseitig
 = 441 Resolves/Sekunde vor offener Tuer). Tuer-Proof: `diag_door`-Muster
 (Bot davor, Spieler drin, Ping → dist < 2,5 m).
-`game_over.gd` pausiert den Tree erst mit dem Game-Over-Menü (die Fang-
 Cinematic läuft in Echtzeit, `Engine.time_scale` wird am Ende auf 1.0
 gesetzt); `victory` pausiert sofort. Headless-Verifier, die danach
 weiterlaufen, sehen eingefrorene Nodes — nach Catch-Tests `paused = false`
 und `Engine.time_scale = 1.0` setzen.
-Godot-MCP-Brücke kann wegbrechen (ECONNREFUSED 6506) — dann headless per
 Binary weiterarbeiten, nichts blockiert. MCPRuntime-Autoload ist NICHT im
 Projekt (keine MCP-Screenshots/Inputs im Live-Run); visuelle Abnahme ersatz-
 weise via Blender-Viewport oder Editor.
-Blender-MCP: Node-Lookup per Typ statt Name (nicht-englische UI), keine
 Enum-Ids raten, `Cartograph 3D.blend` liegt unter
 `D:\Dev\Games\EchoCartograph_Source\blender\`.
 Godot↔Blender-Koordinaten: Godot (x,y,z) ↔ Blender (x,-z,y).
-Headless-Verify ist billig (~1–2 Min) und hat echte Bugs gefunden
 (invertierter Guard, Szenen-Bloat) — trotz "dont test" bei KI-/Physik-/
 Szenen-Änderungen immer laufen lassen.
