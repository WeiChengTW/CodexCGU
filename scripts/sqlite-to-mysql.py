# SQLite → MySQL 匯入檔（給 phpMyAdmin 匯入用）。用法：python3 -I scripts/sqlite-to-mysql.py in.db out.sql [資料庫名稱，預設 cgu_courses]
# 產出兩個檔：out.sql（全部資料表，PDF 全文先留空）與 out-text-N.sql（之後依序匯入，分段補回 PDF 全文）。
# 一次匯入 38 MB 會讓 phpMyAdmin 斷線（#2006），拆開後每個請求都很小。
import re, sqlite3, sys
src, out = sys.argv[1], sys.argv[2]
database = sys.argv[3] if len(sys.argv) > 3 else 'cgu_courses'
db = sqlite3.connect(f'file:{src}?mode=ro', uri=True)
q = lambda name: '`' + name.replace('`', '``') + '`'
# 有 UNIQUE／索引的文字欄要有長度（utf8mb4 複合索引上限 3072 bytes）
VARCHAR = {('courses', 'course_code'): 32, ('courses', 'name'): 191, ('courses', 'provider_name'): 191, ('courses', 'provider_unit_type'): 32,
           ('course_offerings', 'raw_text'): 600, ('source_documents', 'path'): 255, ('departments', 'slug'): 64, ('departments', 'source_dir'): 191,
           ('curricula', 'program_name'): 191}
BIG = {('source_documents', 'extracted_text')}

def lit(v):
    if v is None: return 'NULL'
    if isinstance(v, (int, float)): return repr(v)
    return "'" + str(v).replace('\\', '\\\\').replace("'", "''").replace('\n', '\\n').replace('\r', '\\r').replace('\0', '\\0') + "'"

tables = [r[0] for r in db.execute("select name from sqlite_master where type='table' and name not like 'sqlite_%' order by rowid")]
# 自己建庫並切換，phpMyAdmin 不用先選資料庫
text_lines = ['SET NAMES utf8mb4;', f'USE {q(database)};']
lines = ['SET NAMES utf8mb4;', f'CREATE DATABASE IF NOT EXISTS {q(database)} CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;', f'USE {q(database)};', 'SET FOREIGN_KEY_CHECKS=0;']
views = [r for r in db.execute("select name, sql from sqlite_master where type='view' order by rowid")]
for name, _ in reversed(views): lines.append(f'DROP VIEW IF EXISTS {q(name)};')
for t in tables: lines.append(f'DROP TABLE IF EXISTS {q(t)};')
for t in tables:
    cols = db.execute(f'pragma table_info({q(t)})').fetchall()
    defs = []
    for cid, name, typ, notnull, default, pk in cols:
        typ = typ.upper()
        if 'INT' in typ: mt = 'INT'
        elif 'REAL' in typ: mt = 'DOUBLE'
        elif (t, name) in VARCHAR: mt = f'VARCHAR({VARCHAR[(t, name)]})'
        elif (t, name) in BIG: mt = 'LONGTEXT'
        else: mt = 'TEXT'
        d = f'{q(name)} {mt}' + (' NOT NULL' if notnull or pk else '')
        # MySQL 的 TEXT 不能有一般預設值，用運算式預設
        if default is not None: d += f' DEFAULT ({default})' if mt in ('TEXT', 'LONGTEXT') else f' DEFAULT {default}'
        defs.append(d)
    pks = [c[1] for c in sorted(cols, key=lambda c: c[5]) if c[5]]
    if pks: defs.append('PRIMARY KEY (' + ', '.join(map(q, pks)) + ')')
    for _, iname, unique, origin, _ in db.execute(f'pragma index_list({q(t)})').fetchall():
        icols = [r[2] for r in db.execute(f'pragma index_info({q(iname)})')]
        if origin == 'pk': continue
        kind = 'UNIQUE KEY' if unique else 'KEY'
        defs.append(f'{kind} {q(iname[:64])} (' + ', '.join(map(q, icols)) + ')')
    for row in db.execute(f'pragma foreign_key_list({q(t)})').fetchall():
        defs.append(f'FOREIGN KEY ({q(row[3])}) REFERENCES {q(row[2])}({q(row[4])})')
    lines.append(f'CREATE TABLE {q(t)} (\n  ' + ',\n  '.join(defs) + '\n) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;')
    names = [c[1] for c in cols]
    big = [i for i, n in enumerate(names) if (t, n) in BIG]
    rows = [tuple(None if i in big else x for i, x in enumerate(r)) for r in db.execute(f'select * from {q(t)}')]
    for name in (names[i] for i in big):
        pk = pks[0]
        for key, text in db.execute(f'select {q(pk)}, {q(name)} from {q(t)} where {q(name)} is not null'):
            for start in range(0, len(text), 60_000):
                piece = lit(text[start:start + 60_000])
                value = piece if start == 0 else f'CONCAT({q(name)}, {piece})'
                text_lines.append(f'UPDATE {q(t)} SET {q(name)} = {value} WHERE {q(pk)} = {lit(key)};')
    head = f'INSERT INTO {q(t)} (' + ', '.join(map(q, names)) + ') VALUES '
    batch, size = [], 0
    for r in rows:
        v = '(' + ', '.join(lit(x) for x in r) + ')'
        batch.append(v); size += len(v)
        # 每條 INSERT 壓在 256 KB 內，避免超過伺服器 max_allowed_packet（#2006 server has gone away）
        if size > 256_000 or len(batch) >= 200:
            lines.append(head + ',\n'.join(batch) + ';'); batch, size = [], 0
    if batch: lines.append(head + ',\n'.join(batch) + ';')

# view：SQLite 的 || 與 group_concat(x, sep) 轉成 MySQL 寫法
def view_sql(sql):
    sql = re.sub(r'CREATE VIEW\s+"([^"]+)"', lambda m: 'CREATE VIEW ' + q(m.group(1)), sql)
    sql = sql.replace("group_concat(pr.requirement_type || '=' ||\n                COALESCE(pr.threshold_value, pr.description), '；')",
                      "GROUP_CONCAT(CONCAT(pr.requirement_type, '=', COALESCE(pr.threshold_value, pr.description)) SEPARATOR '；')")
    if '||' in sql or 'group_concat(' in sql: raise SystemExit('未轉換的 SQLite 語法：' + sql[:200])
    return sql.rstrip(';') + ';'
for name, sql in views: lines.append(view_sql(sql))
lines.append('SET FOREIGN_KEY_CHECKS=1;')
open(out, 'w', encoding='utf-8').write('\n'.join(lines) + '\n')
# PDF 全文每 4 MB 一個檔：out-text-1.sql、out-text-2.sql…，依序匯入
parts, part = [], []
for line in text_lines[2:]:
    if part and sum(map(len, part)) + len(line) > 4_000_000: parts.append(part); part = []
    part.append(line)
if part: parts.append(part)
for n, part in enumerate(parts, 1):
    open(re.sub(r'(\.sql)?$', f'-text-{n}.sql', out, count=1), 'w', encoding='utf-8').write('\n'.join(text_lines[:2] + part) + '\n')
