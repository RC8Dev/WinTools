# WinTools — RiccardoTool Modern V3.2

Utility grafica (PowerShell + WPF) pensata per il setup post-formattazione, l'installazione rapida di software e la manutenzione di PC Windows 10/11.

## Funzionalità principali (V3.2)
- **Barra Info Sistema in alto**: visualizza subito Hostname, versione Windows, CPU, RAM, spazio libero su `C:` e IP locale (con pulsante di aggiornamento rapido).
- **Profilo "Setup Nuovo PC" (1-Click)**: esegue in sequenza asincrona l'installazione del preset Lite (con **rilevamento automatico GPU NVIDIA e CPU AMD Ryzen** per includere i rispettivi driver e fallback automatico Choco ↔ Winget), Info OEM, **Privacy & No Ads**, barra Windows 11 a sinistra, icona *Questo PC*, menu contestuale classico Windows 11, estensioni/file nascosti, piano energetico Prestazioni Elevate e **disattivazione BitLocker** (se attivo).
- **Doppio motore pacchetti (`Chocolatey` + `Winget`)**: `Chocolatey` impostato come motore predefinito (con installazione automatica su richiesta se non presente) e `Winget` selezionabile dal menu a tendina.
- **Catalogo esterno (`packages.json`)**: nomi leggibili, categorie, preset (`Tutti`, `Lite`) e ID `winget`/`choco` modificabili senza toccare lo script.
- **Ricerca, filtri, installazione al volo e stato installazione**: barra di ricerca live, filtro per categoria, scansione dei pacchetti già presenti sul PC con badge `[Installato]` e casella **Installa al volo** per cercare qualsiasi app su Chocolatey/Winget, scegliere il pacchetto esatto dai risultati e installarlo subito.
- **Esecuzione asincrona con Console Output integrata**: installazioni, disinstallazioni, aggiornamenti massivi (`Aggiorna Tutti`) e `Scan & Repair` (CHKDSK + DISM + SFC) girano in background senza bloccare l'interfaccia, con log live e pulsante **Annulla**.
- **Utility di sistema native PowerShell (anche offline)**:
  - **Prestazioni & Pulizia**: Pulizia avanzata (`cleanmgr` + Temp senza toccare `Download`), Max Prestazioni (con fallback Modern Standby), No App Background, **Debloat App UWP (Safe)** e **Privacy & No Ads**.
  - **Diagnostica & Riparazione**: **Scan & Repair** (CHKDSK + DISM + SFC live), **Report Batteria** (HTML nel browser), **Salute Dischi / SMART**, **Reset Rete** completo (DNS/IP/Winsock/TCP-IP) ed **Esporta Scheda PC** (report HTML stampabile sul Desktop).
  - Piano energetico Prestazioni Elevate (con gestione fallback Modern Standby).
  - **Interfaccia & Personalizzazione**: icona *Questo PC*, barra Windows 11 a sinistra, menu contestuale classico Windows 11 (compatibile anche 25H2/26H2), mostra estensioni/file nascosti e info OEM Elettronet.
  - **DNS Panel moderno integrato**: cambio DNS con 1 click (Google, Cloudflare, Anti-Malware, Blocco 18+, AdGuard No Ads, Quad9, DNS personalizzati, ripristino DHCP, Flush DNS e selezione scheda di rete) senza più dipendere da `DnsPanel.exe`.

## Avvio rapido

### Da PowerShell (remoto — sempre ultima versione senza cache)
```powershell
irm "https://raw.githubusercontent.com/RC8Dev/WinTools/main/RiccardoTool.ps1?$(Get-Random)" | iex
```

### Da cartella locale
Apri PowerShell nella cartella del repository ed esegui:
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\RiccardoTool.ps1
```
Lo script richiede automaticamente i privilegi di amministratore se non avviato come Admin.

## Personalizzazione pacchetti
Modifica [packages.json](packages.json) per aggiungere, rimuovere o riorganizzare i software e i preset:
```json
{
  "id": "googlechrome",
  "name": "Google Chrome",
  "category": "Internet & Mail",
  "winget": "Google.Chrome",
  "choco": "googlechrome"
}
```
Se un pacchetto non ha un ID `winget`, imposta `"winget": null` e il tool userà automaticamente Chocolatey.

## Struttura del repository
- `RiccardoTool.ps1` — Applicazione principale WPF (V3.0).
- `packages.json` — Catalogo pacchetti e preset.
- `_Ricona_.ico`, `SfondoElettronet.png`, `DnsPanel.exe` — Asset e utility di supporto.
- `W11BarraSinistra.bat`, `SfondoElettronet.bat`, `ElettronetInfo.reg` — Script legacy mantenuti per retrocompatibilità (ora integrati nativamente in `RiccardoTool.ps1`).
