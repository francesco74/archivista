# ArchiVista 4 – documentazione tecnica

Per chi installa, aggiorna e mantiene ArchiVista. Cos'è e cosa permette di consultare:
[README.md](README.md). ArchiVista legge il database di Archimista: l'installazione completa (con
esempio docker compose, MySQL, Kubernetes) è descritta in
[README-TECH di Archimista](https://github.com/francesco74/archimista/blob/4.0/README-TECH.md);
qui solo quello che riguarda ArchiVista.

## Componenti

| | 3.1.1 | 4.0 |
|---|---|---|
| Sistema dell'immagine | Debian 9 | Debian 13 (`ruby:3.4.13-trixie`) |
| Ruby / Rails | 2.3 / 4.2.1 | 3.4 / 8.1 |
| Ricerca | Sphinx 2.2 | Manticore Search 32 (thinking-sphinx 5.6) |
| Utente nel container | root | `app`, uid/gid 1000 |
| JavaScript | jQuery 1.12, jQuery UI 1.10, Magnific Popup 0.9 | jQuery 3.7, jQuery UI 1.13, Magnific Popup 1.2 |

ArchiVista non scrive nel database e non ha volumi: l'indice di ricerca sta nel container e viene
ricostruito a ogni avvio.

### Cosa cambia nella 4.x per chi gestisce il sistema

- Sphinx 2.2, non più mantenuto, è sostituito da Manticore Search, che ne è la continuazione. La ricerca
  avanzata è integrata: i progetti separati archivista-ng e archimista-api non servono più.
- **Sicurezza**: corrette vulnerabilità di tipo SQL injection e cross-site scripting, librerie
  aggiornate, container senza privilegi di root.
- **Accessibilità**: nessuna violazione WCAG 2.1 AA rilevata da axe-core sulle pagine principali.

### File principali

| Percorso | Contenuto |
|---|---|
| `Dockerfile`, `docker/entrypoint.sh`, `docker/database.yml` | immagine (Manticore installato dal repository ufficiale, con versione e chiave verificate) |
| `docker/check-db-version.rb` | controllo all'avvio: il database deve essere MySQL 8.4 o successivo, altrimenti il container non parte |
| `app/indices/main_index.rb` | cosa viene indicizzato e regole di visibilità |
| `app/models/concerns/search_text.rb` | testo dei record collegati aggiunto all'indice (`search_extra_text`) |
| `app/controllers/search_controller.rb` | ricerca semplice e avanzata |
| `config/initializers/start_thinking_sphinx.rb` | indicizzazione e avvio di Manticore all'avvio di Rails |
| `app/models/site_setting.rb` | logo e testi dell'intestazione scritti da Archimista (sola lettura) |
| `config/settings.yml` | nome e versione mostrata del sito (`server_app_version`, `server_site_version`: 4.1.0-rc3), indirizzi degli oggetti digitali |
| `config/thinking_sphinx.yml` | porta e tabella dei caratteri (lettere accentate) |

## Costruire l'immagine

```bash
docker build -t <registry>/archivista-plu:4.1.0-rc3 .
```

Gli asset (Sprockets) sono precompilati nella build. Gemme bloccate da `Gemfile.lock`: per
cambiarle si rigenera il lock con la Ruby dell'immagine, come per Archimista.

## Variabili d'ambiente

| Variabile | Uso |
|---|---|
| `SECRET_KEY_BASE` | obbligatoria (ArchiVista non ha login; serve a Rails per i cookie). La stessa di Archimista: un valore nuovo, non quello della 3.1.1 |
| `RAILS_LOG_TO_FILE` | `true`: log in `log/production.log` invece che sullo standard output (default) |
| `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USERNAME`, `DB_PASSWORD`, `DB_POOL` | database di Archimista (default `db`, 3306, `archimista`, `root`) |
| `DB_WAIT_SECONDS` | attesa del database per il controllo di versione all'avvio (default 60); scaduta, il container prosegue con un avviso |
| `DIGIT_OBJ_HOST_URL` | indirizzo pubblico da cui si servono gli oggetti digitali, di solito quello di Archimista (es. `https://archimista.example.it`). Vuota = stesso server di ArchiVista, che però non ha i file |
| `GROUP_IMAGES_HOST_URL` | come sopra, per loghi e immagini del carosello dei gruppi |
| `HEADER_OWNER_NAME`, `HEADER_OWNER_URL`, `SITE_TAGLINE` | ente di appartenenza (barra sottile in cima e piè di pagina), suo sito, sottotitolo sotto il nome. Valori di riserva: di norma si impostano in Archimista, "Sito pubblico" |
| `SITE_URL` | indirizzo pubblico del sito, compreso l'eventuale percorso (es. `https://example.it/archivista`), usato nella sitemap, negli indirizzi canonici, nella citazione ("Come citare"), in "Link risorsa" e nell'esportazione della ricerca. In produzione va impostata: vuota = l'indirizzo con cui si apre la pagina, che può essere interno |
| `SEARCH_REFRESH_SECONDS` | ogni quanti secondi cercare modifiche da portare nella ricerca e nella linea del tempo (default 120, minimo 30; 0 = solo al riavvio) |
| `IIIF_SERVER_URL` | base IIIF di Cantaloupe con la barra finale, la stessa di Archimista: attiva l'ingrandimento delle immagini delle unità. Vuota = solo la galleria |

Queste variabili sono lette da `config/settings.yml`.

### Logo e testi dell'intestazione

Si impostano in Archimista (Strumenti, "Sito pubblico", solo superadmin) e Archivista li legge
dalla tabella `site_settings`. Il logo mostrato è, nell'ordine:

1. nelle pagine di un gruppo, il primo logo del gruppo (Archimista, Gestione gruppi);
2. il logo di "Sito pubblico", servito da Archimista (`GROUP_IMAGES_HOST_URL`);
3. `public/images/logo.jpg`.

Se la tabella non esiste ancora (Archimista non aggiornato), Archivista usa il logo predefinito e
le variabili d'ambiente.
`ENABLE_ADVANCED_SEARCH` e `ADVANCED_SEARCH_URL` della 3.1.1 non servono più.

### Scorrimento automatico delle immagini in home page

Spento in partenza: le immagini si scorrono con frecce e pallini. Si accende in Archimista ("Sito
pubblico"), con la durata di ogni immagine (da 5 a 60 secondi), e vale subito, senza riavviare. Quando
è acceso c'è un pulsante Pausa/Avvia (WCAG 2.2.2); lo scorrimento si sospende con il mouse o la tastiera
sul carosello e non parte se il sistema dell'utente chiede meno animazioni. Se nel database mancano
le colonne (migrazione di Archimista 4.1 non eseguita) resta spento.

## Ricerca

- All'avvio di Rails (`start_thinking_sphinx.rb`) si eseguono `ts:stop` e `ts:rebuild`:
  configurazione, indicizzazione e avvio di Manticore nel container. Con il database della Rete
  (circa 54.000 unità e 600 complessi) richiede circa un minuto; nel frattempo la ricerca non
  risponde.
- Le modifiche fatte in Archimista entrano nell'indice **da sole, entro un paio di minuti** (`SearchIndexRefresher`):
  ogni `SEARCH_REFRESH_SECONDS` si guarda se la cronologia (`record_changes`) ha voci nuove e, solo in quel caso, si
  ricostruisce l'indice (circa 6 secondi) senza fermare la ricerca. Una volta all'ora si ricostruisce comunque.
- **Attenzione**: `rails runner` o `rails console` nel container eseguono anch'essi l'avvio di
  Rails, quindi fermano e ricostruiscono l'indice. Per comandi di controllo usare un task rake.
- Indicizzati: unità, complessi, soggetti produttori, soggetti conservatori, con campi separati
  per titolo (`display_name`), descrizione (`content`), segnature (`reference`), altri campi
  (`notes`) e soggetti (`sc2`), più gli attributi dei complessi di appartenenza per i filtri.
- **Visibilità**: entrano nell'indice solo i record pubblicati il cui complesso e i cui livelli
  superiori sono pubblicati e non nel cestino. Le stesse regole valgono per l'accesso diretto
  alle schede (`ApplicationController#find_public_fond`): altrimenti 404.
- Parametri della ricerca: `q`, `mode` (`all`, `any`, `phrase`), `field`, `fonds[]` (complessi),
  `fond_id` (un complesso e i suoi sottolivelli), `advanced=1` (apre il pannello avanzato).

## Oggetti digitali

I file stanno nel volume di Archimista; ArchiVista genera solo gli indirizzi
(`DIGIT_OBJ_HOST_URL/digital_objects/<token>/<formato>.<estensione>`). Le immagini si aprono in
una galleria (Magnific Popup), i PDF in un iframe con il file originale.

Con `IIIF_SERVER_URL` le immagini delle unità si aprono anche in [OpenSeadragon](https://openseadragon.github.io/)
6.1.1 (`public/openseadragon/`, licenza BSD-3, integrità sha512 verificata), caricato solo quando serve:
`app/assets/javascripts/zoom-viewer.js`. Il server IIIF deve essere raggiungibile dal browser e consentire richieste
da altri siti (CORS); se non risponde si vede la copia ridotta.

## Motori di ricerca

`/sitemap.xml` elenca le schede pubblicate, divise in file; `/robots.txt` è generato e la indica. Ogni pagina ha titolo,
descrizione e indirizzo canonico (`app/helpers/seo_helper.rb`). Un `robots.txt` vale solo nella radice del dominio: se
il sito sta in un percorso (`/archivista`), va indicata la sitemap in quello del dominio o nella Search Console.

## Controlli di salute

`/up` (l'applicazione risponde) e `/up/ready` (risponde anche il database, altrimenti 503). L'avvio può durare alcuni
minuti, perché si ricostruisce l'indice di ricerca: la sonda di *startup* deve tenerne conto.

## JavaScript e CSS

- **Grafica**: [Bootstrap Italia](https://italia.github.io/bootstrap-italia/) 2.18.3, la libreria
  di Designers Italia (Bootstrap 5, licenza BSD-3). I file distribuiti dal pacchetto npm
  (`bootstrap-italia-2.18.3.tgz`, integrità sha512 verificata) sono in `public/bootstrap-italia/`:
  CSS e JavaScript (`bootstrap-italia.bundle.min.js`, caricato in fondo alla pagina), icone
  (`svg/sprites.svg`, usate con l'helper `it_icon`) e il carattere Titillium Web (solo `woff2`,
  dichiarato in `master.css`). Stanno fuori dalla pipeline perché il bundle è JavaScript moderno
  che Uglifier non sa comprimere; gli indirizzi ricevono `?v=<impronta>` come `provincia.css`.
  Per aggiornarla si sostituiscono i file con quelli di una versione nuova.
  Niente Sass da compilare: le gemme `bootstrap-sass` e `sass-rails` (Sass 3.7, non più mantenuto)
  sono state tolte.
- `app/assets/stylesheets/master.css`: solo ciò che Bootstrap Italia non prevede (home, ricerca,
  albero dei complessi). `public/stylesheets/provincia.css`: regole di accessibilità della Provincia
  (collegamenti sempre sottolineati, focus da tastiera molto visibile), applicate per ultime.
- **Telefono**: sotto i 992 pixel di larghezza (breakpoint `lg`) il menu si apre dal pulsante,
  l'albero dei complessi e i filtri della ricerca sono pannelli richiudibili, l'elenco delle unità
  sta sopra la scheda. Dopo la scelta di un nodo o di un'unità il pannello si chiude e la pagina
  scorre al contenuto (`fonds.js`).
- `app/assets/javascripts/application.js`: jQuery 3.7.1 (gemma `jquery-rails`), jQuery UI 1.13.3
  (solo core, mouse e resizable, dai file del pacchetto npm ufficiale), pjax (`pjax_rails` 0.5),
  jsTree 1.0-rc3, Magnific Popup 1.2.0, jQuery.scrollTo.
- `vendor/assets/javascripts/jquery.browser-compat.js`: `$.browser`, `.andSelf()`, `.size()` per
  jsTree 1.0 (non c'è jQuery Migrate).
- **Albero dei complessi**: jsTree annulla il clic sui nodi e pjax dalla 0.5 ignora i clic annullati;
  il caricamento della scheda è quindi fatto in `fonds.js` con `$.pjax(...)`.
- `public/stylesheets/provincia.css` è fuori dalla pipeline: il suo indirizzo
  riceve `?v=<impronta del contenuto>` (`config/initializers/public_folder_assets.rb`), così dopo un
  aggiornamento i browser non usano la copia vecchia.

## Sicurezza

- Query di ricerca costruite con i parametri ammessi e i caratteri speciali di Manticore protetti.
- Testi delle schede mostrati senza eseguire HTML o script; la formattazione ammessa resta.
- Header: `Content-Security-Policy` (niente inclusione in frame di altri siti, niente plugin, form
  solo verso lo stesso sito), `Referrer-Policy`, `Permissions-Policy`.
- Container come utente 1000; scrivibili solo `tmp/`, `log/` e i file di Manticore.
- Ingress: ArchiVista è in sola consultazione, basta un limite basso al corpo delle richieste
  (in uso: 1 MB).

## Aggiornamento dalla 3.1.1

1. Aggiornare insieme ad Archimista (stesso database; la migrazione la esegue Archimista). Il
   database deve essere già passato a MySQL 8.4 (README-TECH di Archimista, "Database: MySQL 8.4").
2. Impostare `SECRET_KEY_BASE`, `DIGIT_OBJ_HOST_URL`, `GROUP_IMAGES_HOST_URL`; togliere
   `ENABLE_ADVANCED_SEARCH` e `ADVANCED_SEARCH_URL`.
3. Nessun dato da migrare per la ricerca: l'indice si crea all'avvio.
4. archivista-ng e archimista-api si possono spegnere.

## Verifiche

```bash
docker/run-tests.sh                                       # tutti
docker/run-tests.sh test/integration/search_test.rb       # un file
```

I test usano un MySQL temporaneo e un indice di ricerca proprio. `test/schema.rb` è una copia di `db/schema.rb` di
Archimista, che gestisce il database: va aggiornata quando quello cambia. Su GitHub girano a ogni push, insieme alla
ricerca di librerie con vulnerabilità note (`.github/workflows/controlli.yml`).

Dopo una modifica alla grafica conviene controllare nel browser anche albero dei complessi (clic sui nodi,
ridimensionamento), galleria e l'accessibilità con [axe-core](https://github.com/dequelabs/axe-core).
