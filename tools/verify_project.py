#!/usr/bin/env python3
"""ShadowSlash Godot 4 Headless Static QA & Regression Verifier (v6.0).
Checks:
- Pure Tab indentation (no leading spaces / mixed indent) & missing indented block bodies after ':'
- Duplicate function definitions & duplicate local 'var' declarations in same function scope
- Missing res:// asset references & broken preload() paths
- Missing Autoload method AND property accesses (CombatJuice, SettingsManager, CombatEventBus)
- Godot 4.3-4.5+ syntax blacklist (set_ignore_time_scale, @export_tool_button, Dictionary[, abstract class, uid:// in .gd)
- Hardcoded boons.has() leaks outside CombatEventBus/main
- SFX WAV files (44.1kHz 16-bit mono), shader uniforms, FP16 shader threshold guard, achievements, and LocData keys
- 6-way version sync across project.godot, main.gd, meta_modals.gd, export_presets.cfg, README.md, CREDITS.md
- Orphan SubResource & missing ext_resource checks in scenes/*.tscn
Run: python3 tools/verify_project.py
"""
import os
import re
import sys
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

STANDARD_NODE_MEMBERS = {
    "get", "set", "has_method", "connect", "disconnect", "is_connected", "call",
    "call_deferred", "emit_signal", "get_tree", "get_node", "get_node_or_null",
    "add_child", "remove_child", "queue_free", "is_inside_tree", "name", "process_mode",
    "set_process", "set_physics_process", "create_tween", "get_parent", "get_children",
}


def indent_level(line: str) -> int:
    n = 0
    for ch in line:
        if ch == "\t":
            n += 1
        else:
            break
    return n


