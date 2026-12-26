"""Full-text search over the manifest, using SQLite's FTS5."""
import sqlite3

FIELDS = ("title", "author", "licence", "description", "parts", "text", "page")


def build(store, config):
    names = {p.id: f"{p.id} {p.name} {p.name_ta}" for p in config.parts}
    path = store.reports / "search.sqlite"
    path.unlink(missing_ok=True)
    with sqlite3.connect(path) as db:
        db.execute(f"CREATE VIRTUAL TABLE photos USING fts5({', '.join(FIELDS)}, tokenize='unicode61 remove_diacritics 0')")
        db.executemany(f"INSERT INTO photos VALUES ({','.join('?' * len(FIELDS))})", [
            (r.title, r.author, r.licence, r.description, " ".join(names.get(p, p) for p in r.parts),
             " ".join(r.ocr + r.categories + [r.transcript]), r.page) for r in store.manifest.records])
    return path


def search(store, words: str) -> list[tuple]:
    quoted = " ".join('"' + w.replace('"', "") + '"' for w in words.split())
    with sqlite3.connect(store.reports / "search.sqlite") as db:
        return db.execute("SELECT title, licence, page FROM photos WHERE photos MATCH ? ORDER BY rank", (quoted,)).fetchall()
