#!/bin/sh
set -e

# Un server.pid / pid di Sphinx rimasti da un arresto non pulito impediscono l'avvio
rm -f /usr/src/app/tmp/pids/server.pid /usr/src/app/log/*.sphinx.pid
mkdir -p tmp/pids tmp/binlog/production log db/sphinx

# La 4.0 richiede MySQL 8.4 o successivo: con un database più vecchio il container non parte
bundle exec ruby docker/check-db-version.rb

# Sphinx viene configurato, indicizzato e avviato da
# config/initializers/start_thinking_sphinx.rb (ts:rebuild) all'avvio di Rails.
exec "$@"
