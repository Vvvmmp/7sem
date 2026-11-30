#!/bin/zsh
# Загружает объекты ЛР 11 (lab11/config) в файловую информационную базу 1С.
# Использование: tools/load_config.sh <каталог ИБ> [рабочий каталог]
set -eu
IB=${1:?"каталог информационной базы"}
WORK=${2:-$(mktemp -d)}
LAB=${0:A:h:h}
V8=/opt/1cv8t/8.5.1.1150/1cv8t

python3 "$LAB/tools/gen_config.py"

rm -rf "$WORK/dump"; mkdir -p "$WORK/dump"
"$V8" DESIGNER /F "$IB" /DumpConfigToFiles "$WORK/dump" /Out "$WORK/dump.log" /DisableStartupDialogs
cat "$WORK/dump.log"

cp -R "$LAB/config/." "$WORK/dump/"

python3 - "$WORK/dump/Configuration.xml" <<'EOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8-sig").read()
def add(after_tag, line):
    global s
    if line in s:
        return
    i = s.rfind(after_tag)
    j = s.index("\n", i) + 1
    s = s[:j] + line + "\n" + s[j:]
add("<Report>", "\t\t\t<Report>ТоварыИзВнешнейБД</Report>")
add("</AccumulationRegister>", "\t\t\t<ExternalDataSource>ExternalSQL</ExternalDataSource>")
open(p, "w", encoding="utf-8-sig").write(s)
EOF

"$V8" DESIGNER /F "$IB" /LoadConfigFromFiles "$WORK/dump" /UpdateDBCfg /Out "$WORK/load.log" /DisableStartupDialogs
cat "$WORK/load.log"
echo "OK: конфигурация загружена в $IB"
