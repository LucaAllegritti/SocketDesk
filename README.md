# SocketDesk — Sistema Distribuito di Messaggistica Aziendale

**SocketDesk** è un'applicazione distribuita in **Java** che simula un sistema di scambio di messaggi interno per la comunicazione tra i membri di un'azienda. Il progetto implementa un'architettura **client-server a tre livelli (3-Tier)** basata su **microservizi indipendenti** comunicanti tramite **Socket TCP multithreading** con protocollo **XML (UTF-8)**, cifratura **SHA-256** delle credenziali e persistenza su database relazionale **MySQL**.

---

## Indice
- [Architettura del Sistema](#architettura-del-sistema)
- [Struttura del Progetto](#struttura-del-progetto)
- [Requisiti e Installazione](#requisiti-e-installazione)
- [Configurazione (`server.conf`)](#configurazione-serverconf)
- [Console di Gestione Server (CLI)](#console-di-gestione-server-cli)
- [Protocollo di Comunicazione XML su TCP](#protocollo-di-comunicazione-xml-su-tcp)
- [Schema Database (`db_socketdesk`)](#schema-database-db_socketdesk)

---

## Architettura del Sistema

L'applicazione separa nettamente le responsabilità su tre livelli logici:

1. **Presentation Layer (Client Desktop Java Swing):** Interfaccia grafica per accesso, registrazione, consultazione della posta in arrivo/inviata, rubrica colleghi, composizione messaggi con allegati (fino a 2 MB) e configurazione dinamica dei nodi (`client.conf`). Cifra le password in **SHA-256** prima dell'invio e comunica esclusivamente tramite documenti **XML** su socket TCP.
2. **Business Logic Layer (Microservizi Java):** Tre server TCP indipendenti e multithreading (`ExecutorService` a pool fisso), ciascuno dedicato a una singola responsabilità aziendale:
   - **`AuthServer` (Porta `5125`):** Autenticazione utenti (`LOGIN`), registrazione nuovi account (`REGISTER`) e recupero della rubrica colleghi (`GET_UTENTI`).
   - **`SendMessageServer` (Porta `5993`):** Validazione e inoltro di nuovi messaggi a uno o più destinatari con supporto agli allegati codificati in Base64 (`SEND`).
   - **`ReceiveMessageServer` (Porta `5465`):** Recupero della posta in arrivo (`FETCH`) e inviata (`FETCH_SENT`), aggiornamento dello stato di lettura (`MARK_READ`) ed eliminazione dei messaggi (`DELETE`).
3. **Data Access Layer (MySQL / JDBC):** Gestione transazionale dei dati su DBMS relazionale tramite pattern DAO (`UtenteDAO`, `MessaggioDAO`).

```text
+-----------------------+
|   Client Desktop GUI  |  (Presentation Layer - SHA-256 & XML)
+-----------+-----------+
            |
            |  Socket TCP (XML / UTF-8)
            +------------------------+------------------------+
            |                        |                        |
            v                        v                        v
+-----------------------+ +-----------------------+ +-----------------------+
|      AuthServer       | |   SendMessageServer   | | ReceiveMessageServer  |  (Business Logic Layer)
|      Porta 5125       | |      Porta 5993       | |      Porta 5465       |
+-----------+-----------+ +-----------+-----------+ +-----------+-----------+
            |                        |                        |
            +------------------------+------------------------+
                                     |
                                     v  JDBC (MySQL Connector/J)
                         +-----------------------+
                         |  MySQL: db_socketdesk |  (Data Access Layer)
                         +-----------------------+
```

---

## Struttura del Progetto

```text
SocketDeskServer/
├── pom.xml                                  # Configurazione Maven e dipendenze JDBC
├── server.conf                              # File di configurazione esterno (host, porte e DB)
├── db_socketdesk.sql                        # Script SQL per la creazione del database
└── src/main/java/it/socketdesk/server/
    ├── config/
    │   └── ConfigManager.java               # Lettura e gestione parametri da server.conf
    ├── console/
    │   └── ConsoleManager.java              # Console interattiva CMD e logging eventi TCP
    ├── protocol/
    │   ├── XmlServerProtocol.java           # Parsing/serializzazione XML DOM e adattamento BLL
    │   └── ProtocolUtils.java               # Codifica interna dei campi per lo strato BLL
    ├── dal/                                 # Data Access Layer
    │   ├── DatabaseConnection.java
    │   ├── UtenteDAO.java
    │   └── MessaggioDAO.java
    ├── bll/                                 # Business Logic Layer
    │   ├── AuthService.java
    │   ├── SendService.java
    │   └── ReceiveService.java
    └── microservices/                       # Microservizi TCP Multithreading
        ├── AuthServer.java
        ├── SendMessageServer.java
        ├── ReceiveMessageServer.java
        └── AllServicesLauncher.java         # Avvio unificato del cluster di microservizi
```

---

## Requisiti e Installazione

### Prerequisiti
* **Java Development Kit (JDK):** versione 11 o superiore.
* **Apache Maven:** per la risoluzione automatica della dipendenza `mysql-connector-j`.
* **MySQL / MariaDB:** attivo localmente (es. tramite XAMPP, WAMP o servizio nativo).

### Passaggi di avvio
1. **Clona la repository:**
   ```bash
   git clone https://github.com/<tuo-username>/SocketDesk.git
   cd SocketDesk
   ```
2. **Importa il database:**
   Importa il file `db_socketdesk.sql` nel tuo server MySQL (tramite phpMyAdmin o CLI `mysql -u root < db_socketdesk.sql`).
3. **Configura il server:**
   Verifica i parametri nel file `server.conf` nella root del progetto (accanto a `pom.xml`).
4. **Compila ed esegui il server:**
   * **Da IDE (NetBeans / IntelliJ / Eclipse):** esegui *Clean and Build* e avvia `AllServicesLauncher.java` (oppure avvia singolarmente `AuthServer`, `SendMessageServer` e `ReceiveMessageServer` su processi distinti).
   * **Da terminale Maven:**
     ```bash
     mvn clean compile exec:java -Dexec.mainClass="it.socketdesk.server.microservices.AllServicesLauncher"
     ```

---

## Configurazione (`server.conf`)

Il file `server.conf` deve risiedere nella cartella principale del progetto. Se assente, viene rigenerato automaticamente al primo avvio.

```properties
# Configurazione Database MySQL
db.host=127.0.0.1
db.port=3306
db.name=db_socketdesk
db.user=root
db.password=

# Configurazione Rete e Porte TCP Microservizi
service.auth.port=5125
service.send.host=0.0.0.0
service.send.port=5993
service.receive.host=0.0.0.0
service.receive.port=5465

# Gestione Multithreading
server.max_threads=50
```

---

## Console di Gestione Server (CLI)

All'avvio, il server espone una console interattiva (`admin@socketdesk>`) che registra in tempo reale connessioni, disconnessioni, tentativi di login, registrazioni e invii di messaggi.

| Comando | Descrizione |
| :--- | :--- |
| `help` | Mostra l'elenco dei comandi amministrativi disponibili. |
| `status` | Verifica la connessione al database MySQL e mostra il numero di client TCP attivi. |
| `config` | Stampa tutti i parametri attualmente caricati da `server.conf` (oscurando la password DB). |
| `reload` | Ricarica dinamicamente i parametri da `server.conf` senza riavviare i socket. |
| `exit` | Chiude in sicurezza tutti i `ServerSocket`, termina i thread pool e arresta il server. |

---

## Protocollo di Comunicazione XML su TCP

Tutti i microservizi comunicano tramite documenti **XML (UTF-8)** scambiati su socket TCP (`XmlServerProtocol` lato server, `XmlProtocol` lato client):
* **Framing:** Ogni richiesta e risposta viene serializzata su una singola riga TCP; eventuali ritorni a capo nel corpo dei messaggi vengono codificati come entità XML `&#10;` e ricostruiti automaticamente dal parser DOM.
* **Sicurezza Password:** Nei comandi `LOGIN` e `REGISTER`, il tag `<password>` trasporta l'**hash esadecimale SHA-256** (64 caratteri) calcolato lato client, evitando la trasmissione e l'archiviazione di password in chiaro.
* **Allegati Binari:** Nei comandi `SEND`, `FETCH` e `FETCH_SENT`, gli eventuali file allegati viaggiano codificati in **Base64** all'interno del tag `<allegato nome="...">`.

### 1. Microservizio Autenticazione (`AuthServer` — Porta `5125`)

* **Login utente (`LOGIN`):**
  * **Richiesta:**
    ```xml
    <request command="LOGIN"><email>mario.rossi@azienda.it</email><password>5e884898da280471...</password></request>
    ```
  * **Risposta OK:**
    ```xml
    <response status="OK"><user id="1"><nome>Mario</nome><cognome>Rossi</cognome><reparto>IT</reparto></user></response>
    ```
  * **Risposta Errore:**
    ```xml
    <response status="ERR"><error>Credenziali non valide</error></response>
    ```

* **Registrazione nuovo utente (`REGISTER`):**
  * **Richiesta:**
    ```xml
    <request command="REGISTER"><nome>Mario</nome><cognome>Rossi</cognome><email>mario.rossi@azienda.it</email><password>5e884898da280471...</password><reparto>IT</reparto></request>
    ```
  * **Risposta OK:**
    ```xml
    <response status="OK"><message>Registrazione completata</message></response>
    ```

* **Elenco utenti attivi / Rubrica (`GET_UTENTI`):**
  * **Richiesta:**
    ```xml
    <request command="GET_UTENTI"/>
    ```
  * **Risposta OK:**
    ```xml
    <response status="OK"><users><user id="1"><nomeCompleto>Mario Rossi</nomeCompleto><email>mario.rossi@azienda.it</email><reparto>IT</reparto></user></users></response>
    ```

### 2. Microservizio Invio Messaggi (`SendMessageServer` — Porta `5993`)

* **Invio nuovo messaggio (`SEND` — supporta destinatari multipli separati da virgola e allegati Base64):**
  * **Richiesta:**
    ```xml
    <request command="SEND"><senderId>1</senderId><destinatari>anna.verdi@azienda.it, luca.bianchi@azienda.it</destinatari><oggetto>Report mensile</oggetto><corpo>In allegato il documento aggiornato.</corpo><allegato nome="report.pdf">JVBERi0xLjQKJ...</allegato></request>
    ```
  * **Risposta OK:**
    ```xml
    <response status="OK"><message>Messaggio inviato correttamente</message></response>
    ```
  * **Risposta Errore:**
    ```xml
    <response status="ERR"><error>Destinatario inesistente</error></response>
    ```

### 3. Microservizio Ricezione Messaggi (`ReceiveMessageServer` — Porta `5465`)

* **Scaricamento posta in arrivo (`FETCH`) o inviata (`FETCH_SENT`):**
  * **Richiesta:**
    ```xml
    <request command="FETCH"><userId>1</userId></request>
    ```
    *(Per la posta inviata si utilizza `command="FETCH_SENT"`).*
  * **Risposta OK:**
    ```xml
    <response status="OK"><messages><message id="10"><mittenteNome>Anna Verdi</mittenteNome><mittenteEmail>anna.verdi@azienda.it</mittenteEmail><destinatari>mario.rossi@azienda.it</destinatari><oggetto>Report mensile</oggetto><corpo>In allegato il documento aggiornato.</corpo><dataOra>2026-12-13 18:30:00</dataOra><letto>0</letto><allegato nome="report.pdf">JVBERi0xLjQKJ...</allegato></message></messages></response>
    ```

* **Conferma lettura messaggio (`MARK_READ`):**
  * **Richiesta:**
    ```xml
    <request command="MARK_READ"><idMessaggio>10</idMessaggio><userId>1</userId></request>
    ```
  * **Risposta OK:**
    ```xml
    <response status="OK"><message>Messaggio segnato come letto</message></response>
    ```

* **Eliminazione messaggio dalla casella (`DELETE`):**
  * **Richiesta:**
    ```xml
    <request command="DELETE"><idMessaggio>10</idMessaggio><userId>1</userId></request>
    ```
  * **Risposta OK:**
    ```xml
    <response status="OK"><message>Messaggio eliminato</message></response>
    ```

### 4. Chiusura Sessione (Tutti i servizi)
* **Richiesta:**
  ```xml
  <request command="QUIT"/>
  ```

---

## Schema Database (`db_socketdesk`)

Il database relazionale è composto da tre tabelle principali con vincoli di integrità referenziale (`InnoDB`):

* **`utenti`**: `ID_Utente` (PK), `Nome`, `Cognome`, `Email_Aziendale` (UNIQUE), `Password` (hash SHA-256), `Reparto`, `Attivo`.
* **`messaggi`**: `ID_Messaggio` (PK), `ID_Mittente` (FK $\rightarrow$ `utenti.ID_Utente`), `Oggetto`, `Corpo`, `Data_Ora_Invio`, `Nome_Allegato`, `Dati_Allegato`.
* **`destinatari_messaggi`**: `ID_Messaggio` (PK, FK $\rightarrow$ `messaggi.ID_Messaggio`), `ID_Destinatario` (PK, FK $\rightarrow$ `utenti.ID_Utente`), `Letto`, `Data_Ora_Lettura`.
