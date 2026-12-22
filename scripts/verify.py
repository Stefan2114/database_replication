"""Compare source (PostgreSQL) and target (MySQL) table by table.
Run via `make verify`."""
import os, hashlib, sys
import mysql.connector
import psycopg

SRC_DB = os.environ.get("SOURCE_DB", "football")
TGT_DB = os.environ.get("TARGET_DB", "target")

pg = psycopg.connect(host=os.environ.get("PG_HOST", "postgres"), user="postgres",
                     password=os.environ.get("POSTGRES_PASSWORD", "postgres"), dbname=SRC_DB)
my = mysql.connector.connect(host=os.environ.get("MYSQL_HOST", "mysql"), user="app",
                             password="app", database=TGT_DB)

def pg_tables():
    with pg.cursor() as cur:
        cur.execute("""SELECT table_name FROM information_schema.tables
            WHERE table_schema='public' AND table_type='BASE TABLE'
              AND table_name NOT LIKE 'pg_%' ORDER BY table_name""")
        return [r[0] for r in cur.fetchall()]

def pg_pk(table):
    with pg.cursor() as cur:
        cur.execute("""SELECT kcu.column_name
            FROM information_schema.table_constraints tc
            JOIN information_schema.key_column_usage kcu
              ON tc.constraint_name=kcu.constraint_name
             AND tc.table_schema=kcu.table_schema
             AND tc.table_name=kcu.table_name
            WHERE tc.table_schema='public' AND tc.table_name=%s
              AND tc.constraint_type='PRIMARY KEY'
            ORDER BY kcu.ordinal_position""", (table,))
        return [r[0] for r in cur.fetchall()]

def my_pk(table):
    cur = my.cursor()
    cur.execute("""SELECT column_name FROM information_schema.key_column_usage
        WHERE table_schema=%s AND table_name=%s AND constraint_name='PRIMARY'
        ORDER BY ordinal_position""", (TGT_DB, table))
    return [r[0] for r in cur.fetchall()]

def norm(value):
    if value is None:
        return "NULL"
    if isinstance(value, float):
        return repr(round(value, 9))
    if hasattr(value, "isoformat"):
        return value.isoformat(sep=" ") if hasattr(value, "hour") else value.isoformat()
    if isinstance(value, (bytes, bytearray, memoryview)):
        return bytes(value).hex()
    return str(value)

def common_columns(table):
    with pg.cursor() as cur:
        cur.execute("""SELECT column_name FROM information_schema.columns
            WHERE table_schema='public' AND table_name=%s ORDER BY ordinal_position""", (table,))
        pg_columns = [r[0] for r in cur.fetchall()]
    cur = my.cursor()
    cur.execute("""SELECT column_name FROM information_schema.columns
        WHERE table_schema=%s AND table_name=%s ORDER BY ordinal_position""", (TGT_DB, table))
    my_columns = {r[0] for r in cur.fetchall()}
    return [column for column in pg_columns if column in my_columns]

def pg_rows(table, pk, columns):
    order = ", ".join('"' + c + '"' for c in (pk or ["1"]))
    selected = ", ".join('"' + c + '"' for c in columns)
    with pg.cursor() as cur:
        cur.execute(f'SELECT {selected} FROM "public"."{table}" ORDER BY {order}')
        return [tuple(norm(v) for v in r) for r in cur.fetchall()]

def mysql_rows(table, pk, columns):
    order = ", ".join("`" + c + "`" for c in (pk or ["1"]))
    selected = ", ".join("`" + c + "`" for c in columns)
    cur = my.cursor()
    cur.execute(f"SELECT {selected} FROM `{table}` ORDER BY {order}")
    return [tuple(norm(v) for v in r) for r in cur.fetchall()]

def table_hash(rows):
    h = hashlib.sha256()
    for row in sorted(rows):
        h.update("|".join(row).encode())
        h.update(b"\n")
    return h.hexdigest()[:16]

ok = True
print(f"{'table':28s} {'pg rows':>8s} {'mysql rows':>10s}  match")
for table in pg_tables():
    pk = pg_pk(table)
    if not pk:
        pk = my_pk(table)
    try:
        columns = common_columns(table)
        source_rows = pg_rows(table, pk, columns)
        target_rows = mysql_rows(table, pk, columns)
    except Exception as exc:
        print(f"{table:28s} {'?':>8s} {'?':>10s}  ERROR {str(exc).splitlines()[0]}")
        ok = False
        continue
    same = len(source_rows) == len(target_rows) and table_hash(source_rows) == table_hash(target_rows)
    ok &= same
    print(f"{table:28s} {len(source_rows):>8d} {len(target_rows):>10d}  {'OK' if same else 'DIFF'}")
    if not same and len(source_rows) == len(target_rows):
        for left, right in zip(sorted(source_rows), sorted(target_rows)):
            if left != right:
                print("   first differing row:\n     pg   :", left, "\n     mysql:", right)
                break
print("\nALL TABLES MATCH" if ok else "\nDIFFERENCES FOUND", file=sys.stderr)
sys.exit(0 if ok else 1)