def main() -> int:
    errors = []
    gd_files = []
    for dp, _, fns in os.walk(ROOT):
        if ".git" in dp.split(os.sep):
            continue
        for fn in fns:
            if fn.endswith(".gd"):
                gd_files.append(os.path.join(dp, fn))
    gd_files.sort()

    autoload_funcs = {}
    autoload_members = {}
    for al_name, rel in [
        ("CombatJuice", "scripts/combat_juice.gd"),
        ("SettingsManager", "scripts/settings_manager.gd"),
        ("CombatEventBus", "scripts/combat_event_bus.gd"),
    ]:
        txt = open(os.path.join(ROOT, rel), encoding="utf-8").read()
        funcs = set(re.findall(r'^(?:static\s+)?func\s+([a-zA-Z0-9_]+)\s*\(', txt, re.M))
        vars_ = set(re.findall(r'^(?:@export(?:\([^)]*\))?\s+|@onready\s+)?var\s+([a-zA-Z0-9_]+)\b', txt, re.M))
        consts = set(re.findall(r'^const\s+([a-zA-Z0-9_]+)\b', txt, re.M))
        sigs = set(re.findall(r'^signal\s+([a-zA-Z0-9_]+)\b', txt, re.M))
        enums = set(re.findall(r'^enum\s+([a-zA-Z0-9_]+)\b', txt, re.M))
        autoload_funcs[al_name] = funcs
        autoload_members[al_name] = funcs | vars_ | consts | sigs | enums | STANDARD_NODE_MEMBERS

    sfx_calls = set()
    bgm_calls = set()
    shader_param_calls = set()
    ach_calls = set()
    loc_calls = set()
    boon_has_leaks = []

    block_starter = re.compile(r'^\t*(?:if|elif|else|for|while|match)\b.*:\s*(?:#.*)?$')
    godot43_blacklist = [
        (r'\.set_ignore_time_scale\s*\(', "Unguarded Godot 4.5-only set_ignore_time_scale"),
        (r'@export_tool_button\b', "Godot 4.4-only @export_tool_button"),
        (r'\bDictionary\s*\[', "Godot 4.4-only typed Dictionary[K, V]"),
        (r'^abstract\s+class\b', "Godot 4.5-only abstract class"),
        (r'preload\(\s*"uid://', "Godot 4.4-only uid:// preload in GDScript"),
    ]

    for fp in gd_files:
        rel = os.path.relpath(fp, ROOT)
        txt = open(fp, encoding="utf-8").read()
        lines = txt.splitlines()
        seen_fn = set()

        # Check stale identifiers that caused compile errors in v5.3
        if rel == "scripts/main.gd":
            if re.search(r'\bui_layer\b', txt):
                errors.append("Undeclared identifier 'ui_layer' in scripts/main.gd (use 'hud')")
            if "_build_title_modal(" in txt:
                errors.append("Undeclared method '_build_title_modal()' in scripts/main.gd (use '_show_title_screen()')")

        # Track per-function top-level local var names (indent == 1) to catch P0-5 shadowing
        cur_fn = None
        cur_fn_top_vars = set()

        for idx, line in enumerate(lines):
            lineno = idx + 1
            if re.match(r'^ +\t|^\t+ +', line):
                errors.append(f"Mixed indent: {rel}:{lineno}")
            elif line.startswith(" ") and line.strip() and not line.lstrip().startswith("#"):
                errors.append(f"Space indent (must use pure Tab): {rel}:{lineno}")

            m = re.match(r'^(?:static\s+)?func\s+([a-zA-Z0-9_]+)\s*\(', line)
            if m:
                fn = m.group(1)
                if fn in seen_fn:
                    errors.append(f"Duplicate func '{fn}' in {rel}:{lineno}")
                seen_fn.add(fn)
                cur_fn = fn
                cur_fn_top_vars = set()
            elif cur_fn and line.startswith("\tvar "):
                vm = re.match(r'^\tvar\s+([a-zA-Z0-9_]+)\b', line)
                if vm:
                    vname = vm.group(1)
                    if vname in cur_fn_top_vars:
                        errors.append(f"Duplicate local var '{vname}' in {rel}:{lineno} (func {cur_fn})")
                    cur_fn_top_vars.add(vname)

            # Check that block starters ending with ':' are followed by a deeper-indented line
            if block_starter.match(line) and not line.lstrip().startswith("#"):
                base_ind = indent_level(line)
                j = idx + 1
                while j < len(lines) and (lines[j].strip() == "" or lines[j].lstrip().startswith("#")):
                    j += 1
                if j >= len(lines) or indent_level(lines[j]) <= base_ind:
                    errors.append(f"Missing indented block body after {rel}:{lineno}: {line.strip()}")

            if "boons.has(" in line and rel not in ("scripts/main.gd", "scripts/combat_event_bus.gd", "scripts/ui/hud_controller.gd"):
                boon_has_leaks.append(f"{rel}:{lineno}")

            # Godot 4.3-4.5+ syntax blacklist (ignore comments)
            code_part = line.split("#", 1)[0]
            for pat, msg in godot43_blacklist:
                if re.search(pat, code_part):
                    errors.append(f"{msg} in {rel}:{lineno}")

        for m in re.finditer(r'res://([^"\'\s\)]+)', txt):
            rpath = m.group(1)
            if "%s" in rpath or "%d" in rpath:
                continue
            if not os.path.exists(os.path.join(ROOT, rpath)):
                errors.append(f"Missing res:// asset: {rel} -> {rpath}")

        # Autoload method & property checks
        for al_name, funcs in autoload_funcs.items():
            members = autoload_members[al_name]
            for idx_l, line in enumerate(lines, 1):
                code_part = line.split("#", 1)[0]
                # Strip string literals to avoid false positives in prose
                code_no_str = re.sub(r'"(?:\\.|[^"\\])*"', '""', code_part)
                for m in re.finditer(rf'\b{al_name}\.([a-zA-Z0-9_]+)\s*\(', code_no_str):
                    if m.group(1) not in funcs and m.group(1) not in STANDARD_NODE_MEMBERS:
                        errors.append(f"Missing {al_name}.{m.group(1)}() called in {rel}:{idx_l}")
                for m in re.finditer(rf'\b{al_name}\.([a-zA-Z0-9_]+)\b(?!\s*\()', code_no_str):
                    if m.group(1) not in members:
                        errors.append(f"Undeclared {al_name}.{m.group(1)} property in {rel}:{idx_l}")

        for m in re.finditer(r'play_sfx\("([^"]+)"', txt):
            sfx_calls.add(m.group(1))
        for m in re.finditer(r'play_bgm_track\("([^"]+)"', txt):
            bgm_calls.add(m.group(1))
        for m in re.finditer(r'set_shader_parameter\("([^"]+)"', txt):
            shader_param_calls.add(m.group(1))
        for m in re.finditer(r'unlock_achievement\("([^"]+)"\)', txt):
            ach_calls.add(m.group(1))
        for m in re.finditer(r'(?:LOC|LocData)\.tf?\("([^"]+)"', txt):
            loc_calls.add(m.group(1))

    if boon_has_leaks:
        errors.append(f"Hardcoded boons.has() outside CombatEventBus: {boon_has_leaks}")

    wavs = set(os.listdir(os.path.join(ROOT, "assets/sfx")))
    for s in sorted(sfx_calls):
        if f"{s}.wav" not in wavs:
            errors.append(f"Missing SFX wav: assets/sfx/{s}.wav")
    for b in sorted(bgm_calls):
        if f"{b}.wav" not in wavs:
            errors.append(f"Missing BGM wav: assets/sfx/{b}.wav")

    all_uniforms = set()
    # (h2) Christmas branch save & export isolation gate
    pg_txt = open(os.path.join(ROOT, "project.godot"), encoding="utf-8").read()
    if "ShadowSlash_Christmas" in pg_txt or "圣诞" in pg_txt:
        if 'config/use_custom_user_dir=true' not in pg_txt or 'config/custom_user_dir_name="ShadowSlash_Christmas"' not in pg_txt:
            errors.append("Christmas branch missing custom_user_dir isolation in project.godot")
        for rel in gd_files:
            lines_u = open(os.path.join(ROOT, rel), encoding="utf-8").readlines()
            for idx_u, lu in enumerate(lines_u, 1):
                if lu.strip().startswith("#"):
                    continue
                for m_u in re.finditer(r'"user://([^"]+)"', lu):
                    if "_xmas" not in m_u.group(1):
                        errors.append(f"Non-isolated user:// path in {rel}:{idx_u}: user://{m_u.group(1)}")
        ep_path = os.path.join(ROOT, "export_presets.cfg")
        if os.path.exists(ep_path):
            ep_txt = open(ep_path, encoding="utf-8").read()
            if "Christmas" not in ep_txt:
                errors.append("export_presets.cfg export_path/product_name missing Christmas identifier")

    for sf in sorted(os.listdir(os.path.join(ROOT, "shaders"))):
        if sf.endswith(".gdshader"):
            st = open(os.path.join(ROOT, "shaders", sf), encoding="utf-8").read()
            all_uniforms.update(re.findall(r'uniform\s+\w+\s+([a-zA-Z0-9_]+)', st))
            if "SCREEN_TEXTURE" in st and "hint_screen_texture" not in st:
                errors.append(f"Godot 3 legacy SCREEN_TEXTURE in shaders/{sf}")
            if "hint_albedo" in st:
                errors.append(f"Godot 3 legacy hint_albedo in shaders/{sf}")
            if re.search(r'\b0\.0000\d+\b', st):
                errors.append(f"WebGL2 FP16 underflow risk (<0.0001 literal) in shaders/{sf}")
    for u in sorted(shader_param_calls - all_uniforms):
        errors.append(f"Missing shader uniform: {u}")

    cdx = open(os.path.join(ROOT, "scripts/data/codex_data.gd"), encoding="utf-8").read()
    ach_defs = set(re.findall(r'"id":\s*"([^"]+)"', cdx))
    for a in sorted(ach_calls - ach_defs):
        errors.append(f"Undeclared achievement unlocked: {a}")
    for a in sorted(ach_defs - ach_calls):
        errors.append(f"Unreachable achievement (never unlocked): {a}")

    loc = open(os.path.join(ROOT, "scripts/data/loc_data.gd"), encoding="utf-8").read()
    loc_defs = set(re.findall(r'"([a-z0-9_]+)":\s*\{', loc))
    for k in sorted(loc_calls - loc_defs):
        errors.append(f"Missing LocData key: {k}")

    # Deep Cross-System Regression Checks:
    # (a) Verify all DUO_BOONS requires exist in BOONS
    bm_txt = open(os.path.join(ROOT, "scripts/boon_manager.gd"), encoding="utf-8").read()
    boon_section = bm_txt.split("const DUO_BOONS")[0]
    duo_section = bm_txt.split("const DUO_BOONS")[1].split("const FALLBACK_BOONS")[0]
    base_boon_ids = set(re.findall(r'"id":\s*"([^"]+)"', boon_section))
    for req_pair in re.findall(r'"requires":\s*\["([^"]+)",\s*"([^"]+)"\]', duo_section):
        for rid in req_pair:
            if rid not in base_boon_ids:
                errors.append(f"DUO_BOONS requires unknown boon id: {rid}")

    # (b) Verify all WEAPON_ORDER IDs exist in weapon_data.gd & weapon_mastery_data.gd
    wd_txt = open(os.path.join(ROOT, "scripts/data/weapon_data.gd"), encoding="utf-8").read()
    wmd_txt = open(os.path.join(ROOT, "scripts/data/weapon_mastery_data.gd"), encoding="utf-8").read()
    m_order = re.search(r'WEAPON_ORDER\s*:=\s*\[([^\]]+)\]', wd_txt)
    if m_order:
        w_ids = re.findall(r'"([^"]+)"', m_order.group(1))
        for wid in w_ids:
            if f'"{wid}":' not in wd_txt:
                errors.append(f"WeaponData.WEAPON_ORDER missing implementation for: {wid}")
            if wmd_txt.count(f'"{wid}":') < 2:
                errors.append(f"WeaponMasteryData missing Lv.3/Lv.4 passive for: {wid}")
            spirit_png = os.path.join(ROOT, "assets", "sprites", f"weapon_spirit_{wid}.png")
            if not os.path.isfile(spirit_png):
                errors.append(f"Missing weapon spirit sprite: assets/sprites/weapon_spirit_{wid}.png")

    # (b2) Verify RelicData, AffixData, and ENDLESS_LAWS max key consistency
    rd_txt = open(os.path.join(ROOT, "scripts/data/relic_data.gd"), encoding="utf-8").read()
    relic_ids = set(re.findall(r'"id":\s*"([^"]+)"', rd_txt))
    ad_txt = open(os.path.join(ROOT, "scripts/data/affix_data.gd"), encoding="utf-8").read()
    m_aids = re.search(r'AFFIX_IDS\s*:?=\s*\[([^\]]+)\]', ad_txt)
    affix_ids = set(re.findall(r'"([^"]+)"', m_aids.group(1))) if m_aids else set()
    for aid in affix_ids:
        if f'"{aid}":' not in ad_txt:
            errors.append(f"AffixData missing get_affix branch for: {aid}")
    cd_txt = open(os.path.join(ROOT, "scripts/data/chapter_data.gd"), encoding="utf-8").read()
    m_laws = re.search(r'ENDLESS_LAWS\s*:?=\s*\{(.*?)\n\}', cd_txt, re.S)
    max_law_key = max((int(k) for k in re.findall(r'\n\t(\d+):', m_laws.group(1))), default=0) if m_laws else 0
    for fp in gd_files:
        rel = os.path.relpath(fp, ROOT)
        src_t = open(fp, encoding="utf-8").read()
        for m_r in re.finditer(r'(?:has_relic|grant_relic)\("([^"]+)"\)', src_t):
            if m_r.group(1) not in relic_ids:
                errors.append(f"Unknown relic id {m_r.group(1)} in {rel}")
        for m_a in re.finditer(r'has_endless_affix\("([^"]+)"\)', src_t):
            if m_a.group(1) not in affix_ids:
                errors.append(f"Unknown affix id {m_a.group(1)} in {rel}")
        if max_law_key > 0:
            for m_el in re.finditer(r'ENDLESS_LAWS\.get\(mini\([^,]+,\s*(\d+)\)', src_t):
                if int(m_el.group(1)) != max_law_key:
                    errors.append(f"ENDLESS_LAWS clamp mismatch ({m_el.group(1)} != {max_law_key}) in {rel}")

    # (c) Verify zero legacy hardcoded 606..618 X-clamps remain in scripts/
    for fp in gd_files:
        rel = os.path.relpath(fp, ROOT)
        txt = open(fp, encoding="utf-8").read()
        for idx_l, line in enumerate(txt.splitlines(), 1):
            if "clampf(" in line and re.search(r',\s*(606|608|610|612|616|618)\.0\)', line):
                errors.append(f"Legacy hardcoded 640px X-clamp in {rel}:{idx_l}: {line.strip()}")

    # (d) Verify all preload("res://...") paths exist on disk
    preload_checked = 0
    for fp in gd_files:
        rel = os.path.relpath(fp, ROOT)
        txt = open(fp, encoding="utf-8").read()
        for m_pre in re.finditer(r'preload\("res://([^"]+)"\)', txt):
            target = os.path.join(ROOT, m_pre.group(1))
            preload_checked += 1
            if not os.path.isfile(target):
                errors.append(f"Broken preload in {rel}: res://{m_pre.group(1)}")

    # (e) Verify all WAVs in assets/sfx/ are 44100 Hz 16-bit mono
    wav_checked = 0
    sfx_dir = os.path.join(ROOT, "assets", "sfx")
    if os.path.isdir(sfx_dir):
        for fn in sorted(os.listdir(sfx_dir)):
            if fn.endswith(".wav"):
                wav_checked += 1
                with wave.open(os.path.join(sfx_dir, fn), "rb") as wf:
                    if wf.getframerate() != 44100 or wf.getsampwidth() != 2 or wf.getnchannels() != 1:
                        errors.append(
                            f"Audio format mismatch in assets/sfx/{fn}: "
                            f"{wf.getframerate()}Hz {wf.getsampwidth()*8}bit {wf.getnchannels()}ch"
                        )

    # (f) Forbid multi-line lambdas inside Dictionary literals (Godot 4.x parser bug guard)
    for fp in gd_files:
        rel = os.path.relpath(fp, ROOT)
        for idx_l, line in enumerate(open(fp, encoding="utf-8").readlines(), 1):
            if re.search(r':\s*func\s*\([^)]*\)\s*:\s*$', line):
                errors.append(f"Multi-line lambda inside Dictionary literal in {rel}:{idx_l} (extract to named method)")

    # (g) 6-way version sync across project.godot, main.gd, meta_modals.gd, export_presets.cfg, README.md, CREDITS.md
    ver_checks = [
        ("project.godot", r'config/name="[^"]*(v\d+\.\d+\.\d+)'),
        ("scripts/main.gd", r'DARK FANTASY ACTION ROGUELITE · (v\d+\.\d+\.\d+)'),
        ("scripts/ui/modals/meta_modals.gd", r'【暗影斩魂 (v\d+\.\d+\.\d+)'),
        ("export_presets.cfg", r'ShadowSlash_(?:Christmas_)?(v\d+\.\d+\.\d+)_Win64\.exe'),
        ("README.md", r'ShadowSlash (v\d+\.\d+\.\d+)'),
        ("CREDITS.md", r'ShadowSlash (v\d+\.\d+\.\d+)'),
    ]
    found_vers = {}
    for vfile, vpat in ver_checks:
        vtxt = open(os.path.join(ROOT, vfile), encoding="utf-8").read()
        vm = re.search(vpat, vtxt)
        if not vm:
            errors.append(f"Version string missing in {vfile}")
        else:
            found_vers[vfile] = vm.group(1)
    if len(set(found_vers.values())) > 1:
        errors.append(f"6-way version mismatch: {found_vers}")

    # (h) scenes/*.tscn ext_resource & orphan SubResource checks
    scenes_dir = os.path.join(ROOT, "scenes")
    if os.path.isdir(scenes_dir):
        for fn in sorted(os.listdir(scenes_dir)):
            if fn.endswith(".tscn"):
                ttxt = open(os.path.join(scenes_dir, fn), encoding="utf-8").read()
                for m_ext in re.finditer(r'path="res://([^"]+)"', ttxt):
                    if not os.path.exists(os.path.join(ROOT, m_ext.group(1))):
                        errors.append(f"Missing ext_resource in scenes/{fn}: res://{m_ext.group(1)}")
                sub_ids = re.findall(r'\[sub_resource[^\]]*id="([^"]+)"\]', ttxt)
                for sid in sub_ids:
                    if f'SubResource("{sid}")' not in ttxt:
                        errors.append(f"Orphan SubResource '{sid}' in scenes/{fn}")

    # Godot 4.3/4.4+ type-inference & headless smoke test foundation checks
    player_txt = open(os.path.join(ROOT, "scripts", "player.gd"), encoding="utf-8").read()
    if "class_name Player" not in player_txt:
        errors.append("scripts/player.gd missing 'class_name Player' (required for Godot 4.4+ := inference)")
    main_txt = open(os.path.join(ROOT, "scripts", "main.gd"), encoding="utf-8").read()
    if "@onready var player: Player = $Player" not in main_txt:
        errors.append("scripts/main.gd must type player as 'Player' (not CharacterBody2D)")
    for ctrl_rel in ["scripts/core/route_resolver.gd", "scripts/core/room_director.gd", "scripts/ui/hud_controller.gd", "scripts/ui/modals/end_modal.gd", "scripts/ui/modals/title_settings_modals.gd"]:
        ctrl_path = os.path.join(ROOT, ctrl_rel)
        if not os.path.exists(ctrl_path):
            errors.append(f"Missing extracted module: {ctrl_rel}")
        else:
            for lno, ln in enumerate(open(ctrl_path, encoding="utf-8"), 1):
                if re.search(r':=\s*m\.', ln.split("#", 1)[0]):
                    errors.append(f"Godot 4.4+ Variant := hazard on Node param in {ctrl_rel}:{lno}: {ln.strip()}")
    for req_rel in ["scripts/core/run_rng.gd", "scripts/core/encounter_director.gd", "tools/smoke_test.gd", "tools/smoke_test.tscn", "tools/ci_check_logs.sh", "tools/sync_translations.py", "locale/messages.pot", "locale/zh.po", "locale/en.po"]:
        if not os.path.exists(os.path.join(ROOT, req_rel)):
            errors.append(f"Missing engineering foundation file: {req_rel}")

    if errors:
        print("QA FAILED:")
        for e in errors:
            print("  -", e)
        return 1

    large_scripts = []
    for fp in gd_files:
        lc = len(open(fp, encoding="utf-8").readlines())
        if lc > 1500:
            large_scripts.append(f"{os.path.relpath(fp, ROOT)}({lc}L)")
    ver_str = next(iter(found_vers.values()), "unknown")
    print(
        f"QA PASSED ({ver_str}): {len(gd_files)} GDScript files | 0 syntax/indent/var-shadow/autoload-prop errors | "
        f"0 boons.has leaks | 6-way version sync OK | {len(sfx_calls)} SFX | {len(all_uniforms)} shader uniforms | "
        f"{len(ach_defs)} achievements | {len(loc_calls)}/{len(loc_defs)} LocData keys active | {preload_checked} preloads OK | {wav_checked} WAVs 44.1kHz mono OK."
    )
    if large_scripts:
        print("INFO [Monolith Watch >1500L]: " + ", ".join(large_scripts))
    return 0


if __name__ == "__main__":
    sys.exit(main())
