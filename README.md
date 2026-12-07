# SocketDesk — Sistema Distribuido di Messaggistica Aziendale

**SocketDesk** è un'applicazione distribuita in **Java** che simula un sistema di scambio di messaggi interno per la comunicazione tra i membri di un'azienda. Il progetto implementa un'architettura **client-server a tre livelli (3-Tier)** basata su **microservizi indipendenti** comunicanti tramite **Socket TCP multithreading** e persistenti su database relazionale **MySQL**.

---

## Indice
- [Architettura del Sistema](#architettura-del-sistema)
- [Struttura del Progetto](#struttura-del-progetto)
- [Requisiti e Installazione](#requisiti-e-installazione)
- [Configurazione (`server.conf`)](#configurazione-serverconf)
- [Console di Gestione Server (CLI)](#console-di-gestione-server-cli)
- [Protocollo di Comunicazione TCP](#protocollo-di-comunicazione-tcp)
- [Schema Database (`db_socketdesk`)](#schema-database-db_socketdesk)

---

## Architettura del Sistema

L'applicazione separa nettamente le responsabilità su tre livelli logici:

1. **Presentation Layer (Client Desktop Java):** Interfaccia grafica per login, consultazione della posta in arrivo e composizione/invio messaggi. Comunica esclusivamente tramite socket TCP con i rispettivi microservizi.
2. **Business Logic Layer (Microservizi Java):** Tre server TCP indipendenti e multithreading (`ExecutorService` a pool fisso), ciascuno dedicato a una singola responsabilità aziendale:
   - **`AuthServer` (Porta `5125`):** Autenticazione utenti aziendali e recupero della rubrica colleghi attivi.
   - **`SendMessageServer` (Porta `5993`):** Validazione e inoltro di nuovi messaggi a uno o più destinatari.
   - **`ReceiveMessageServer` (Porta `5465`):** Recupero dei messaggi ricevuti e aggiornamento dello stato di lettura.
3. **Data Access Layer (MySQL / JDBC):** Gestione transazionale dei dati su DBMS relazionale tramite pattern DAO (`UtenteDAO`, `MessaggioDAO`).

```text
+-----------------------+
|   Client Desktop GUI  |  (Presentation Layer)
+-----------+-----------+
            |
            |  Socket TCP (UTF-8)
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
├── server.conf                              # File di configurazione esterno (porte e DB)
├── db_socketdesk.sql                        # Script SQL per la creazione del database
└── src/main/java/it/socketdesk/server/
    ├── config/
    │   └── ConfigManager.java               # Lettura e gestione parametri da server.conf
    ├── console/
    │   └── ConsoleManager.java              # Console interattiva CMD e logging eventi TCP
    ├── protocol/
    │   └── ProtocolUtils.java               # Escape/unescape caratteri speciali su socket
    ├── dal/                                 # Data Access Layer
    │   ├── DatabaseConnection.java
    │   ├── UtenteDAO.java
    │   └── MessaggioDAO.java
    ├── bll/                                 # Business Logic Layer
    │   ├── AuthService.java
    │   ├── InvioService.java
    │   └── RicezioneService.java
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

# Porte TCP Microservizi
service.auth.port=5125
service.send.port=5993
service.receive.port=5465

# Gestione Multithreading
server.max_threads=50
```

---

## Console di Gestione Server (CLI)

All'avvio, il server espone una console interattiva (`admin@socketdesk>`) che registra in tempo reale connessioni, disconnessioni, tentativi di login e invii di messaggi.

| Comando | Descrizione |
| :--- | :--- |
| `help` | Mostra l'elenco dei comandi amministrativi disponibili. |
| `status` | Verifica la connessione al database MySQL e mostra il numero di client TCP attivi. |
| `config` | Stampa tutti i parametri attualmente caricati da `server.conf` (oscurando la password DB). |
| `reload` | Ricarica dinamicamente i parametri da `server.conf` senza riavviare i socket. |
| `exit` | Chiude in sicurezza tutti i `ServerSocket`, termina i thread pool e arresta il server. |

---

## Protocollo di Comunicazione TCP

Tutti i microservizi comunicano tramite stringhe testuali codificate in **UTF-8**, terminate dal carattere di nuova riga (`\n`) e con campi separati dal carattere pipe (`|`).

> **Nota sull'encoding:** Prima dell'invio su socket, i campi testuali liberi (oggetto, corpo, password) devono essere codificati tramite `ProtocolUtils.encode()` (`\` $\rightarrow$ `\\`, `|` $\rightarrow$ `\p`, `;` $\rightarrow$ `\s`, `\n` $\rightarrow$ `\n`) e decodificati lato ricezione con `ProtocolUtils.decode()`.

### 1. Microservizio Autenticazione (`AuthServer` — Porta `5125`)
* **Login utente:**
  * **Richiesta:** `LOGIN|<Email_Aziendale>|<Password>`
  * **Risposta OK:** `OK|<ID_Utente>|<Nome>|<Cognome>|<Reparto>`
  * **Risposta Errore:** `ERR|<Messaggio_Errore>`
* **Elenco utenti attivi (Rubrica):**
  * **Richiesta:** `GET_UTENTI`
  * **Risposta OK:** `OK|<Conteggio>|<ID_Utente>;<Nome_Cognome>;<Email_Aziendale>;<Reparto>|...`

### 2. Microservizio Invio Messaggi (`SendMessageServer` — Porta `5993`)
* **Invio nuovo messaggio (supporta destinatari multipli separati da virgola):**
  * **Richiesta:** `SEND|<ID_Mittente>|<email1,email2,...>|<Oggetto_Encoded>|<Corpo_Encoded>`
  * **Risposta OK:** `OK|<ID_Messaggio>|Messaggio inviato correttamente`
  * **Risposta Errore:** `ERR|<Messaggio_Errore>`

### 3. Microservizio Ricezione Messaggi (`ReceiveMessageServer` — Porta `5465`)
* **Scaricamento posta in arrivo:**
  * **Richiesta:** `FETCH|<ID_Utente>`
  * **Risposta OK:** `OK|<Conteggio>|<ID_Msg>;<Mittente_Nome>;<Mittente_Email>;<Oggetto>;<Corpo>;<Data_Ora_Invio>;<Letto_0_o_1>|...`
* **Conferma lettura messaggio:**
  * **Richiesta:** `MARK_READ|<ID_Messaggio>|<ID_Utente>`
  * **Risposta OK:** `OK|Messaggio segnato come letto`

### 4. Chiusura Sessione (Tutti i servizi)
* **Richiesta:** `QUIT` (chiude ordinatamente la connessione lato server).

---

## Schema Database (`db_socketdesk`)

Il database relazionale è composto da tre tabelle principali con vincoli di integrità referenziale (`InnoDB`):

* **`utenti`**: `ID_Utente` (PK), `Nome`, `Cognome`, `Email_Aziendale` (UNIQUE), `Password`, `Reparto`, `Attivo`.
* **`messaggi`**: `ID_Messaggio` (PK), `ID_Mittente` (FK $\rightarrow$ `utenti.ID_Utente`), `Oggetto`, `Corpo`, `Data_Ora_Invio`.
* **`destinatari_messaggi`**: `ID_Messaggio` (PK, FK $\rightarrow$ `messaggi.ID_Messaggio`), `ID_Destinatario` (PK, FK $\rightarrow$ `utenti.ID_Utente`), `Letto`, `Data_Ora_Lettura`.
