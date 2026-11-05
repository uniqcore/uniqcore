#!/usr/bin/env python3
"""Tests for the ESX commands of uq-migrate.py (no game server needed): python tools/test-esx-migrate.py"""
import importlib.util, json, os, re, subprocess, sys, tempfile, textwrap

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.join(HERE, "uq-migrate.py")
spec = importlib.util.spec_from_file_location("uqm", TOOL)
uqm = importlib.util.module_from_spec(spec)
spec.loader.exec_module(uqm)

ok = fail = 0
def check(name, cond, extra=""):
    global ok, fail
    if cond: ok += 1
    else:
        fail += 1
        print(f"FAIL: {name} {extra}")

LIC1 = "a" * 40
LIC2 = "b" * 40
DUMP = textwrap.dedent(f"""
CREATE TABLE `users` (
  `identifier` varchar(60) NOT NULL,
  `accounts` longtext DEFAULT NULL,
  `group` varchar(50) DEFAULT 'user',
  `inventory` longtext DEFAULT NULL,
  `job` varchar(20) DEFAULT 'unemployed',
  `job_grade` int(11) DEFAULT 0,
  `loadout` longtext DEFAULT NULL,
  `position` longtext DEFAULT NULL,
  `firstname` varchar(16) DEFAULT NULL,
  `lastname` varchar(16) DEFAULT NULL,
  `dateofbirth` varchar(10) DEFAULT NULL,
  `sex` varchar(1) DEFAULT NULL,
  `status` longtext DEFAULT NULL,
  `is_dead` tinyint(1) DEFAULT 0,
  PRIMARY KEY (`identifier`)
) ENGINE=InnoDB;
INSERT INTO `users` VALUES ('char1:license:{LIC1}','{{"money":1500,"bank":20000,"black_money":300}}','admin','{{"sandwich":3,"water_bottle":2,"mystery":5}}','police',2,'[{{"name":"WEAPON_PISTOL","ammo":42}}]','{{"x":10.5,"y":20.25,"z":30.0,"heading":90.0}}','O''Neil','Dave','1990-05-01','m','[{{"name":"hunger","val":500000}},{{"name":"thirst","val":250000}}]',0),('char2:license:{LIC1}','{{"money":5,"bank":6,"black_money":0}}','user','{{}}','unemployed',0,'[]',NULL,'Anna','Smith','1995-01-02','f',NULL,1),('{LIC2}','{{"money":1,"bank":2,"black_money":3}}','user','[{{"name":"sandwich","count":1}}]','mechanic',1,NULL,NULL,'Bob','B','2000-01-01','m',NULL,0);
CREATE TABLE `owned_vehicles` (
  `owner` varchar(60) NOT NULL,
  `plate` varchar(12) NOT NULL,
  `vehicle` longtext DEFAULT NULL,
  `stored` tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`plate`)
) ENGINE=InnoDB;
INSERT INTO `owned_vehicles` VALUES ('char1:license:{LIC1}','ABC 123','{{"model":{uqm.signed32(uqm.joaat("adder"))},"plate":"ABC 123","fuelLevel":55.5}}',1),('char9:license:{"c"*40}','ZZZ 999','{{"model":1}}',1);
CREATE TABLE `billing` (
  `id` int,
  `identifier` varchar(60),
  `label` text
) ENGINE=InnoDB;
INSERT INTO `billing` VALUES (1,'char1:license:{LIC1}','Bill (it''s fine)'),(2,'{LIC2}','x');
CREATE TABLE `jobs` (
  `name` varchar(50),
  `label` varchar(50),
  `whitelisted` int
) ENGINE=InnoDB;
INSERT INTO `jobs` VALUES ('police','Police',1),('plumber','Plumber',0);
CREATE TABLE `job_grades` (
  `id` int,
  `job_name` varchar(50),
  `grade` int,
  `name` varchar(50),
  `label` varchar(50),
  `salary` int
) ENGINE=InnoDB;
INSERT INTO `job_grades` VALUES (1,'plumber',0,'rookie','Rookie',100),(2,'plumber',1,'boss','Boss',300);
CREATE TABLE `items` (
  `name` varchar(50),
  `label` varchar(50),
  `weight` int,
  `rare` tinyint,
  `can_remove` tinyint
) ENGINE=InnoDB;
INSERT INTO `items` VALUES ('sandwich','Sandwich',1,0,1),('pipe_wrench','Pipe wrench',2,0,1);
""")

# --- parser
rows = uqm.parse_value_rows("('a''b',NULL,-3,1.5,'x\\\\y\\n'),('z',1,2,3,4)")
check("parse quotes", rows[0][0] == "a'b", rows)
check("parse null/num", rows[0][1] is None and rows[0][2] == -3 and rows[0][3] == 1.5, rows)
check("parse escapes", rows[0][4] == "x\\y\n", rows)
check("parse 2 rows", len(rows) == 2)
check("joaat adder", uqm.joaat("adder") == 0xB779A091, hex(uqm.joaat("adder")))

