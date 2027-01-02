"""Compile the editorial JSON Lines files into a versioned SQLite download."""
import hashlib
import json
import re
import sqlite3
import subprocess
import tempfile
from pathlib import Path
from urllib.parse import parse_qsl, urlsplit

ROOT = Path(__file__).resolve().parent
SCHEMA = ROOT / "schema/catalog.sql"
PRIVATE_TEXT = re.compile(r"cloudinary[.]com|freestylestats[.]com|(?:^|\s)/(?:battle|profile|competition)/|-----BEGIN .*PRIVATE KEY", re.I)
VIDEO_ID = re.compile(r"[A-Za-z0-9_-]{11}")
PUBLIC_HOSTS = set("""
youtube.com youtu.be instagram.com twitter.com facebook.com twitch.tv urbanroosters.com
dashbook.fr dashbook.es geonames.org openstreetmap.org dailyrapp.com es.wikipedia.org
wikidata.org data.buenosaires.gob.ar mapcarta.com sotx.org panama.worldplaces.me
itsiscv.san.gva.es servicios.usig.buenosaires.gob.ar sites.feriazaragoza.es
infoagroexhibition.com juntadeandalucia.es urbanroosters.news fms.tv
""".split())


def approved_url(value):
    url = urlsplit(value)
    host = url.netloc.lower().removeprefix("www.")
    if url.scheme != "https" or host not in PUBLIC_HOSTS or url.fragment:
        return False
    if host == "youtube.com" and url.path == "/watch":
        query = parse_qsl(url.query, keep_blank_values=True)
        return len(query) == 1 and query[0][0] == "v" and bool(VIDEO_ID.fullmatch(query[0][1]))
    if host == "youtu.be" or (host == "youtube.com" and url.path.startswith(("/live/", "/shorts/"))):
        return not url.query and bool(VIDEO_ID.fullmatch(url.path.rsplit("/", 1)[-1]))
    return not url.query


def validate(row):
    block = row.get("event_block")
    if block is not None and (type(block) is not int or block < 1):
        raise ValueError("event_block must be a positive integer or null")
    for field, value in row.items():
        if isinstance(value, str):
            if PRIVATE_TEXT.search(value):
                raise ValueError(f"{field}: private source reference")
            if field == "url" or field.endswith("_url"):
                if not approved_url(value):
                    raise ValueError(f"{field}: URL needs review")
            elif re.search(r"https?://|www\.", value, re.I):
                raise ValueError(f"{field}: unexpected embedded link")
            if field == "video_id" and not VIDEO_ID.fullmatch(value):
                raise ValueError("Invalid YouTube video ID")


def part_name(key):
    # Fixed ID ranges keep unrelated rows in place when a contributor adds a record.
    if isinstance(key, int):
        return f"{(key // 500) * 500:06d}.jsonl"
    return "records.jsonl"


def materialize_votes(db):
    """Keep legacy verdicts single-sourced. Positive session IDs are editorial."""
    if db.execute("SELECT 1 FROM battle_voting_sessions WHERE id<=0").fetchone():
        raise ValueError("Non-positive session IDs are reserved")
    db.execute("""INSERT INTO battle_voting_sessions(id,battle_id,phase,is_terminal,effect)
                  SELECT DISTINCT -battle_id,battle_id,'unknown',1,'unknown'
                  FROM battle_judges WHERE vote IS NOT NULL""")
    db.execute("""INSERT INTO battle_voting_results(session_id,slot_id,battle_id)
                  SELECT v.id,s.id,v.battle_id FROM battle_voting_sessions v
                  JOIN battle_slots s ON s.battle_id=v.battle_id WHERE v.id<0""")
    db.execute("""INSERT INTO battle_judge_votes(session_id,judge_id,kind,slot_id,method)
                  SELECT -j.battle_id,j.judge_id,
                         CASE WHEN j.vote='replica' THEN 'replica' ELSE 'side' END,
                         s.id,'legacy'
                  FROM battle_judges j JOIN battles b ON b.id=j.battle_id
                  LEFT JOIN battle_slots s ON s.battle_id=b.id AND s.slot=CASE
                     WHEN j.vote='mc1' OR j.vote=CAST(b.mc1_id AS TEXT) THEN 1
                     WHEN j.vote='mc2' OR j.vote=CAST(b.mc2_id AS TEXT) THEN 2 END
                  WHERE j.vote IS NOT NULL""")
    if db.execute("""SELECT 1 FROM battle_voting_sessions s
                     LEFT JOIN battle_voting_results r ON r.session_id=s.id
                     GROUP BY s.id HAVING count(r.slot_id)<2 LIMIT 1""").fetchone():
        raise ValueError("Voting session requires at least two eligible sides")
    if db.execute("""SELECT 1 FROM battle_judge_votes v
                     JOIN battle_voting_sessions s ON s.id=v.session_id
                     JOIN battle_slots b ON b.battle_id=s.battle_id
                     JOIN battle_slot_members m ON m.battle_slot_id=b.id AND m.person_id=v.judge_id
                     LIMIT 1""").fetchone():
        raise ValueError("A participant cannot judge their own battle")
    if db.execute("""SELECT 1 FROM battle_voting_sessions t JOIN battle_voting_sessions s
                     ON t.battle_id=s.battle_id AND s.sequence>t.sequence
                     WHERE t.is_terminal=1 LIMIT 1""").fetchone():
        raise ValueError("Session after final vote")


