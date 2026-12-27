# Pesata

[English](README.md) | **Italiano**

App iPhone (iOS 18+) che riceve via Bluetooth le pesate delle bilance Laica/YoHealth e le salva da sola in Apple Salute.
Gratuita, open source, senza account, pubblicità o server. In italiano e inglese.

> **Progetto amatoriale, 100% vibe coded.** Tutto il codice è stato scritto da un'intelligenza artificiale (Claude Opus
> 5.6). Funziona con la bilancia su cui è stato provato, una Laica PS7003, ma non ha avuto una revisione professionale.
> Lo usi a tuo rischio, senza alcuna garanzia: vedi [Avvertenze](#avvertenze).

## Perché esiste
Ho una Laica PS7003. L'app ufficiale non faceva per me e, nella versione che ho usato (dicembre 2026), non ho trovato la
sincronizzazione con Apple Salute. Così ho creato Pesata per uso personale, e la condivido gratis nel caso serva ad altri.
È un'esperienza e un gusto personale, non un giudizio sulla qualità dei prodotti o dei servizi Laica.

## Ci serve il tuo aiuto
Pesata è stata provata davvero solo con **una Laica PS7003 e un iPhone 13 con iOS 27**. Altri formati di schermo sono stati visti
solo nel simulatore. Ci interessano **sia le prove riuscite sia quelle fallite**:
- **altre bilance**: per esempio Laica PS7002, PS7004 e PS7020, o qualsiasi bilancia che via Bluetooth si presenta come
  `YoHealth`, anche di un altro marchio. Potrebbero funzionare, ma non lo sappiamo;
- **altri iPhone e versioni di iOS**, dalla 18 in poi;
- **suggerimenti** su funzioni, grafica e traduzioni.

[**Apri una segnalazione**](../../issues/new/choose): bastano modello di bilancia, iPhone, iOS e com'è andata.
Puoi partire anche dall'app, da **Profilo › Scrivi su GitHub**: apre il modulo già compilato. Serve un account GitHub gratuito.

### Come inviare un log
Serve soprattutto se la bilancia non viene rilevata o i valori sono sbagliati:
1. In Pesata apri **Profilo › Diagnostica bilancia › Registra per una segnalazione** e pesati.
2. Rileggi il log: contiene il peso e i nomi dei dispositivi Bluetooth vicini. Togli ciò che non vuoi mostrare.
3. Incollalo nella segnalazione. **Le segnalazioni sono pubbliche.**

Se non vuoi pubblicare il tuo peso, registra il log pesando un oggetto. Non allegare app, firmware, manuali o altro materiale
di Laica o di altri produttori: basta il log.

## Struttura
- `App/`: interfaccia, Bluetooth, Apple Salute
- `ScaleCore/`: decodifica dei pacchetti, calcoli e logica della pesata. Test: `cd ScaleCore && swift test`

## Installazione
**Con Xcode (consigliata)**
1. Crea `Local.xcconfig` accanto a `Config.xcconfig` con una riga: `DEVELOPMENT_TEAM = IL_TUO_TEAM_ID`.
2. Apri `Pesata.xcodeproj`, collega l'iPhone e premi Run.

**Con l'IPA**
Il file nelle [Release](../../releases) non è firmato da uno sviluppatore: iOS non lo installa direttamente. Va firmato con
il proprio Apple ID usando uno strumento come AltStore o SideStore. **Questa strada non è stata provata**, e la
sincronizzazione con Apple Salute potrebbe non funzionare se lo strumento non conserva il permesso HealthKit.

Con un Apple ID gratuito l'app scade dopo 7 giorni e va rinnovata.

## Backup
Nel Profilo si sceglie una cartella, di solito in iCloud Drive: Pesata ci salva `Pesata backup.json` dopo ogni
pesata. Dopo una reinstallazione basta scegliere di nuovo la stessa cartella per recuperare lo storico.
Il file non è cifrato. È un backup, non una sincronizzazione: non usare la stessa cartella con due iPhone.

## Limiti
- L'app deve essere aperta durante la pesata: iOS non consegna in background questo tipo di trasmissione.
- In Apple Salute finiscono peso, BMI, massa grassa e massa magra. Acqua, muscolo, ossa, grasso viscerale ed età
  corporea non hanno un tipo corrispondente. Il metabolismo basale resta nell'app perché si sommerebbe
  all'energia a riposo già registrata da iPhone e Apple Watch.
- Provata con una Laica PS7003; protocollo e formule sono documentati dagli autori sulla PS7002.
- Un solo profilo; un peso che dista più di 5 kg dal precedente chiede conferma.
- Le misure di composizione corporea sono stime, non dati medici.

## Privacy
Pesata non invia dati a nessuno. Le pesate restano sull'iPhone, in Apple Salute e nella cartella di backup, se li attivi.
Il log viene condiviso solo se lo fai tu.

## Avvertenze
- **Non è un dispositivo medico.** Non usarla per diagnosi, terapie o decisioni sulla salute: rivolgiti a un medico.
- La composizione corporea è una stima. Chi porta un pacemaker o altri dispositivi impiantati non deve usare la misura
  dell'impedenza; segui sempre il manuale della bilancia.
- **Nessuna garanzia.** Il software è fornito "così com'è". Nei limiti consentiti dalla legge, gli autori non rispondono di
  danni, perdita di dati, valori errati, malfunzionamenti o altre conseguenze dell'uso: vedi [LICENSE](LICENSE).

### Rapporto con Laica e YoHealth
- **Progetto indipendente e non commerciale, non affiliato, sponsorizzato o approvato da Laica S.p.A. o YoHealth.** Non è
  un'app ufficiale. Per assistenza su Pesata non rivolgerti a Laica: non c'entra.
- I nomi appartengono ai rispettivi titolari e sono usati solo per indicare la compatibilità.
- Lo scopo è l'interoperabilità: leggere i dati che la propria bilancia trasmette via Bluetooth. Pesata riceve soltanto, non
  modifica la bilancia e non si collega a server o account di Laica.
- Qui non ci sono loghi, immagini, app, codice o firmware di queste aziende. Protocollo e formule vengono da una ricerca
  indipendente pubblicata con licenza MIT: vedi [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
- Sei un titolare di diritti e vedi un problema? [Apri una segnalazione](../../issues/new/choose): la esamineremo in buona
  fede e correggeremo o rimuoveremo ciò che serve.

## Licenza
Copyright (C) 2026 Konron84. Software libero con licenza [GNU GPL v3](LICENSE) o successiva: puoi usarlo, modificarlo e
ridistribuirlo, ma chi lo ridistribuisce, anche modificato, deve mantenere la nota di copyright, fornire il codice
sorgente e usare la stessa licenza. Le parti di terzi restano sotto la loro licenza MIT: vedi
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Crediti
Pesata è nata da questi due progetti, senza i quali non esisterebbe. Grazie ai loro autori:
- [**piggei/laica-ps7002-ble-research**](https://github.com/piggei/laica-ps7002-ble-research): documentazione del protocollo
  Bluetooth e formule della composizione corporea usate da Pesata (licenza MIT, vedi
  [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)).
- [**giazack/Laica-BLE-Scale**](https://github.com/giazack/Laica-BLE-Scale): integrazione per Home Assistant della Laica PS7002L,
  consultata come riferimento per il protocollo. Pesata non ne include il codice.

I due progetti sono indipendenti da Pesata: per problemi con questa app scrivi qui, non a loro.

App realizzata interamente con Claude Opus 5.6 (Anthropic), tramite Claude Code.