with tempfile.TemporaryDirectory() as tmp:
    dump = os.path.join(tmp, "esx.sql")
    open(dump, "w", encoding="utf-8").write(DUMP)
    out = os.path.join(tmp, "out")

    def run(*args):
        return subprocess.run([sys.executable, TOOL, *args], capture_output=True, text=True)

    r = run("esx-db", dump, "--out", out, "--rewrite", os.path.join(tmp, "re.sql"))
    check("esx-db exit", r.returncode == 0, r.stdout + r.stderr)
    sql = open(os.path.join(out, "esx-to-uq.sql"), encoding="utf-8").read()
    check("3 characters", sql.count("'license:") >= 3 and "INSERT IGNORE INTO `players`" in sql)
    check("map table", "uq_esx_map" in sql and f"char1:license:{LIC1}" in sql)
    check("name escaped", "O''Neil" in sql)
    check("black money kept", '"black_money":300' in sql)
    check("cash from money", '"cash":1500' in sql)
    check("char2 cid", re.search(r"'license:%s', 2," % LIC1, sql) is not None or ", 2, 'license:%s'" % LIC1 in sql)
    check("position heading->w", '"w":90.0' in sql)
    check("hunger converted", '"hunger":50' in sql and '"thirst":25' in sql)
    check("isdead flag", '"isdead":true' in sql)
    check("inventory converted", '"name":"sandwich","amount":3' in sql and '"name":"weapon_pistol"' in sql and "mystery" not in sql)
    check("vehicle row", "INSERT INTO `player_vehicles`" in sql and "ABC 123" in sql)
    check("orphan vehicle skipped", "ZZZ 999" not in sql)
    check("idempotent vehicle", "WHERE NOT EXISTS" in sql)
    check("old tables untouched", "DROP" not in sql and "INTO `users`" not in sql and "UPDATE `users`" not in sql)
    check("rollback safe", sql.rstrip().endswith("COMMIT;"))
    cids = re.findall(r"\('(?:char\d:license:|)[0-9a-f:]+[a-z0-9:]*', '([A-Z]{3}\d{5})'", sql)
    check("citizenid format", len(set(cids)) == 3, cids)

    # deterministic
    r2 = run("esx-db", dump, "--out", os.path.join(tmp, "out2"))
    sql2 = open(os.path.join(tmp, "out2", "esx-to-uq.sql"), encoding="utf-8").read()
    strip = lambda s: re.sub(r"-- Generated.*\n", "", s)
    check("deterministic output", strip(sql) == strip(sql2))

    # rewrite
    rw = open(os.path.join(tmp, "re.sql"), encoding="utf-8").read()
    check("billing rewritten", f"char1:license:{LIC1}" not in rw.split("CREATE TABLE `billing`")[1] and re.search(r"'[A-Z]{3}\d{5}'", rw))
    check("users table untouched", f"char1:license:{LIC1}" in rw.split("CREATE TABLE `owned_vehicles`")[0])
    check("quote in text kept", "Bill (it''s fine)" in rw)

    # jobs / items
    r = run("esx-jobs", dump, "--out", out)
    jobs = open(os.path.join(out, "esx_jobs.lua"), encoding="utf-8").read()
    check("jobs plumber", "UQCore.Shared.Jobs['plumber']" in jobs and "payment = 300, isboss = true" in jobs, jobs)
    check("existing job skipped", "Jobs['police']" not in jobs)
    r = run("esx-items", dump, "--out", out)
    items = open(os.path.join(out, "esx_items.lua"), encoding="utf-8").read()
    check("items weight grams", "pipe_wrench" in items and "weight = 2000" in items and "'sandwich'" not in items, items)

    # cfg
    cfg = os.path.join(tmp, "server.cfg")
    open(cfg, "w").write("ensure oxmysql\nensure uq-core\nensure [esx]\nensure es_extended\nensure esx_basicneeds\nensure esx_status\nensure esx_foo\n")
    r = run("esx-cfg", cfg)
    check("cfg esx->uq", "[uq]" in r.stdout and "esx_basicneeds -> uq-hud" in r.stdout, r.stdout)
    check("cfg dedupe hud", "esx_status removed" in r.stdout, r.stdout)
    check("cfg unknown kept", "esx_foo" in r.stdout)

    # scan
    res = os.path.join(tmp, "resources", "my_job")
    os.makedirs(res)
    open(os.path.join(res, "fxmanifest.lua"), "w").write("fx_version 'cerulean'\nshared_script '@es_extended/imports.lua'\n")
    open(os.path.join(res, "server.lua"), "w").write(textwrap.dedent("""
        ESX.RegisterServerCallback('x', function(src, cb) cb(1) end)
        local xPlayer = ESX.GetPlayerFromId(source)
        xPlayer.addMoney(5)
        xPlayer.doesNotExist()
        ESX.NoSuchFunction()
        MySQL.query('UPDATE users SET firstname = ? WHERE identifier = ?', {})
        local x = exports['esx_unknownthing']:foo()
    """))
    r = run("esx-scan", os.path.join(tmp, "resources"))
    check("scan finds missing api", "ESX.NoSuchFunction" in r.stdout, r.stdout)
    check("scan finds missing xPlayer method", "doesNotExist" in r.stdout, r.stdout)
    check("scan finds users write", "writes to users" in r.stdout, r.stdout)
    check("scan finds esx dep", "esx_unknownthing" in r.stdout, r.stdout)
    check("scan known api quiet", "ESX.RegisterServerCallback" not in r.stdout and "addMoney()" not in r.stdout, r.stdout)

print(f"\n{ok} passed, {fail} failed")
sys.exit(1 if fail else 0)
