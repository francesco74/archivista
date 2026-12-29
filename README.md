# ArchiVista

ArchiVista è il sito pubblico su cui cittadini e studiosi consultano gli archivi descritti con
[Archimista](https://github.com/francesco74/archimista): complessi archivistici, unità, soggetti
produttori e conservatori, progetti, immagini e documenti digitalizzati.

Questo repository contiene la versione in uso nella **Rete Documentaria Lucchese** (Provincia di
Lucca), derivata da ArchiVista 3.1.1 e mantenuta dalla Provincia.

## Cosa si può consultare

- **I complessi archivistici**, con l'albero dei livelli (fondi, serie, sottoserie...) sempre accanto alla
  scheda, e le **unità** di ciascun livello.
- **I soggetti produttori e conservatori**, collegati agli archivi che hanno prodotto o che conservano.
- **I progetti** di inventariazione e riordino da cui provengono le descrizioni.
- **Gli oggetti digitali**: le immagini si sfogliano in una galleria, i PDF si leggono nella pagina.

Ogni ente aderente può avere le proprie pagine, con logo, presentazione e immagini, limitate ai suoi
archivi. Ogni scheda ha un indirizzo stabile e la citazione archivistica già pronta da copiare.

## La ricerca

Dalla home page si cerca in tutti i campi pubblici delle schede. Con la ricerca avanzata si può:

- cercare tutte le parole, almeno una, o la frase esatta;
- limitarsi a titolo, descrizione, segnature, soggetti o altri campi;
- scegliere uno o più complessi, compresi i loro sottolivelli.

Nella scheda di un complesso la casella "Cerca in questo complesso" limita la ricerca a
quell'archivio. I risultati mostrano un estratto del testo trovato e quante schede ci sono per ogni tipo.

## Cosa viene pubblicato

Le schede si scrivono e si pubblicano in Archimista: in ArchiVista non si modifica nulla. Una scheda
compare solo se è pubblicata **e** se lo sono anche il complesso a cui appartiene e tutti i livelli
superiori. Le schede in lavorazione o nel cestino non si trovano con la ricerca e non si aprono nemmeno
conoscendone l'indirizzo.

Le modifiche a una scheda già pubblicata si vedono subito; nella ricerca entrano quando l'indice viene
aggiornato, al riavvio del sito (se ne occupa chi gestisce l'installazione).

## Novità rispetto alla 3.1.1

- **Nuova grafica** secondo le linee guida di Designers Italia per i siti della pubblica amministrazione,
  adatta anche al telefono.
- **Ricerca su tutti i campi pubblici**, semplice e avanzata, nello stesso sito.
- **Accessibilità** secondo le WCAG 2.1, livello AA: uso da tastiera, testi leggibili anche ingranditi,
  immagini della home page che scorrono solo a comando.
- **Logo e intestazione** modificabili da Archimista, senza interventi tecnici.
- **Schede non pubblicate** protette anche dall'accesso diretto.
- **Sicurezza** rafforzata: chi usa ancora la 3.1.1 dovrebbe aggiornare.

Con la **4.1**, in preparazione:

- **Come citare**: ogni scheda riporta la citazione completa (istituto, fondo, serie, segnatura, titolo, date e
  indirizzo), da copiare con un pulsante.
- **Posizione sempre visibile nell'albero**: il complesso in cui ci si trova è evidenziato e portato in vista.
- **Linea del tempo**: le unità per secolo e per decennio, di tutti gli archivi o di un solo complesso.
- **Risultati della ricerca in un foglio di calcolo**, fino a 5.000 schede per volta.
- **Frecce** per scorrere le immagini della home page.
- **Scorrimento automatico delle immagini**, se l'ente lo desidera, con un pulsante per metterlo in pausa.
- **Ingrandimento delle immagini** fino al minimo dettaglio, a tutto schermo, per leggere una carta o un
  documento, se è disponibile un server di immagini IIIF.
- **Schede più facili da trovare con i motori di ricerca**, che ricevono l'elenco aggiornato di quelle pubblicate.

## Installazione

ArchiVista si installa su un server insieme ad Archimista, di cui usa la banca dati. L'installazione,
l'aggiornamento dalla 3.1.1 e la configurazione richiedono un tecnico informatico: le istruzioni sono in
**[README-TECH.md](README-TECH.md)**.

## Crediti

ArchiVista 3 è sviluppato da INGLOBA360 s.r.l., ed è un'evoluzione di ArchimistaWeb 1.0.

## Autori

* Codex Società Cooperativa, Pavia ([http://www.codexcoop.it](http://www.codexcoop.it))
* TAI S.a.s. ([http://www.taisas.com](http://www.taisas.com))
* INGLOBA360 s.r.l. ([http://www.ingloba360.it](http://www.ingloba360.it)), fino alla versione 3.1.1
* Provincia di Lucca, Rete Documentaria Lucchese – sezione Archivi
  ([sito](http://bibliolucca.it/SebinaOpacLUA/article/rete-archivistica-lucchese-sezione-archivi/archivi)):
  modifiche per la Rete e versione 4.0

## Contributi

Hanno contribuito alla revisione della versione 4 con segnalazioni e proposte:

* Bernardino Pasinelli, [ASiM – Archivi e Sistemi Multimediali](https://www.archivista.eu)

## Licenza

ArchiVista è rilasciato sotto licenza GNU General Public License v2.0 o successive.
