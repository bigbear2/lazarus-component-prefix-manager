# Lazarus Component Prefix Manager

A small patch for the Lazarus IDE (tested on Lazarus 4.8, Windows) that extends
the **component rename dialog** (the one that appears when you press **F2** on a
component in the form designer) with **per-component-class name prefix
management**.

When you rename a component, the dialog can now automatically propose and apply
a stored prefix for that component class (e.g. `btn` for `TButton`, `edt` for
`TEdit`, `lbl` for `TLabel`), so that generated component names follow a
consistent naming convention.

![Preview](https://raw.githubusercontent.com/bigbear2/lazarus-component-prefix-manager/refs/heads/main/preview.jpg)

---

## What it does

The original `TAskCompNameDialog` only lets you edit the component `Name` and
its text property (`Caption` / `Text` / `Lines` / `Items` / `SQL` / `Script`).

This modification adds:

1. **Automatic prefix application** – when the dialog opens for a component,
   if a prefix is stored for its class, the prefix is prepended to the current
   name (unless it is already there, case-insensitive).
2. **Prefix button** – a new **Prefix** button in the button panel opens an
   input box where you can set/change the prefix for the current component
   class. The new prefix is applied immediately to the name field.
3. **Smart selection on focus** – when the name edit receives focus, the
   prefix part is kept unselected while the rest of the name is selected, so
   typing replaces only the suffix.
4. **Persistent storage** – prefixes are saved to a plain text file in the
   Lazarus primary config directory:

   ```
   <Lazarus config dir>/ComponentsPrefix.txt
   ```

   The file uses `ClassName=Prefix` lines (e.g. `TButton=btn`), so it can be
   edited by hand if needed.
5. **Robust error handling** – a missing, unreadable or corrupted prefix file
   never blocks the dialog; it simply starts with an empty prefix list. A
   non-writable file does not block the UI either.

---

## How it works

### Files changed

| File | Change |
|------|--------|
| `askcompnamedlg.pas` | Added prefix logic, new methods, new event handlers |
| `askcompnamedlg.lfm` | Added `PrefixButton` inside `ButtonPanel1`, `OnDestroy`, `OnEnter` handlers |

### New members in `TAskCompNameDialog`

- `FPrefixFileName: string` – full path of `ComponentsPrefix.txt`
- `FListPrefix: TStringList` – in-memory prefix map (`ClassName=Prefix`)
- `GetPrefixComponent: string` – returns the stored prefix for `FNewComponent.ClassName`
- `AskPrefixComponent(const AClassName, ADefault: string): string` – shows an
  input dialog, validates non-empty input, saves the new prefix to disk and
  returns it
- `NameEditEnter` – selects only the suffix (after the prefix) when the name
  edit gets focus
- `PrefixButtonClick` – replaces the old prefix with the new one, keeping the
  suffix intact
- `FormDestroy` – frees `FListPrefix`

### Helper function

`StartsWithPrefix(const AName, APrefix: string): Boolean` – case-insensitive
prefix check used to avoid duplicating the prefix and to strip the old one
correctly.

### Flow when the dialog opens

1. `FormCreate` loads `ComponentsPrefix.txt` (if it exists) into `FListPrefix`.
2. `SetNewComponent` reads the current component name; if a prefix is stored
   for its class and the name does not already start with it, the prefix is
   prepended.
3. `NameEditChange` validates the name as before and enables/disables the OK
   button.

### Flow when the user clicks **Prefix**

1. `GetPrefixComponent` returns the current prefix (or empty).
2. `AskPrefixComponent` asks for a new prefix with `InputQuery`, rejecting
   empty values.
3. The new prefix is saved to `ComponentsPrefix.txt`.
4. `PrefixButtonClick` removes the old prefix (if present) from the name and
   prepends the new one, then re-validates.

---

## Installation (Lazarus 4.8, Windows)

1. Locate the Lazarus source tree (e.g. `C:\lazarus`).
2. Replace the original files in the IDE source tree:
   - `designer\askcompnamedlg.pas`
   - `designer\askcompnamedlg.lfm`
3. Rebuild the IDE (e.g. **Tools → Configure Build Lazarus**, or
   `make` / `lazbuild` as appropriate for your setup).
4. Restart Lazarus.

> **Note:** rebuilding the IDE is required because the dialog is part of the
> IDE itself, not a design-time package.

---

## Usage example

1. Drop a `TButton` on a form. Its name is e.g. `Button1`.
2. Press **F2** on the component.
3. The first time, click **Prefix**, enter `btn`, confirm.
4. The name becomes `btnButton1` (or `btn1` depending on the current name).
5. Next time you rename another `TButton`, the prefix `btn` is proposed
   automatically.
6. The prefix is remembered across Lazarus sessions via
   `ComponentsPrefix.txt`.

---

## Notes and limitations

- The prefix file is stored in the **primary config path**
  (`GetPrimaryConfigPath`), which is user-specific.
- Prefix matching and stripping are **case-insensitive**
  (`SysUtils.CompareText`).
- The feature only affects the rename dialog; it does not change component
  creation or the Object Inspector.
- Changing the prefix for a class affects all future renames of that class;
  existing component names are not modified automatically.

---

## License

The original files are part of the Lazarus IDE and are distributed under the
**GNU General Public License v2 or later** (see the header in
`askcompnamedlg.pas`). This modification inherits the same license.

---

# Lazarus Component Prefix Manager (Italiano)

Una piccola patch per l'IDE di Lazarus (testata su Lazarus 4.8, Windows) che
estende la **maschera di rinomina del componente** (quella che compare premendo
**F2** su un componente nel form designer) con la **gestione dei prefissi per
classe di componente**.

Quando rinomini un componente, la maschera può ora proporre e applicare
automaticamente un prefisso memorizzato per quella classe di componente (es.
`btn` per `TButton`, `edt` per `TEdit`, `lbl` per `TLabel`), in modo che i nomi
generati seguano una convenzione di denominazione coerente.

![Preview](https://raw.githubusercontent.com/bigbear2/lazarus-component-prefix-manager/refs/heads/main/preview.jpg)

---

## Cosa fa

La `TAskCompNameDialog` originale permette solo di modificare il `Name` del
componente e la sua proprietà di testo (`Caption` / `Text` / `Lines` / `Items` /
`SQL` / `Script`).

Questa modifica aggiunge:

1. **Applicazione automatica del prefisso** – all'apertura della maschera, se
   esiste un prefisso memorizzato per la classe del componente, viene
   anteposto al nome corrente (a meno che non sia già presente, confronto
   case-insensitive).
2. **Pulsante Prefix** – un nuovo pulsante **Prefix** nel pannello dei bottoni
   apre una finestra di input dove puoi impostare/cambiare il prefisso per la
   classe del componente corrente. Il nuovo prefisso viene applicato subito al
   campo nome.
3. **Selezione intelligente al focus** – quando l'edit del nome riceve il
   focus, la parte del prefisso resta non selezionata mentre il resto del nome
   viene selezionato, così digitando si sostituisce solo il suffisso.
4. **Salvataggio persistente** – i prefissi sono salvati in un file di testo
   nella directory di configurazione primaria di Lazarus:

   ```
   <dir configurazione Lazarus>/ComponentsPrefix.txt
   ```

   Il file usa righe `ClassName=Prefisso` (es. `TButton=btn`), quindi può
   essere modificato a mano se necessario.
5. **Gestione errori robusta** – un file dei prefissi mancante, illeggibile o
   corrotto non blocca mai la maschera: si riparte semplicemente da una lista
   vuota. Anche un file non scrivibile non blocca la UI.

---

## Come funziona

### File modificati

| File | Modifica |
|------|----------|
| `askcompnamedlg.pas` | Aggiunta logica prefissi, nuovi metodi, nuovi event handler |
| `askcompnamedlg.lfm` | Aggiunto `PrefixButton` dentro `ButtonPanel1`, handler `OnDestroy`, `OnEnter` |

### Nuovi membri in `TAskCompNameDialog`

- `FPrefixFileName: string` – percorso completo di `ComponentsPrefix.txt`
- `FListPrefix: TStringList` – mappa prefissi in memoria (`ClassName=Prefisso`)
- `GetPrefixComponent: string` – restituisce il prefisso memorizzato per
  `FNewComponent.ClassName`
- `AskPrefixComponent(const AClassName, ADefault: string): string` – mostra una
  finestra di input, valida che non sia vuoto, salva il nuovo prefisso su disco
  e lo restituisce
- `NameEditEnter` – seleziona solo il suffisso (dopo il prefisso) quando
  l'edit del nome riceve il focus
- `PrefixButtonClick` – sostituisce il vecchio prefisso con il nuovo,
  mantenendo intatto il suffisso
- `FormDestroy` – libera `FListPrefix`

### Funzione di supporto

`StartsWithPrefix(const AName, APrefix: string): Boolean` – controllo
case-insensitive del prefisso, usato per evitare di duplicarlo e per rimuovere
correttamente quello vecchio.

### Flusso all'apertura della maschera

1. `FormCreate` carica `ComponentsPrefix.txt` (se esiste) in `FListPrefix`.
2. `SetNewComponent` legge il nome corrente del componente; se esiste un
   prefisso memorizzato per la sua classe e il nome non inizia già con esso,
   il prefisso viene anteposto.
3. `NameEditChange` valida il nome come prima e abilita/disabilita il pulsante
   OK.

### Flusso quando l'utente clicca **Prefix**

1. `GetPrefixComponent` restituisce il prefisso corrente (o vuoto).
2. `AskPrefixComponent` chiede un nuovo prefisso con `InputQuery`,
   rifiutando i valori vuoti.
3. Il nuovo prefisso viene salvato in `ComponentsPrefix.txt`.
4. `PrefixButtonClick` rimuove il vecchio prefisso (se presente) dal nome e
   antepone quello nuovo, poi rivalida.

---

## Installazione (Lazarus 4.8, Windows)

1. Individua il sorgente di Lazarus (es. `C:\lazarus`).
2. Sostituisci i file originali nell'albero sorgente dell'IDE:
   - `designer\askcompnamedlg.pas`
   - `designer\askcompnamedlg.lfm`
3. Ricompila l'IDE (es. **Strumenti → Configura compilazione Lazarus**, oppure
   `make` / `lazbuild` secondo la tua configurazione).
4. Riavvia Lazarus.

> **Nota:** è necessario ricompilare l'IDE perché la maschera fa parte
> dell'IDE stesso, non è un package di design-time.

---

## Esempio d'uso

1. Metti un `TButton` su un form. Il suo nome è ad es. `Button1`.
2. Premi **F2** sul componente.
3. La prima volta clicca **Prefix**, inserisci `btn`, conferma.
4. Il nome diventa `btnButton1` (o `btn1` a seconda del nome corrente).
5. La volta successiva che rinomini un altro `TButton`, il prefisso `btn`
   viene proposto automaticamente.
6. Il prefisso viene ricordato tra le sessioni di Lazarus tramite
   `ComponentsPrefix.txt`.

---

## Note e limitazioni

- Il file dei prefissi è salvato nella **primary config path**
  (`GetPrimaryConfigPath`), che è specifica dell'utente.
- Il confronto e la rimozione del prefisso sono **case-insensitive**
  (`SysUtils.CompareText`).
- La funzionalità riguarda solo la maschera di rinomina; non cambia la
  creazione dei componenti né l'Object Inspector.
- Cambiare il prefisso di una classe influisce su tutte le rinomine future di
  quella classe; i nomi dei componenti esistenti non vengono modificati
  automaticamente.

---

## Licenza

I file originali fanno parte dell'IDE di Lazarus e sono distribuiti sotto
**GNU General Public License v2 o successiva** (vedi l'intestazione in
`askcompnamedlg.pas`). Questa modifica eredita la stessa licenza.
