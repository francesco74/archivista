# Archivista - immagine riproducibile
#
# Stesso stack delle immagini in produzione (archivista-plu:3.1.1-9):
# Debian 9 "stretch", Ruby 2.3.8, Bundler 1.17.3, Rails 4.2.1, Sphinx 2.2.
# Le versioni delle gemme sono bloccate dal Gemfile.lock.
#
# Build:  docker build -t <registry>/archivista-plu:<versione> .

FROM ruby:2.3.8-stretch

# Debian stretch è fuori supporto: i repository sono stati spostati su archive.debian.org,
# che oggi è firmato con chiavi più recenti di quelle presenti in stretch.
# Le chiavi ufficiali (buster, bullseye, bookworm) vengono prese dall'immagine Debian bullseye.
COPY --from=debian:bullseye-slim /usr/share/keyrings/debian-archive-keyring.gpg \
     /etc/apt/trusted.gpg.d/debian-archive-keyring-bullseye.gpg
RUN printf '%s\n' \
      'deb http://archive.debian.org/debian stretch main' \
      'deb http://archive.debian.org/debian-security stretch/updates main' \
      > /etc/apt/sources.list \
 && printf 'Acquire::Check-Valid-Until "false";\n' > /etc/apt/apt.conf.d/99archive

# sphinxsearch: motore di ricerca full-text usato da thinking-sphinx
RUN apt-get update \
 && apt-get install -y --no-install-recommends sphinxsearch \
 && rm -rf /var/lib/apt/lists/*

# Utente senza privilegi che esegue l'applicazione e Sphinx (uid/gid 1000). Il codice resta
# di root e non è modificabile dall'applicazione; sono scrivibili solo le cartelle di lavoro.
RUN groupadd --gid 1000 app \
 && useradd --uid 1000 --gid app --create-home --shell /usr/sbin/nologin app

WORKDIR /usr/src/app

# Prima solo Gemfile/Gemfile.lock: lo strato delle gemme resta in cache
# finché non cambiano le dipendenze. --frozen fa fallire la build se
# Gemfile e Gemfile.lock non sono allineati invece di risolvere versioni nuove.
COPY Gemfile Gemfile.lock ./
RUN bundle install --frozen --jobs 4 --retry 3 --without development:test \
 && rm -rf /usr/local/bundle/cache/*.gem

COPY . .
COPY docker/database.yml config/database.yml
COPY docker/secrets.yml  config/secrets.yml
COPY docker/entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

ENV RAILS_ENV=production

# Gli asset si precompilano in build (in produzione config.assets.compile = false).
# Non serve il database; il secret è fittizio e vale solo per questo passo.
RUN SECRET_KEY_BASE=precompile-only bundle exec rake assets:precompile

# Scritti a ogni avvio: log, pid, indici e binlog di Sphinx, configurazione generata da
# thinking-sphinx (config/production.sphinx.conf: si rende scrivibile solo quel file).
RUN mkdir -p tmp/pids tmp/cache tmp/binlog/production log db/sphinx \
 && touch config/production.sphinx.conf \
 && chown -R app:app tmp log db/sphinx config/production.sphinx.conf

USER 1000:1000

EXPOSE 3000
ENTRYPOINT ["docker-entrypoint.sh"]
CMD ["bundle", "exec", "rails", "server", "-p", "3000", "-b", "0.0.0.0"]
