#!/bin/zsh
# Запуск учебной 1С с поддержкой ODBC на macOS.
#
# Учебная платформа подписана с hardened runtime: dlopen("libodbc.dylib") ищет только в /usr/lib
# (защищён SIP), переменные DYLD_* игнорируются. Поэтому используется ~/.local/1cv8t-odbc —
# каталог-обёртка (симлинки на /opt/1cv8t/<версия>) с копией бинарника 1cv8t, переподписанной
# ad-hoc без hardened runtime. Оригинальная установка не изменяется. Создаётся tools/setup_odbc.sh.
#
# Использование:
#   tools/run_1c.sh                 — Предприятие, база Kis_/1
#   tools/run_1c.sh DESIGNER        — Конфигуратор
#   tools/run_1c.sh ENTERPRISE /Execute epf/ПросмотрВнешнихДанных.epf
set -eu
LAB=${0:A:h:h}
IB=${IB:-${LAB:h}/1}
MODE=${1:-ENTERPRISE}; shift $(( $# > 0 ? 1 : 0 ))

export DYLD_FALLBACK_LIBRARY_PATH=$HOME/.local/odbc-x86_64/lib:/usr/lib
exec "$HOME/.local/1cv8t-odbc/1cv8t" "$MODE" /F "$IB" "$@"
