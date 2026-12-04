# AGENTS.md — Vaelareth: Vestigio do Terceiro Despertar (Godot 4.7.2)

## Arquitetura e Regras Inegociaveis
- **Engine:** Godot 4.7.2-stable, renderer `gl_compatibility`, GDScript com tipagem estatica obrigatoria (`untyped_declaration=2`, `unsafe_property_access=2`, `unsafe_method_access=2`).
- **Resolucao 16-bit:** Viewport base `480x270`, janela inicial `1440x810` (3x), fullscreen via `DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN` (4x exato em 1080p, evitando a borda de 1 px no Windows), `stretch/mode="viewport"`, `scale_mode="integer"`, filtro `Nearest`, `snap_2d_transforms_to_pixel=true`, `snap_2d_vertices_to_pixel=false`.
- **Fisica e Camara:** `physics_ticks_per_second=60`, `physics_interpolation=true`, `physics_jitter_fix=0.0`. `Camera2D` deve operar em `CAMERA2D_PROCESS_PHYSICS`.
- **Fluxo de Dependencias:** Unidirecional. Entidades nao referenciam UI; UI reage a sinais de `EventBus`; dados de equilibrio vivem em `Resource` (`.tres`) tratados como imutaveis.
- **4 Autoloads Maximos:** `EventBus`, `GameManager`, `AudioManager`, `SaveManager`.
- **5 Audio Buses:** `Master`, `Music`, `SFX` (EQ + Compressor), `Ambience` (Reverb), `UI`. Sempre validar `AudioServer.get_bus_index(name) != -1`, usar `set_bus_volume_linear` e `set_bus_mute(idx, value <= 0.0001)`.
- **Save Atomico:** `user://settings.cfg` (ConfigFile) separado de `user://saves/save_slot_X.json` (FileAccess + JSON com `.tmp -> flush -> .bak -> rename_absolute`, recuperacao automatica via `.bak`, migracao de `schema_version` e coercao explicita `int(...)`). Nunca usar `ResourceSaver` para saves.
- **Shaders 2D:** Sempre `resource_local_to_scene = true` em `ShaderMaterial` por instancia para evitar piscamento sincronizado.
- **UI Blindada:** Raiz em `CanvasLayer`, apenas `Control` dentro, `ui_focus_guard.gd` contra perda de foco, foco diferido `grab_focus.call_deferred()`, cadeia ciclica explicita de foco.
- **Git (Godot 4.4+):** Rastrear obrigatoriamente `*.uid` e `*.import`. Ignorar apenas `.godot/` e `*.translation`. Finais de linha `LF`.
- **Verificacao em 3 Estagios:** Rodar `tools/verify_project.ps1`:
  1. `godot_console --headless --path . --import`
  2. `godot_console --headless --path . res://tests/parse_gate.tscn` (exigir `PARSE_GATE_OK` e zero `SCRIPT ERROR`/`Parse Error`/`ERROR:`)
  3. `gdlint src/ tests/` + `godot_console --headless --path . res://tests/run_tests.tscn` (exigir `TEST_SUITE_OK` com contagem exata `EXPECTED_CHECKS`).

## Convencao de Nomes 100% Originais (Vaelareth)
- **Personagens:** Kaelen, Lorian, Elara, Kora, Vesper, Sabio Aldric, Chanceler Lyra de Solaria, Alto-Comandante Varek de Noctis, Sir Caldris, Theron, Vaelor (Mascara-Carmesim), Solvyrn (Asas-de-Cinza), Valkharon (Devorador de Nucleos), Kravok-Veyr.
- **Faccoes:** Torre dos Sabios, A Concordia de Ferro (era antiga), Republica de Solaria (branco/purpura), Imperio de Noctis (negro/violeta), Ordem do Eclipse (seita secreta).
- **9 Regioes:** Geada Rubra (Ato I), Dunas do Clamor, Selva do Lamento, Porto Brasa, Bastiao Quebrado, Canion das Nevoas, Forja de Ferro & Trono das Brumas, Limiar das Cinzas, Fenda do Vestigio.
