# Pesata

App iPhone (iOS 18+) che riceve via Bluetooth le pesate delle bilance Laica/YoHealth e le salva da sola in Apple Salute.
Gratuita, open source, senza account, pubblicità o server.

*English: unofficial iPhone app that reads Laica/YoHealth Bluetooth scales and saves to Apple Health. The app is in
Italian. Reports about other scales are welcome in English: see [Issues](../../issues/new/choose).*

> **Progetto amatoriale, 100% vibe coded.** Tutto il codice è stato scritto da un'intelligenza artificiale (Claude Opus
> 5.6). Funziona con la bilancia su cui è stato provato, una Laica PS7003, ma non ha avuto una revisione professionale.
> Lo usi a tuo rischio, senza alcuna garanzia: vedi [Avvertenze](#avvertenze).

## Hai un'altra bilancia? Provala
Finora è provata solo con una **Laica PS7003**. Facci sapere come va con la tua, anche se funziona:
1. In Pesata apri **Profilo › Diagnostica bilancia › Registra per una segnalazione** e pesati.
2. Rileggi il log: contiene il peso e i nomi dei dispositivi Bluetooth vicini.
3. [Apri una segnalazione](../../issues/new/choose) con marca, modello e log. Le segnalazioni sono pubbliche.

Se non vuoi pubblicare il tuo peso, registra il log pesando un oggetto.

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
sincronizzazione con Salute potrebbe non funzionare se lo strumento non conserva il permesso HealthKit.

Con un Apple ID gratuito l'app scade dopo 7 giorni e va rinnovata.

## Backup
Nel Profilo si sceglie una cartella, di solito in iCloud Drive: Pesata ci salva `Pesata backup.json` dopo ogni
pesata. Dopo una reinstallazione basta scegliere di nuovo la stessa cartella per recuperare lo storico.
Il file non è cifrato. È un backup, non una sincronizzazione: non usare la stessa cartella con due iPhone.

## Limiti
- L'app deve essere aperta durante la pesata: iOS non consegna in background questo tipo di trasmissione.
- In Salute finiscono peso, BMI, massa grassa e massa magra. Acqua, muscolo, ossa, grasso viscerale ed età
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
- Il software è fornito "così com'è", senza garanzie e senza responsabilità degli autori, nei limiti di legge: vedi
  [LICENSE](LICENSE).
- **Progetto indipendente, non affiliato, sponsorizzato o approvato da Laica S.p.A. o YoHealth.** I nomi appartengono ai
  rispettivi titolari e sono usati solo per indicare la compatibilità. Qui non ci sono loghi, immagini, software o
  firmware di queste aziende. Se sei un titolare di diritti e c'è un problema, apri una segnalazione.

## Licenza
Copyright (C) 2026 Konron84. Software libero con licenza [GNU GPL v3](LICENSE) o successiva: puoi usarlo, modificarlo e
ridistribuirlo, ma chi lo ridistribuisce, anche modificato, deve mantenere la nota di copyright, fornire il codice
sorgente e usare la stessa licenza. Le parti di terzi restano sotto la loro licenza MIT: vedi
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Crediti
App realizzata interamente con Claude Opus 5.6 (Anthropic), tramite Claude Code.

Protocollo e formule: https://github.com/piggei/laica-ps7002-ble-research (MIT, vedi
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)). Altro riferimento: https://github.com/giazack/Laica-BLE-Scale
