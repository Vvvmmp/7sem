#!/bin/zsh
# Готовит ODBC для учебной 1С (x86_64, Rosetta) на macOS Apple Silicon:
#   1) собирает x86_64 unixODBC, libpq и psqlODBC в ~/.local/odbc-x86_64
#      (в Homebrew для arm64 нет x86_64-сборок, а 1С может загрузить только x86_64-библиотеки);
#   2) регистрирует драйвер "PostgreSQL Unicode" и System DSN ExternalDB_Lab;
#   3) создаёт ~/.local/1cv8t-odbc — обёртку платформы без hardened runtime (см. run_1c.sh).
# Требуется: Xcode CLT, brew (autoconf automake libtool), исходники берутся через `brew fetch -s`.
set -eu
P=$HOME/.local/odbc-x86_64
V8DIR=${V8DIR:-/opt/1cv8t/8.5.1.1150}
B=$(mktemp -d)
mkdir -p $P

brew fetch -s unixodbc libpq psqlodbc >/dev/null
src() { brew --cache -s $1; }

export CC="clang -arch x86_64" CFLAGS="-O2" MACOSX_DEPLOYMENT_TARGET=12.0
cd $B
tar xzf "$(src unixodbc)" && cd unixODBC-*
./configure --prefix=$P --host=x86_64-apple-darwin --enable-gui=no --disable-dependency-tracking
make -j8 && make install

cd $B; tar xjf "$(src libpq)" && cd postgresql-*
./configure --prefix=$P --host=x86_64-apple-darwin --without-openssl --without-icu --without-readline \
  --without-zlib --without-zstd --without-lz4
for d in src/interfaces/libpq src/include src/bin/pg_config src/common src/port; do make -j8 -C $d install; done

cd $B; tar xzf "$(src psqlodbc)" && cd psqlodbc-*
PATH=/opt/homebrew/opt/libtool/libexec/gnubin:$P/bin:$PATH autoreconf -fi
PATH=$P/bin:$PATH ./configure --prefix=$P --host=x86_64-apple-darwin --with-unixodbc=$P/bin/odbc_config --with-libpq=$P
make -j8 && make install

cat > $P/etc/odbcinst.ini <<EOF
[PostgreSQL Unicode]
Description = PostgreSQL ODBC driver (Unicode, x86_64)
Driver      = $P/lib/psqlodbcw.so
Setup       = $P/lib/psqlodbcw.so
UsageCount  = 1
EOF
cat > $P/etc/odbc.ini <<EOF
[ExternalDB_Lab]
Description = Тестовая внешняя БД для лабораторной работы
Driver      = PostgreSQL Unicode
Servername  = localhost
Port        = 5433
Database    = ExternalDB_Lab
Username    = postgres
Password    = 123
EOF

W=$HOME/.local/1cv8t-odbc
mkdir -p $W
for f in $V8DIR/*; do n=${f:t}; [[ $n == 1cv8t ]] || ln -sfn $f $W/$n; done
cp $V8DIR/1cv8t $W/1cv8t
codesign -d --entitlements :- $V8DIR/1cv8t > $W/.entitlements.plist 2>/dev/null
codesign --force --sign - --entitlements $W/.entitlements.plist $W/1cv8t

echo 'SELECT COUNT(*) FROM "Контрагенты"' | $P/bin/isql -b ExternalDB_Lab && echo "ODBC OK"
