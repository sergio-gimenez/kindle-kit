#!/usr/bin/env python3
"""Write one person's KOReader settings as Lua tables (LuaSettings format).

Usage: gen_profile.py <site.env> <persona.env> <versions.env> <out_dir>

out_dir gets:
  settings.reader.lua          global KOReader settings to merge (language, Wi-Fi)
  opdsplus.lua                 OPDS Plus: the library only, opens directly, cover grid
  kosync.lua                   progress sync (KOSync), if KOSYNC_URL is set
  simpleui/sui_settings.lua    SimpleUI: "Descargar" button in the bottom bar
  SSH/authorized_keys          MAINTAINER_PUBKEY, if set (remote help over SSH)
"""
import hashlib
import os
import shlex
import sys


def read_env(path):
    env = {}
    with open(path) as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            k, v = line.split("=", 1)
            parts = shlex.split(v)
            env[k.strip()] = parts[0] if parts else ""
    return env


def lua(value, indent=0):
    pad = "    " * indent
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, (int, float)):
        return repr(value)
    if isinstance(value, str):
        return '"' + value.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'
    if isinstance(value, list):
        items = [f'{pad}    [{i}] = {lua(v, indent + 1)},' for i, v in enumerate(value, 1)]
    elif isinstance(value, dict):
        items = [f'{pad}    [{lua(k)}] = {lua(v, indent + 1)},' for k, v in value.items()]
    else:
        raise TypeError(type(value))
    return "{\n" + "\n".join(items) + "\n" + pad + "}"


def write_lua(path, name, table):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        f.write(f"-- {name}\nreturn {lua(table)}\n")
    os.chmod(path, 0o600)


def main():
    site, persona, versions, out = sys.argv[1:5]
    st, p, v = read_env(site), read_env(persona), read_env(versions)
    sync = bool(st.get("KOSYNC_URL"))
    # OPDS credentials are optional (public catalogs); sync always needs an account
    required = ["KOSYNC_USER", "KOSYNC_PASS"] if sync else []
    for key in required:
        if not p.get(key):
            sys.exit(f"{persona}: {key} is empty")
    if not st.get("OPDS_URL"):
        sys.exit(f"{site}: OPDS_URL is empty")

    # v2026.07.1 -> 202607010000, as KOReader's Version:getNormalizedVersion does
    year, month, *rest = v["KOREADER_VERSION"].lstrip("v").split(".")
    point = int(rest[0]) if rest else 0
    normalized = int(year) * 10**8 + int(month) * 10**6 + point * 10**4

    write_lua(f"{out}/settings.reader.lua", "./settings.reader.lua", {
        "language": st.get("LANGUAGE") or "es",
        "wifi_enable_action": "turn_on",      # turn Wi-Fi on without asking (needed for auto sync)
        "quickstart_shown_version": normalized,  # skip the English quickstart guide
    })
    server = {
        "title": st.get("LIBRARY_TITLE") or "Biblioteca",
        "url": st["OPDS_URL"],
        "is_default": True,
    }
    if p.get("OPDS_USER"):
        server.update(username=p["OPDS_USER"], password=p.get("OPDS_PASS", ""))
    write_lua(f"{out}/opdsplus.lua", "./settings/opdsplus.lua", {
        "servers": [server],
        "display_mode": "grid",
    })
    if sync:
        write_lua(f"{out}/kosync.lua", "./settings/kosync.lua", {
            "settings": {
                "custom_server": st["KOSYNC_URL"],
                "username": p["KOSYNC_USER"],
                "userkey": hashlib.md5(p["KOSYNC_PASS"].encode()).hexdigest(),
                "auto_sync": True,
                "sync_forward": 2,    # SILENT: jump to the newer position without asking
                "sync_backward": 3,   # DISABLE: never jump back
                "checksum_method": 0, # BINARY (what Grimmory/Booklore match on)
            }
        })
    write_lua(f"{out}/simpleui/sui_settings.lua", "./settings/simpleui/sui_settings.lua", {
        "simpleui_qa_list": ["custom_qa_1"],
        "simpleui_qa_custom_qa_1": {
            "label": st.get("DOWNLOAD_LABEL") or "Descargar",
            "dispatcher_action": "opdsplus_show_catalog",
            "icon": "nerd:F409",  # cloud-download
        },
        # Inicio · Descargar · Biblioteca · Historial (no settings/power buttons)
        "simpleui_bar_tabs": ["homescreen", "custom_qa_1", "home", "history"],
    })
    if st.get("MAINTAINER_PUBKEY"):
        os.makedirs(f"{out}/SSH", exist_ok=True)
        with open(f"{out}/SSH/authorized_keys", "w") as dst:
            dst.write(st["MAINTAINER_PUBKEY"].strip() + "\n")


if __name__ == "__main__":
    main()