def build(path):
    with sqlite3.connect(path) as db:
        db.execute("PRAGMA foreign_keys=ON")
        db.executescript(SCHEMA.read_text())
        tables = [t for t, in db.execute("SELECT name FROM sqlite_schema WHERE type='table' ORDER BY name")]
        files = {f.name for f in (ROOT / "data").iterdir()}
        if files != set(tables):
            raise ValueError("Table files must match the public schema")
        db.execute("BEGIN")
        db.execute("PRAGMA defer_foreign_keys=ON")
        counts = {}
        for table in tables:
            info = db.execute(f"PRAGMA table_info({table})").fetchall()
            cols = [r[1] for r in info]
            keys = [r[1] for r in sorted(info, key=lambda r: r[5]) if r[5]]
            if any("slug" in k for k in cols) or table.endswith("_external_ids"):
                raise ValueError(f"{table}: private identifier in schema")
            sql = f"INSERT INTO {table} VALUES ({','.join('?' for _ in cols)})"
            for part in sorted((ROOT / "data" / table).iterdir()):
                if part.suffix != ".jsonl":
                    raise ValueError(f"{part}: expected JSON Lines")
                with part.open() as source:
                    for lineno, line in enumerate(source, 1):
                        try:
                            row = json.loads(line)
                            if set(row) != set(cols):
                                raise ValueError("Unexpected or missing fields")
                            if any(row[k] is None for k in keys) or part_name(row[keys[0]]) != part.name:
                                raise ValueError("Missing or misplaced primary key")
                            validate(row)
                            db.execute(sql, [row[k] for k in cols])
                        except (ValueError, sqlite3.Error) as exc:
                            raise ValueError(f"{table}/{part.name}:{lineno}: {exc}") from exc
        invalid = db.execute("""
            SELECT a.battle_id FROM battle_audience_votes a JOIN battles b ON b.id=a.battle_id
            WHERE a.ballot_no != 1 OR coalesce(b.battle_format,'') NOT IN ('solo','1v1')
               OR b.mc1_id IS NULL OR b.mc2_id IS NULL OR b.mc1_id=b.mc2_id
               OR b.score_type IS NOT NULL LIMIT 1
        """).fetchone()
        if invalid:
            raise ValueError(f"Unsupported audience ballot for battle {invalid[0]}")
        materialize_votes(db)
        for table in tables:
            counts[table] = db.execute(f"SELECT count(*) FROM {table}").fetchone()[0]
        duplicate = db.execute("SELECT name_normalized FROM persons WHERE name_normalized IS NOT NULL GROUP BY name_normalized HAVING count(*) > 1 LIMIT 1").fetchone()
        if duplicate:
            raise ValueError(f"Duplicate persons.name_normalized: {duplicate[0]}")
        if db.execute("PRAGMA integrity_check").fetchone() != ("ok",) or db.execute("PRAGMA foreign_key_check").fetchone():
            raise ValueError("SQLite integrity check failed")
        if db.execute("SELECT 1 FROM battles b JOIN battle_slots s ON b.winner_slot_id=s.id WHERE b.id<>s.battle_id LIMIT 1").fetchone():
            raise ValueError("Winning slot belongs to another battle")
        return counts


def main():
    out = ROOT / "dist"
    out.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=out) as tmp:
        catalog = Path(tmp) / "catalog.sqlite"
        counts = build(catalog)
        manifest = {"schema_version": 6, "coverage": "all_competitions",
                    "git_commit": subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip(),
                    "sha256": hashlib.sha256(catalog.read_bytes()).hexdigest(), "counts": counts}
        manifest_file = Path(tmp) / "manifest.json"
        manifest_file.write_text(json.dumps(manifest, indent=2) + "\n")
        catalog.replace(out / catalog.name)
        manifest_file.replace(out / manifest_file.name)
    print(json.dumps(manifest, indent=2))


if __name__ == "__main__":
    main()
