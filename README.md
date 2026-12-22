# ArchiVista

ArchiVista è il sito pubblico di consultazione delle descrizioni archivistiche prodotte con
[Archimista](https://github.com/francesco74/archimista): complessi archivistici con il loro
albero, unità, soggetti produttori e conservatori, progetti, oggetti digitali (immagini e PDF).
Mostra solo le schede pubblicate e legge lo stesso database di Archimista.

Questo repository contiene la versione in uso nella **Rete Documentaria Lucchese** (Provincia di
Lucca), derivata da ArchiVista 3.1.1 e mantenuta dalla Provincia.

## Versione 4.0

- **Nuova grafica secondo le linee guida di Designers Italia** (Bootstrap Italia), pensata anche
  per il telefono: menu che si apre dal pulsante, ricerca in evidenza nella home, albero dei
  complessi in un pannello richiudibile, filtri della ricerca a scomparsa.
- **Ricerca su tutti i campi pubblici**, con ricerca avanzata (prima affidata ai progetti separati
  archivista-ng e archimista-api, che non servono più):
  - tutte le parole, almeno una, o la frase esatta;
  - in tutti i campi oppure solo in titolo, descrizione, segnature, altri campi, soggetti (SC2);
  - limitata a uno o più complessi, compresi i sottolivelli; nella scheda di un complesso la
    casella "Cerca in questo complesso";
  - risultati con un estratto del testo trovato, conteggi per tipo di scheda.
- **Solo schede pubblicate**: un'unità o un complesso non pubblicato, oppure sotto un complesso
  non pubblicato o nel cestino, non compare nei risultati e non si apre nemmeno con l'indirizzo
  diretto.
- **Accessibilità** secondo le WCAG 2.1 livello AA (nessuna violazione rilevata da axe-core sulle
  pagine principali): navigazione da tastiera, collegamento "Vai al contenuto", pulsante per
  carosello che scorre solo a comando, testo leggibile con zoom al 200%.
- **Sicurezza**: corrette vulnerabilità di tipo SQL injection e cross-site scripting; librerie
  aggiornate (jQuery 3, Bootstrap Italia 2); container senza privilegi di root.
- **Piattaforma aggiornata**: Ruby 3.4, Rails 8.1, Debian 13; il motore di ricerca Sphinx 2.2,
  non più mantenuto, è sostituito da Manticore Search, che ne è la continuazione.

## Installazione

Serve Docker (o Kubernetes) e il database di Archimista, su MySQL 8.4 LTS. Istruzioni, configurazione e
aggiornamento dalla 3.1.1: **[README-TECH.md](README-TECH.md)**.

## Crediti

ArchiVista 3 è sviluppato da INGLOBA360 s.r.l., ed è un'evoluzione di ArchimistaWeb 1.0.

## Autori

* Codex Società Cooperativa, Pavia ([http://www.codexcoop.it](http://www.codexcoop.it))
* TAI S.a.s. ([http://www.taisas.com](http://www.taisas.com))
* INGLOBA360 s.r.l. ([http://www.ingloba360.it](http://www.ingloba360.it)), fino alla versione 3.1.1
* Provincia di Lucca, Rete Documentaria Lucchese – sezione Archivi
  ([sito](http://bibliolucca.it/SebinaOpacLUA/article/rete-archivistica-lucchese-sezione-archivi/archivi)):
  modifiche per la Rete e versione 4.0

## Licenza

ArchiVista è rilasciato sotto licenza GNU General Public License v2.0 o successive.
