# Archivista - immagine riproducibile (4.1)
#
# Debian 11 "bullseye", Ruby 2.7.8, Bundler 2.4, Rails 5.2, Manticore Search.
# Le versioni delle gemme sono bloccate dal Gemfile.lock.
#
# Build:  docker build -t <registry>/archivista-plu:<versione> .

FROM ruby:2.7.8-bullseye

# Debian 11 è fuori supporto (LTS terminato ad agosto 2026) e i pacchetti stanno passando
# su archive.debian.org: si usa l'archivio, che resta stabile (build riproducibile).
# Tappa intermedia: la versione da mettere in produzione sarà su Debian 12 con Ruby 3.
RUN printf '%s\n' \
      'deb http://archive.debian.org/debian bullseye main' \
      'deb http://archive.debian.org/debian-security bullseye-security main' \
      > /etc/apt/sources.list \
 && rm -f /etc/apt/sources.list.d/* \
 && printf 'Acquire::Check-Valid-Until "false";\n' > /etc/apt/apt.conf.d/99archive

# Motore di ricerca: Sphinx 2.2 non è più distribuito né mantenuto. Manticore Search è il
# suo fork mantenuto, legge la stessa configurazione ed è supportato da Thinking Sphinx 5.
# Repository ufficiale Manticore; la chiave si accetta solo se l'impronta è quella attesa.
# - manticore-server-core: searchd; manticore-tools: indexer
# - libmariadb3: client MySQL caricato dall'indexer per leggere il database
ARG MANTICORE_VERSION=32.1.3-26112010-9d4cd4df2
ARG MANTICORE_KEY_FPR=1E5171BE1E522F8C900D0FF4B48FF4F279F5BFA6
RUN curl -fsSL -o /tmp/manticore.asc https://repo.manticoresearch.com/GPG-KEY-SHA256-manticore \
 && gpg --show-keys --with-colons /tmp/manticore.asc | grep -q "^fpr:::::::::${MANTICORE_KEY_FPR}:" \
 && gpg --dearmor < /tmp/manticore.asc > /usr/share/keyrings/manticore.gpg \
 && rm /tmp/manticore.asc \
 && echo 'deb [signed-by=/usr/share/keyrings/manticore.gpg] https://repo.manticoresearch.com/repository/manticoresearch_bullseye bullseye main' \
      > /etc/apt/sources.list.d/manticore.list \
 && apt-get update \
 && apt-get install -y --no-install-recommends \
      nodejs \
      libmariadb3 \
      manticore-common=${MANTICORE_VERSION} \
      manticore-server-core=${MANTICORE_VERSION} \
      manticore-tools=${MANTICORE_VERSION} \
 && rm -rf /var/lib/apt/lists/*

# Utente senza privilegi che esegue l'applicazione e Sphinx (uid/gid 1000). Il codice resta
# di root e non è modificabile dall'applicazione; sono scrivibili solo le cartelle di lavoro.
RUN groupadd --gid 1000 app \
 && useradd --uid 1000 --gid app --create-home --shell /usr/sbin/nologin app

WORKDIR /usr/src/app

# Prima solo Gemfile/Gemfile.lock: lo strato delle gemme resta in cache
# finché non cambiano le dipendenze. BUNDLE_FROZEN fa fallire la build se
# Gemfile e Gemfile.lock non sono allineati invece di risolvere versioni nuove.
ENV BUNDLE_FROZEN=true \
    BUNDLE_WITHOUT=development:test
COPY Gemfile Gemfile.lock ./
RUN gem install bundler -v "$(tail -1 Gemfile.lock | tr -d ' ')" -N \
 && bundle install --jobs 4 --retry 3 \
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

# Scritti a ogni avvio: log, pid, indici e binlog di Manticore, configurazione generata da
# thinking-sphinx (config/production.sphinx.conf: si rende scrivibile solo quel file).
RUN mkdir -p tmp/pids tmp/cache tmp/binlog/production log db/sphinx \
 && touch config/production.sphinx.conf \
 && chown -R app:app tmp log db/sphinx config/production.sphinx.conf

USER 1000:1000

EXPOSE 3000
ENTRYPOINT ["docker-entrypoint.sh"]
CMD ["bundle", "exec", "rails", "server", "-p", "3000", "-b", "0.0.0.0"]
