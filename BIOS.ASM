; ***********************************************************
; *                                                         *
; *  HRCPM12-BIOS fuer den AC1      Version vom 27.12.2026  *
; *                                                         *
; *                                                  V.145  *
; *                                                         *
; ***********************************************************
;
; Korrekturen/Fehlerbehebungen:
; - alle nicht genutzten Programmteile (HRDOS12) entfernt
; - (Turbo-)LOAD entfernt
; - BWS (Farb-)Init geaendert
; - ^G BEEP + PUNCH:=V24out + LIST:=V24out hinzugefuegt
; - keine Pruefsumme, kein Vergleichslesen der RAM-Disk (entfernt)
; - fehlerhafte Maskierung USER in WBOOT entfernt
; - Kursorblinken im Texteditor
; - Consolenkommandos Kursor-ON / Kursor-OFF
; - RAM-Disk mit 64 REC/TRK, Systemspur auf 8K reduziert
; - GIDE-Laufwerke (C:, D:, E:) auf 8MByte verkleinert
; - Formatierung RAM-Disk: letzter Sektor wurde nicht formatiert
; - ISR angepasst, damit HRCPM12 mit JKCEMU V0.9.8.3 funktioniert
; - Fehlermeldung "Bdos Err On P: Select" in WBOOT behoben
; - FDCRES auf 7 Byte vergroessert, FDC-Ergebnis ueberschrieb u.a. CTCCNT,
;   LATPU, RWBYTE und DRIVE
; - WBOOT und BLKERR loeschen PUFDTY (WBOOT auch PUFOK): alter Puffer wurde
;   nach Diskettenwechsel bzw. Lesefehler weiterverwendet
; - CONOUT: ueberzaehliges PUSH HL entfernt, Register bleiben erhalten
; - RDFORM stellt WRCCP2 auf WRITE (wiederholter Kaltstart mit Formatieren)
; - Steuerzeichen 87h: Farbe aus COLO1 statt COLOR
; - Fehler beim verzoegerten Zurueckschreiben des Puffers werden gemeldet
; - GIDE und FDC mit Zeitueberwachung, keine Endlosschleifen mehr
; - "DISC?": Motor laeuft wieder an, Abbruch mit ^C moeglich
; - WBOOT geht nach einem Laufwerksfehler auf LW A: zurueck, sonst wuerde
;   ein defektes oder fehlendes LW nach ^C immer wieder angesprochen
; - ALL02, ALL03 und ALL04 auf die noetige Groesse verkleinert, das BIOS-Image
;   endet dadurch bei 0FD7FH (vorher 0FE7FH)
; - unbenutzten Code entfernt: LOAD, Sektorumrechnung in SECTRN, Zugriff ohne
;   Blocken, Doppelschritt, 2. Seite ab Spur 80, ueberfluessige Befehle
; - LF in der untersten Zeile behaelt die Spalte bei
; - LIST gibt alle Zeichen unveraendert aus (LF wurde verschluckt)
; - EXIT schaltet die Floppymotoren aus
;
; Neu hinzugekommen:
; - EXIT loescht CCPPUFLEN (V.132)
; - WBOOT loescht CCPPUFLEN, weil in Systemspur "aktiver Befehl" (V.133)
; - Eintragen von NMI auf 066h in BOOT1 entfernt (CPM Page-Zero)
; - Tastaturpuffer auf 0xFF00h verschoben (V.134)
; - nicht benutzte RAM-Zellen am Ende auskommentiert (V.135)
; - automatische Erkennung der RAM-Disk 256k/512k/1024k/2048k (V.140)
; - Aenderungen an READ_CCP (V.142)
; - BOOT kopiert den FileCommander von 0x7000h auf 0x0100h (V.143)
; - Interrupt-Tabelle von 0xFF80 bis 0xFF8F fuer System-Funktionen (V.144)
; - Interrupt-Tabelle von 0xFF90 bis 0xFF9F fuer User-Funktionen
; - Marken sinnvoll benannt und Quelltext kommentiert (V.145)
;
; Speicheraufteilung:
;   0D000H CCP (2 KByte), 0D800H BDOS (3,5 KByte), 0E600H BIOS bis max. 0FEFFH
;   0FF00H Tastaturpuffer, 0FF80H Interrupt-Tabelle (IM 2)
;
        .CREF
        .Z80
;
        .PHASE 0E600H
;
;
OUTHL   EQU  07F1H        ;Monitor: HL hexadezimal ausgeben
RSA     EQU  01A5H        ;CPU-Register nach RSA - nicht Monitor 11 !
REGIST  EQU  05CEH        ;Registeranzeige - nicht Monitor 11 !
MV24A   EQU  0DF9H        ;MO-UP V24-Out
;
;
CUPOS   EQU  1800H        ;Monitor: Zeiger auf akt. Cursorposition im BWS
BREAK   EQU  1818H        ;NMI Sprungziel
CBWSB   EQU  181FH        ;Merkzelle fuer das Farbbyte im AC1-Monitor
;                         ;0=kein Color-BWS, sonst der eingestellte Farbwert
;
;
WARMBT  EQU  0000H        ;WBOOT der Grundseite
BDOSF   EQU  0005H        ;BDOS-Aufruf + TPA-MAX
RST38   EQU  0038H        ;CP/M-Break
;
;
IOBYTE  EQU  0003H        ;CP/M I/O-Byte (wird nur geloescht, nicht ausgewertet)
LWBYTE  EQU  0004H        ;LW (Bit0-3) + USER Nr.(Bit4-7)
;
ZEIPUF  EQU  0FF00H       ;1 + 32 Byte Puffer fuer Tastatur
;
BDOS    EQU  0D806H       ;BDOS-EinsprungAdresse
WBOOTB  EQU  0E603H       ;BIOS-Einsprung WBOOT
;
;
HPRDSK  EQU  0C000H       ;Hilfsprogramm: Format RAM-Disk
CCP     EQU  0D000H       ;Start CCP
COMLEN  EQU  CCP+07       ;CCP-Kommandopuffer-Laenge
;
RAFPRT  EQU  0E0H         ;Grundadresse der RAM-Disk
BWSPRT  EQU  0F0H         ;BWS-CPLD-(Steuer)Port
;
CFDC    EQU  40H          ;Hauptstatusregister FDC
DFDC    EQU  41H          ;Datenport FDC
FLWAIT  EQU  43H          ;IO-Adr. /WAIT Monoflop
LATCH   EQU  45H          ;IO-Adr. Latch 74LS175
SEEKZT  EQU  2000H        ;max. Anzahl der Statusabfragen beim Positionieren
;
CUZEI   EQU  0FH          ;KursorSymbol
BWSEND  EQU  0FH          ;HWT der Adresse unterhalb des BWS (1000H-1)
;
;******************************   Sprungverteiler   ******************************
;
        JP   BOOT         ;Kaltstart
        JP   WBOOT        ;Warmstart
        JP   CONST        ;Konsolenstatus: A=0FFH --> Zeichen vorhanden
        JP   CONIN        ;Konsoleneingabe --> A
        JP   CONOUT       ;Konsolenausgabe  <-- C
        JP   LIST         ;Druckerausgabe   <-- C
        JP   PUNCH        ;Stanzerausgabe   <-- C
        JP   CONIN        ;eigentlich JP READER
        JP   HOME         ;Spur 0 einstellen
        JP   SELDSK       ;LW auswaehlen  <-- C, HL = DPH-Adresse oder 0
        JP   SETTRK       ;Spur setzen    <-- BC
        JP   SETSEC       ;Sektor setzen  <-- BC
        JP   SETDMA       ;DMA-Adr. setzen <-- BC
        JP   READ         ;128-Byte-Record lesen,     A=0 --> in Ordnung
        JP   WRITE        ;128-Byte-Record schreiben, C=Schreibtyp
        JP   LISTST       ;Druckerstatus
        JP   SECTRN       ;Sektorumrechnung
;
        DEFM 'C85AC'      ;fuer PC/BC Progr.
        JP   EXIT         ;User-Kommando EXIT (0E638H, wird vom CCP benutzt)
        RET               ;frueher LOAD/DISK (0E63BH), Funktion entfernt
        DEFS 2,0          ;Platzhalter, damit die folgenden Adressen gleich bleiben
        JP   0000H        ;Reserve
;
NDISK:  DEFB 7            ;Anzahl der LW = 7
;
DPHX:   DEFW DPHY         ;Zeiger auf die Tabelle der DPH-Adressen
DPHY:   DEFW DPH0         ;DPH von LW A:
        DEFW DPH1         ;DPH von LW B:
        DEFW DPH2         ;DPH von LW C:
        DEFW DPH3         ;DPH von LW D:
        DEFW DPH4         ;DPH von LW E:
        DEFW DPH5         ;DPH von LW F:
        DEFW DPH6         ;DPH von LW G:
;
;
;Disk Parameter Header (DPH), Aufbau je Laufwerk (16 Byte):
;  XLT (0 = keine Sektorumrechnung), 3 Worte Arbeitszellen des BDOS,
;  Adresse DIR-Puffer, DPB, Pruefsummenvektor CSV, Belegungsvektor ALV
;
DPH0:   DEFW 0            ;RAM-Disk A:
        DEFW 0
        DEFW 0
        DEFW 0
        DEFW DIRBF
        DEFW DPB0
        DEFW 0            ;weil nichtwechselbares Medium
        DEFW ALL00
;
DPH1:   DEFW 0            ;Floppy B:
        DEFW 0
        DEFW 0
        DEFW 0
        DEFW DIRBF
        DEFW DPB1
        DEFW CHK01
        DEFW ALL01
;
DPH2:   DEFW 0            ;GIDE C:
        DEFW 0
        DEFW 0
        DEFW 0
        DEFW DIRBF
        DEFW DPB2
        DEFW 0            ;weil nichtwechselbares Medium
        DEFW ALL02
;
DPH3:   DEFW 0            ;GIDE D:
        DEFW 0
        DEFW 0
        DEFW 0
        DEFW DIRBF
        DEFW DPB3
        DEFW 0            ;weil nichtwechselbares Medium
        DEFW ALL03
;
DPH4:   DEFW 0            ;GIDE E:
        DEFW 0
        DEFW 0
        DEFW 0
        DEFW DIRBF
        DEFW DPB4
        DEFW 0            ;weil nichtwechselbares Medium
        DEFW ALL04
;
DPH5:   DEFW 0            ;Floppy F:
        DEFW 0
        DEFW 0
        DEFW 0
        DEFW DIRBF
        DEFW DPB5
        DEFW CHK05
        DEFW ALL05
;
DPH6:   DEFW 0            ;Floppy G:
        DEFW 0
        DEFW 0
        DEFW 0
        DEFW DIRBF
        DEFW DPB6
        DEFW CHK06
        DEFW ALL06
;
; https://hc-ddr.hucki.net/wiki/doku.php/cpm/write_a_bios/teil_1
;
;Aufbau der Diskparameter:
;  DPB-2       Adresse der R/W-Routine (wird von READ/WRITE angesprungen)
;  DPB+0..+14  Standard-DPB: SPT,BSH,BLM,EXM,DSM,DRM,AL0/AL1,CKS,OFF
;  DPB+15 ff.  BIOS-eigene Erweiterung (nur Floppy und GIDE):
;   +0FH  Shift-Faktor: 2^n Records je phys. Sektor (n > 0)
;   +10H  Maske fuer die Record-Nr. innerhalb des phys. Sektors
;   Floppy:                         GIDE:
;   +11H  Sektoren je Spur+Seite    +11H  Grundwert Drive/Head-Register
;   +12H  Gap-Laenge GPL            +12H  1. Zylinder der Partition (Wort)
;   +13H  Zylinder (nur Info)         +14H  Partitionsgroesse (nur Info)
;   +14H  Laufwerks-Nr. (US0/US1)   +16H  Zylinder HDD (nur Info)
;   +15H  Modusbyte (Bit6=MFM)      +18H  Koepfe HDD (nur Info)
;   +16H  unbenutzt                 +19H  Sektoren/Spur HDD
;   +17H  SPECIFY: SRT/HUT
;   +18H  SPECIFY: HLT/ND
;   +19H  unbenutzt
;
;RAM-Disk 256 KByte  LW A:
;
        DEFW RWRDSK       ;Routine zum Lesen/Schreiben der RAM-Disk
;
DPB0:   DEFW 64           ;64 Sectoren/Track (Rec/Trk) = 8 Kbyte/Track
        DEFB 3            ;Blockgroesse = 1 Kbyte
        DEFB 7            ;BLM
        DEFB 0            ;8-Bit Blockadressen im FCB/DIR, da weniger als 255 Bloecke
        DEFW 247          ;248 * 1 Kbyte-Bloecke  -> 256k-8k(System)=248k(CP/M) ( - 2k(DIR) -> 246k (NETTO f. Daten))
        DEFW 63           ;64 DIR - Eintraege
        DEFW 0C0H         ;2 DIR-Bloecke
        DEFW 0            ;weil nichtwechselbares Medium
        DEFW 1            ;8 Kbyte System / Track-Offset
;
;Floppy 780 KByte  LW B:
;
        DEFW RWFLO        ;Routine zum Lesen/Schreiben der Floppy-Disk
;
DPB1:   DEFW 80           ;80 Sectoren/Track
        DEFB 4            ;Blockgroesse = 2 Kbyte
        DEFB 15           ;BLM
        DEFB 0            ;EXM
        DEFW 389          ;390 * 2 Kbyte - Bloecke
        DEFW 127          ;128 DIR - Eintraege
        DEFW 0C0H         ;2 DIR-Bloecke
        DEFW 32           ;CKS: 128 DIR-Eintraege / 4
        DEFW 2            ;20 Kbyte System
;
        DEFB 3,7,5,25H    ;1024 Byte/Sektor, Maske, 5 Sektoren/Seite, GPL
        DEFB 50H,0,43H,0FFH  ;80 Zylinder, LW 0, MFM, unbenutzt
        DEFB 0E1H,33H,0FFH  ;SPECIFY-Parameter (2 Byte), unbenutzt
;
;GIDE 8 MByte  LW C:
;
        DEFW RWGIDE       ;Routine zum Lesen/Schreiben des GIDE-LW
;
DPB2:   DEFW 2048         ;2048 Records/Track = 256k/Trk
        DEFB 5            ;BSH: Blockgroesse = 4 Kbyte
        DEFB 31           ;4k Bloecke
        DEFB 1            ;16-Bit Blockadressen im FCB/DIR
        DEFW 1983         ;1984 * 4k-Bloecke = 7936k
        DEFW 2047         ;2048 DIR-Eintraege
        DEFW 0FFFFH       ;16 DIR-Bloecke = 64 k
        DEFW 0            ;weil nichtwechselbares Medium
        DEFW 1            ;1 Trk = 256k System
;
        DEFB 2,3,0A0H     ;512 Byte/Sektor, Maske, Grundwert Drive/Head (Master, CHS)
        DEFW 000AH        ;10 = 1. Zylinder-Nr. phys. LW, wo BDOS-LW beginnt
        DEFW 0040H        ;64 Zyl. = 16 MB, nur Info (wird nicht ausgewertet)
        DEFW 03D8H        ;984 Zylinder HDD, nur Info
        DEFB 10H          ;16 Koepfe HDD, nur Info
        DEFB 20H          ;32 Sektoren/Spur HDD
;
;GIDE 8 MByte  LW D:
;
        DEFW RWGIDE       ;Routine zum Lesen/Schreiben des GIDE-LW
;
DPB3:   DEFW 2048         ;2048 Records/Track = 256k/Trk
        DEFB 6            ;BSH: Blockgroesse = 8 Kbyte
        DEFB 63           ;8k Bloecke
        DEFB 3            ;16Bit Blockadressen im FCB/DIR
        DEFW 1023         ;1024 * 8k-Bloecke = 8192k = 8M
        DEFW 4095         ;4096 DIR-Eintraege
        DEFW 0FFFFH       ;16 DIR-Bloecke
        DEFW 0            ;weil nichtwechselbares Medium
        DEFW 0            ;kein System-Track
;
        DEFB 2,3,0A0H     ;512 Byte/Sektor, Maske, Grundwert Drive/Head (Master, CHS)
        DEFW 0096H        ;150 = 1. Zylinder-Nr. phys. LW, wo BDOS-LW beginnt
        DEFW 0040H        ;64 Zyl. = 16 MB, nur Info (wird nicht ausgewertet)
        DEFW 03D8H        ;984 Zylinder HDD, nur Info
        DEFB 10H          ;16 Koepfe HDD, nur Info
        DEFB 20H          ;32 Sektoren/Spur HDD
;
;GIDE 8 MByte  LW E:
;
        DEFW RWGIDE       ;Routine zum Lesen/Schreiben des GIDE-LW
;
DPB4:   DEFW 2048         ;2048 Records/Track = 256k/Trk
        DEFB 6            ;BSH: Blockgroesse = 8 Kbyte
        DEFB 63           ;8k Bloecke
        DEFB 3            ;16Bit Blockadressen im FCB/DIR
        DEFW 1023         ;1024 * 8k-Bloecke = 8192k = 8M
        DEFW 4095         ;4096 DIR-Eintraege
        DEFW 0FFFFH       ;16 DIR-Bloecke
        DEFW 0            ;weil nichtwechselbares Medium
        DEFW 0            ;kein System-Track
;
        DEFB 2,3,0A0H     ;512 Byte/Sektor, Maske, Grundwert Drive/Head (Master, CHS)
        DEFW 012CH        ;300 = 1. Zylinder-Nr. phys. LW, wo BDOS-LW beginnt
        DEFW 0040H        ;64 Zyl. = 16 MB, nur Info (wird nicht ausgewertet)
        DEFW 03D8H        ;984 Zylinder HDD, nur Info
        DEFB 10H          ;16 Koepfe HDD, nur Info
        DEFB 20H          ;32 Sektoren/Spur HDD
;
;Floppy 640 KByte  LW F:
;
        DEFW RWFLO        ;Routine zum Lesen/Schreiben der Floppy-Disk
;
DPB5:   DEFW 64           ;64 Sectoren/Track
        DEFB 4            ;Blockgroesse = 2 Kbyte
        DEFB 15           ;BLM
        DEFB 0            ;EXM
        DEFW 319          ;320 * 2 Kbyte - Bloecke
        DEFW 127          ;128 DIR - Eintraege
        DEFW 0C0H         ;2 DIR-Bloecke
        DEFW 32           ;CKS: 128 DIR-Eintraege / 4
        DEFW 0            ;kein System-Track
;
        DEFB 1,1,10H,14H  ;256 Byte/Sektor, Maske, 16 Sektoren/Seite, GPL
        DEFB 50H,0,43H,0FFH  ;80 Zylinder, LW 0, MFM, unbenutzt
        DEFB 0E1H,33H,0FFH  ;SPECIFY-Parameter (2 Byte), unbenutzt
;
;Floppy 800 KByte  LW G:
;
        DEFW RWFLO        ;Routine zum Lesen/Schreiben der Floppy-Disk
;
DPB6:   DEFW 80           ;80 Sectoren/Track
        DEFB 4            ;Blockgroesse = 2 Kbyte
        DEFB 15           ;BLM
        DEFB 0            ;EXM
        DEFW 399          ;400 * 2 Kbyte - Bloecke
        DEFW 127          ;128 DIR - Eintraege
        DEFW 0C0H         ;2 DIR-Bloecke
        DEFW 32           ;CKS: 128 DIR-Eintraege / 4
        DEFW 0            ;kein System-Track
;
        DEFB 3,7,5,25H    ;1024 Byte/Sektor, Maske, 5 Sektoren/Seite, GPL
        DEFB 50H,1,43H,0FFH  ;80 Zylinder, LW 1, MFM, unbenutzt
        DEFB 0E1H,33H,0FFH  ;SPECIFY-Parameter (2 Byte), unbenutzt
;
;Alternative DPBs fuer LW A: - BOOT kopiert den passenden nach DPB0
;
;RAM-Disk 512 KByte  LW A:
DP512:  DEFW 64           ;64 Sectoren/Track (Rec/Trk) = 8 Kbyte/Track
        DEFB 4            ;Blockgroesse = 2 Kbyte
        DEFB 15           ;BLM
        DEFB 1            ;EXM=1: 8-Bit Blockadressen im FCB/DIR, da weniger als 256 Bloecke
        DEFW 251          ;252 * 2 Kbyte-Bloecke  -> 512k-8k(System)=504k(CP/M) ( - 2k(DIR) -> 502k (NETTO f. Daten))
        DEFW 63           ;64 DIR - Eintraege
        DEFW 080H         ;1 DIR-Block
        DEFW 0            ;weil nichtwechselbares Medium
        DEFW 1            ;8 Kbyte System / Track-Offset
;
;RAM-Disk 1024 KByte  LW A:
DP1024: DEFW 64           ;64 Sectoren/Track (Rec/Trk) = 8 Kbyte/Track
        DEFB 4            ;Blockgroesse = 2 Kbyte
        DEFB 15           ;BLM
        DEFB 0            ;EXM=0: 16-Bit Blockadressen im FCB/DIR, da mehr als 255 Bloecke
        DEFW 507          ;508 * 2 Kbyte-Bloecke  -> 1024k-8k(System)=1016k(CP/M) ( - 4k(DIR) -> 1012k (NETTO f. Daten))
        DEFW 127          ;128 DIR - Eintraege -> bei 64 DIR-Eintraegen bekommt man die RAM-Disk nicht voll
        DEFW 0C0H         ;2 DIR-Bloecke
        DEFW 0            ;weil nichtwechselbares Medium
        DEFW 1            ;8 Kbyte System / Track-Offset
;
;RAM-Disk 2048 KByte  LW A:
DP2048: DEFW 64           ;64 Sectoren/Track (Rec/Trk) = 8 Kbyte/Track
        DEFB 4            ;Blockgroesse = 2 Kbyte
        DEFB 15           ;BLM
        DEFB 0            ;EXM=0: 16-Bit Blockadressen im FCB/DIR, da mehr als 255 Bloecke
        DEFW 1019         ;1020 * 2 Kbyte-Bloecke  -> 2048k-8k(System)=2040k(CP/M) ( - 8k(DIR) -> 2032k (NETTO f. Daten))
        DEFW 255          ;256 DIR - Eintraege
        DEFW 0F0H         ;4 DIR-Bloecke
        DEFW 0            ;weil nichtwechselbares Medium
        DEFW 1            ;8 Kbyte System / Track-Offset
;
TXT01:  DEFB 0CH          ;Begruessungstext, 0CH = Bildschirm loeschen
        DEFM "HRCPM AC1 V1.2 CPA "
        DEFM "11.01.89 FA-MODE "
        DEFM "vom 27.12.2026 V.145"
        DEFB 0DH,0AH,0DH,0AH
        DEFM "GIDE(80H) C0:8MB,"
        DEFM "   D0: 8MB   E0: 8MB"
        DEFB 0DH,0AH
        DEFM "FDC (45H) B0:5*1024"  ;B0 --> Floppy-Drive 0,
        DEFM " F0:16*256 G1:5*1024"  ;F0 --> Floppy-Drive 0, G1 --> Floppy-Drive 1
        DEFB 0DH,0AH,0DH,0AH
        DEFM "RFL Praeci.Port E0H"
        DEFM " A: "
        DEFB 0
TXT01A: DEFM "256k"
        DEFB 0
TXT01B: DEFM "512k"
        DEFB 0
TXT01C: DEFM "1024k"
        DEFB 0
TXT01D: DEFM "2048k"
        DEFB 0
TXT02:  DEFM " --> Format A:(J)?"
        DEFB 0
;
;******************************   BOOT   ******************************
;
;Kaltstart: Hardware initialisieren, RAM-Disk erkennen und auf Wunsch
;formatieren, danach weiter bei WBOOT1
;
BOOT:   DI
        LD   SP,CPMSTK
        XOR  A
        OUT  (MODPRT),A   ;zwingend AC1-Mode !!
        LD   (LATPU),A    ;Merkzelle FDC-Latch loeschen (Ausgabe erst durch ISRCTC)
        CALL BWSINI       ;Farb-BWS suchen und initialisieren
        IN   A,(PIOBD)    ;PIO_B-Daten
        RES  3,A          ;ACC-Zeichensatz ein (PIO1B, Bit3)
        OUT  (PIOBD),A
        LD   HL,(BREAK)   ;Sprungtabelle NMI Monitor
        LD   (OLDNMI),HL  ;sichern
        LD   HL,WBOOTB    ;CP/M-Warmstart-Einsprungadresse
        LD   (BREAK),HL   ;NMI fuehrt jetzt zum CP/M-Warmstart
        CALL CPMMOD       ;CP/M-Mode einschalten
        XOR  A
        LD   (PUFOK),A    ;Diskettenpuffer ungueltig
        LD   (IOBYTE),A
        LD   (LWBYTE),A   ;LW A:, USER 0
        LD   (ZEIPUF),A   ;Init. Tastaturpuffer
        CALL BOOT1        ;CP/M "Grundseite" INIT
;
        LD   HL,0FF00H    ;Speicherbereich von 0xFF00 bis 0xFF9F
        LD   (HL),0       ;loeschen (wegen DVU21 und DVHD31)
        LD   DE,0FF01H
        LD   BC,9FH
        LDIR
;
        LD   A,03H        ;CTC Reset
        OUT  (CTC0),A
        OUT  (CTC1),A     ;dto. Kanal 1
        OUT  (CTC2),A     ;dto. Kanal 2
        OUT  (CTC3),A     ;dto. Kanal 3
        LD   A,0FFH       ;HWT vom Interruptvektor 0FF80h ff.
        LD   I,A
        IM   2            ;Interrupt freigeben
        LD   HL,INTEND    ;Adresse Einsprungpunkt fuer nicht verwendete Interrupts
        LD   (IVCTC0),HL  ;Prog. Einsprung IV fuer CTC-Kanal 0
        LD   (IVCTC1),HL  ;Prog. Einsprung IV fuer CTC-Kanal 1
        LD   (IVCTC2),HL  ;Prog. Einsprung IV fuer CTC-Kanal 2
        LD   HL,ISRCTC    ;Einsprungpunkt CTC-Interrupt - Steuerung Nachlauf Floppy-LW
        LD   (IVCTC3),HL  ;Prog. Einsprung IV fuer CTC-Kanal 3
        LD   A,80H
        OUT  (CTC0),A     ;CTC-Interruptadresse NWT (= 80h) eintragen
        LD   A,0FFH
        LD   (CTCCNT),A   ;Init. CTC-Counter = 255 --> Zusatzzaehler fuer CTC-Interrupt
        LD   A,0A7H
        OUT  (CTC3),A     ;Programmierung der CTC K3 als Zeitgeber mit Interrupt, Vorteiler 256
        XOR  A
        OUT  (CTC3),A     ;Programmierung der CTC K3 - Hauptteiler = 256
                          ;d.h. bei 2 MHz CPU-Takt wird alle 33ms ein CTC-Interrupt ausgeloest
;
        LD   HL,ISRTAS    ;1. Einsprungpunkt PIO-Interrupt --> Taste in Tastaturpuffer schreiben
        LD   (IVPIO1),HL  ;auf 0FF88h eintragen
        LD   BC,0506H     ;5 Bytes auf Controlkanal PIO1 A
        LD   HL,PIOTAB    ;Init.-Tabelle PIO1 A
        OTIR              ;PIO1_A Init. fuer 1. Einsprungpunkt
;
        LD   HL,TXT01     ;Begruessungstext
        CALL OUTTXT
;
        CALL RDTEST       ;Kapazitaet der RAM-Disk bestimmen
        LD   HL,RDSIZE    ;RD-Size: 0=256K 1=512K 2=1024K 3=2048K
;
;passenden DPB nach DPB0 kopieren
;
        LD   A,(HL)
        LD   HL,DP2048    ;DPB 2048K RAM-Disk
        CP   3
        JR   Z,BOOT2
        LD   HL,DP1024    ;DPB 1024K RAM-Disk
        CP   2
        JR   Z,BOOT2
        LD   HL,DP512     ;DPB 512K RAM-Disk
        CP   1
        JR   Z,BOOT2
        JR   BOOT3        ;256K RAM-Disk, nichts kopieren
;
BOOT2:  LD   DE,DPB0      ;Ziel: DPB von LW A:
        LD   BC,15        ;Laenge DPB
        LDIR
;
;erkannte Kapazitaet anzeigen
;
BOOT3:  LD   HL,TXT01D    ;2048k
        CP   3
        JR   Z,BOOT4
        LD   HL,TXT01C    ;1024k
        CP   2
        JR   Z,BOOT4
        LD   HL,TXT01B    ;512k
        CP   1
        JR   Z,BOOT4
        LD   HL,TXT01A    ;256k
BOOT4:  CALL OUTTXT
        LD   HL,TXT02     ;Formatieren? (J)
        CALL OUTTXT
;
; vor dem Formatieren der RAM-Disk den FileCommander auf 100h kopieren
;
        LD   HL,7000H     ;Quelle: FileCommander im Ladeimage
        LD   DE,0100H     ;Ziel: TPA
        LD   BC,5A00H     ;5A00h Bytes
        LDIR
;
        EI
        CALL CONIN        ;Antwort auf "Format A:(J)?"
        RES  5,A          ;Upcase
        CP   4AH          ;J --> RAM-Disk formatieren
        JP   Z,RDFORM
        JR   WBOOT1       ;READCCP ueberspringen
;
;******************************   WBOOT   ******************************
;
;Warmstart: CCP und BDOS von der Systemspur der RAM-Disk nachladen
;
WBOOT:  LD   SP,CPMSTK
        CALL CPMMOD
        LD   A,(LWFEHL)   ;letzter Zugriff fehlerhaft?
        OR   A
        JR   Z,WBOOT2
        LD   HL,LWBYTE    ;ja, weiter mit LW A:, USER bleibt
        LD   A,0F0H
        AND  (HL)
        LD   (HL),A
WBOOT2: LD   A,(PUFDTY)   ;Puffer noch nicht zurueckgeschrieben?
        OR   A
;
;Puffer sichern und danach verwerfen (die Diskette kann gewechselt werden)
        CALL NZ,PUFSIC    ;ja, phys. Sektor schreiben, Fehler anzeigen
        XOR  A
        LD   (PUFOK),A    ;Puffer ungueltig
        LD   (PUFDTY),A   ;und nicht mehr zu schreiben
        LD   B,2CH        ;44 Bloecke CCP+BDOS
;
;WRCCP2 bleibt danach auf READ stehen, RDFORM stellt es auf WRITE zurueck
        LD   HL,READ
        LD   (WRCCP2),HL  ;CALL WRITE in WRCCP durch CALL READ ersetzen
        CALL WRCCP        ;hier READ_CCP!
        XOR  A
        LD   (COMLEN),A   ;auf Laenge=0 setzen
        LD   A,(NDISK)    ;Anzahl der LW
        LD   C,A
        LD   A,(LWBYTE)
        AND  0FH          ;LW testen
        CP   C
        JR   C,WBOOT1     ;akt. LW < NDISK
        LD   A,(LWBYTE)
        AND  0F0H         ;LW ruecksetzen
        LD   (LWBYTE),A
;
WBOOT1: CALL BOOT1        ;CP/M "Grundseite" INIT
        LD   A,01H        ;Kursor einschalten
        LD   (CUFLAG),A
        LD   A,(COLO2)
        LD   (COLOR),A    ;Arbeitszelle Farbbyte
        AND  77H          ;Intensivdarstellung maskieren
        LD   (COLO1),A    ;Arbeitszelle "Normaldarstellung"
        LD   A,(LWBYTE)
        LD   C,A          ;C = LW + USER fuer den CCP
        JP   CCP          ;hier beginnt die Party
;
;Einsprung ueber RST 38H. Auf dem Stack liegt die Adresse nach dem RST-Befehl
;
CPMERR: PUSH AF           ;CP/M-Fehler - zurueck z. Monitor
        PUSH HL
        CALL EXIT1        ;Hardware ruecksetzen, AC1-Mode
        RST  18H          ;Monitor: nachfolgenden Text ausgeben (Bit7 = Textende)
        DEFB 0DH
        DEFM "CP/M-Fehler:"
        DEFB 20H+80H
        POP  HL
        POP  AF
        CALL RSA          ;CPU-Register nach RSA - nicht Monitor 11 !
        POP  HL           ;Ruecksprungadresse
        DEC  HL           ;--> Adresse des RST 38H
        CALL OUTHL        ;ausgeben
        RST  18H
        DEFB 0DH+80H
        CALL REGIST       ;Monitor - Registeranzeige - nicht Monitor 11 !
        RST  38H          ;zurueck zum Monitor
;
BOOT1:  LD   A,0C3H       ;Code fuer JP
        LD   (WARMBT),A   ;0000H: JP WBOOT
        LD   (BDOSF),A    ;0005H: JP BDOS
        LD   (RST38),A    ;0038H: JP CPMERR
        LD   HL,WBOOTB
        LD   (WARMBT+1),HL
        LD   HL,BDOS
        LD   (BDOSF+1),HL
        LD   HL,CPMERR
        LD   (RST38+1),HL
        LD   HL,0080H     ;Standard-DMA-Adresse
        LD   (DMA),HL
        RET
;
;******************************   Ende BOOT / WBOOT   ******************************
;
CPMMOD: PUSH AF           ;CP/M EIN
        LD   A,01H        ;Bit0 = 1 --> CP/M-Mode (RAM)
        JR   MOD1
;
AC1MOD: PUSH AF           ;CP/M AUS (AC1-Mode)
        XOR  A
MOD1:   OUT  (MODPRT),A   ;Umschalter ausgeben
        POP  AF
        RET
;
;--------------------------------------------------------------------------
;
;EXIT - Routine
;
EXIT:   LD   HL,0000H     ;Ruecksprungadresse fuer RET
        PUSH HL
EXIT1:  XOR  A            ;Einsprung aus CPMERR
        LD   (COMLEN),A   ;auf Laenge=0 setzen
        OUT  (MODPRT),A   ;AC1-Mode
        LD   HL,(OLDNMI)
        LD   (BREAK),HL   ;alten NMI wiederherstellen
        LD   A,03H
        OUT  (CTC0),A     ;CTC Reset
        OUT  (CTC1),A     ;dto. Kanal 1
        OUT  (CTC2),A     ;dto. Kanal 2
        OUT  (CTC3),A     ;dto. Kanal 3
        OUT  (PIOAC),A    ;PIO1 A: Interrupt ausschalten
        LD   A,0CFH
        OUT  (PIOAC),A    ;PIO1 A: "Mode 3" + "Set Mode"
        LD   A,0FFH
        OUT  (PIOAC),A    ;PIO1 A: PA0 bis PA7 sind Eingaenge
        XOR  A            ;Floppymotoren aus, ohne CTC macht ISRCTC das nicht mehr
        LD   (LATPU),A
        LD   (CTCCNT),A   ;Motor-Nachlauf beendet
        OUT  (LATCH),A
        RET               ;zurueck zum Monitor
;
;
;Tastaturpuffer (ZEIPUF): 1. Byte = Anzahl der Zeichen, danach die Zeichen
;Interrupt-Einsprung fuer die Tastatur
;
ISRTAS: PUSH AF           ;DI kann wegbleiben
        PUSH BC
        PUSH HL
        IN   A,(PIOAD)    ;PIO_A abfragen
        BIT  7,A          ;Taste gedrueckt?
        JR   Z,ISREND     ;nein, ISR beenden
        LD   C,A          ;Tastencode merken
;
        LD   B,1EH        ;Tastaturentprellung
PRELL1: IN   A,(PIOAD)
        CP   C
        JR   NZ,ISREND    ;Code hat sich geaendert --> Prellen
        DJNZ PRELL1       ;30 Durchlaeufe
;
        CP   80H
        JR   Z,ISREND     ;das war eine NULL-Eingabe
;
        LD   C,A
        LD   HL,ZEIPUF
        LD   A,(HL)       ;Fuellstand Zeichenpuffer
        INC  A
        CP   1FH          ;Puffer voll?
        JR   Z,ISREND
        LD   (HL),A       ;Anzahl der Zeichen rueckschreiben
        PUSH BC
        LD   B,0
        LD   C,A
        ADD  HL,BC        ;HL = Position im Zeichenpuffer
        POP  BC
        RES  7,C          ;7. Bit loeschen und
        LD   (HL),C       ;Taste in Zeichenpuffer eintragen
;
;       LD   BC,8034H     ;Initialisierung Tastenpiep --> 2 MHz
        LD   BC,8068H     ;Initialisierung Tastenpiep --> 4 MHz
BEEP1:  LD   A,C
BEEP2:  DEC  A            ;Halbperiode des Tons
        JR   NZ,BEEP2
        IN   A,(PIOBD)    ;PIO_B-Daten
        XOR  01H          ;Tastenpiep
        OUT  (PIOBD),A
        DJNZ BEEP1
        AND  0FEH         ;Lautsprecherbit = 0
        OUT  (PIOBD),A
;
        LD   BC,0200H     ;Tastaturentprellung
PRELL2: DEC  BC
        LD   A,B
        OR   C
        JR   NZ,PRELL2
;
        LD   A,0B7H       ;weitere Interrupts loeschen
        OUT  (PIOAC),A    ;Interrupt Control Word, Maske folgt
        LD   A,7FH
        OUT  (PIOAC),A    ;nur PA7 erzeugt Interrupts
;
ISREND: POP  HL
        POP  BC
        POP  AF
        EI
        RETI
;
PIOTAB: DEFB 88H,0CFH,0FFH,0B7H,7FH  ;PIO 1A: Init.-Tabelle
;  88H --> NWT Interruptvektor --> 0FF88H
; 0CFH --> "Mode 3" + "Set Mode" (kein Handshaking, next Byte = I/O-Zuordnung)
; 0FFH --> PA0 bis PA7 sind Eingaenge
; 0B7H --> Setting Interrupt Control Word --> mit nachfolgender Maskierung
;  7FH --> Bit7=L --> nur PA7 erzeugt Interrupts
;
;Text ausgeben,   IN: HL = Textadresse, Textende = 0
;
OUTTXT: PUSH BC
        PUSH AF
TEXT1:  LD   C,(HL)       ;naechstes Zeichen
        LD   A,C
        OR   A
        JR   Z,TEXT2
        CALL CONOUT
        INC  HL
        JR   TEXT1
TEXT2:  POP  AF
        POP  BC
        RET
;
;******************************   CONST   ******************************
;
;Konsolenstatus,   OUT: A = 0 --> kein Zeichen, A = 0FFH --> Zeichen vorhanden
;
CONST:  LD   A,(ZEIPUF)   ;Anzahl der Zeichen im Tastaturpuffer
        OR   A
        RET  Z            ;kein Zeichen
        LD   A,0FFH
        RET
;
;******************************   CONIN   ******************************
;
;Zeichen von der Tastatur holen,   OUT: A = Zeichen
;Waehrend des Wartens blinkt der Kursor. BC, DE und HL bleiben erhalten.
;
CONIN:  DI
        LD   (SPCIN),SP   ;Stack des Rufers retten
        LD   SP,CINSP     ;eigener Stack
        PUSH BC
        PUSH DE
        PUSH HL
        LD   BC,017FH     ;Kursor-Blinker ruecksetzen
CONIN1: XOR  A
        DI
        LD   HL,(ZEIPUF)  ;L = Anz. der Zeichen, H = 1. Zeichen
        OR   L
        JR   NZ,CONIN3    ;Zeichen im Tastaturpuffer vorhanden
        EI
        DJNZ CONIN1       ;256*LOOP: warte auf ein Zeichen
        LD   A,(CUFLAG)
        OR   A
        JR   Z,CONIN1     ;kein "Kursor-Blinken"
        DI
        CALL AC1MOD       ;AC1 Mode
        LD   HL,(CUPOS)   ;BWS-Adresse des Kursors
        INC  C
        BIT  7,C          ;hier wird die Cursor-Blinkfrequenz festgelegt
        LD   A,(CHAR)     ;bisheriges Zeichen auf der Kursorposition
        JR   Z,CONIN2
        LD   A,CUZEI      ;Kursor = 0FH
CONIN2: LD   (HL),A       ;"Kursor-Blinken" - Bildschirm-Ausgabe
        CALL CPMMOD       ;CP/M Mode
        JR   CONIN1
;
CONIN3: DEC  A            ;DEC Anzahl_der_Zeichen_im_Tastaturpuffer
        LD   (ZEIPUF),A
        LD   A,H          ;1. Zeichen aus dem Tastaturpuffer --> A
        LD   HL,ZEIPUF+2
        LD   DE,ZEIPUF+1
        LD   BC,001FH     ;31 Zeichen
        LDIR              ;alle Zeichen im Puffer ruecken 1 Pos. n. links
        POP  HL
        POP  DE
        POP  BC
        LD   SP,(SPCIN)
        EI
        RET
;
;******************************   LIST   ******************************
;
;Druckerausgabe ueber V24,   IN: C = Zeichen
;Die Zeichen werden unveraendert ausgegeben, daher gemeinsamer Code mit PUNCH
;
LIST:
;
;******************************   PUNCH   ******************************
;
PUNCH:  DI                ;Ausgabe C nach V24
        LD   A,C
        CALL AC1MOD
        CALL MV24A        ;Monitor V24 Ausgabe Akku
        CALL CPMMOD
        EI
        RET
;
;******************************   CONOUT   ******************************
;
;       Ausgabe eines Zeichens,   IN: Zeichen in C
;
CONOUT: DI
        LD   (SPCOUT),SP  ;Stack bei MON-Aufruf retten
        LD   SP,COUTSP    ;eigener Stack
        PUSH AF
        PUSH BC
        PUSH DE
        PUSH HL
        CALL AC1MOD       ;BWS und Monitor einblenden
;
        LD   HL,(CUPOS)   ;Cursorposition
        LD   A,(CHAR)
        LD   (HL),A       ;altes Zeichen auf Position
        LD   A,(STZ00)    ;Durchlauf bei Steuerzeichen?
        AND  A
        JP   NZ,KONV10    ;NZ= Steuerzeichen 2. oder 3. Durchlauf
        LD   A,C          ;Byte
        CP   20H          ;kleinstes Zeichen
        JR   C,KONVTB
        CP   7FH          ;groesstes Zeichen
        JR   NC,KONVTB
        LD   HL,(CUPOS)
        JP   CCHAR        ;Ausgabe einzelnes Zeichen
;
;Gemeinsames Ende: Zeichen unter dem Kursor merken, Kursor darstellen
;
KONVT9: LD   HL,(CUPOS)
        LD   A,(HL)
        LD   (CHAR),A     ;Zeichen unter dem Kursor merken
        LD   A,(CUFLAG)
        OR   A
        JR   Z,COEN1      ;Kursor nicht darstellen
        LD   (HL),CUZEI   ;Kursor anzeigen
COEN1:  CALL CPMMOD       ;CP/M-Mode einschalten
        POP  HL
        POP  DE
        POP  BC
        POP  AF
        LD   SP,(SPCOUT)  ;Stack des Rufers
        EI
        RET
;
;Verzweigung bei Steuerzeichen
;INPUT:  A=Zeichen
;
KONVTB: CP   1BH          ;ESC ?
        JR   NZ,KONVT1
        LD   A,02H        ;wenn ja
        LD   (STZ00),A    ;Zeiger auf 2
        JR   KONVT9       ;nichts ausgeben
;
KONVT1: LD   HL,(CUPOS)
        CP   01H          ;^A Cursor home
        JR   Z,CHOME
        CP   07H          ;^G akustisches Signal
        JP   Z,MBEEP
        CP   08H          ;^H Cursor links
        JP   Z,CLEFT
        CP   0AH          ;^J Zeilenvorschub
        JP   Z,CLF
        CP   0CH          ;^L CLS
        JR   Z,BCLS
        CP   0DH          ;^M Wagenruecklauf
        JP   Z,CCRET
        CP   14H          ;^T BS ab Cursor loeschen
        JP   Z,CBLOE
        CP   15H          ;^U Cursor nach rechts
        JP   Z,CRIGH
        CP   16H          ;^V Zeile ab Cursor loeschen
        JP   Z,CZLOE
        CP   18H          ;^X Zeile ab Cursor loeschen + CR
        JP   Z,CZLCR
        CP   1AH          ;^Z Cursor hoch
        JP   Z,CHOCH
        CP   82H          ;Kursor ein
        JP   Z,CUON
        CP   83H          ;Kursor aus
        JP   Z,CUOFF
;
        LD   B,A          ;Zeichen merken
        LD   A,(COLOR)
        AND  A            ;Test auf Color-BWS
        JP   Z,KONVT9     ;Z = monochrom
        LD   A,B
;
        CP   84H          ;normale Darstellung
        JP   Z,BNORM
        CP   85H          ;invers
        JP   Z,BINVN
        CP   86H          ;intensiv - HighLight
        JP   Z,BINTE
        CP   87H          ;intensiv + invers
        JP   Z,BIVIN
        JP   KONVT9
;
;Hinweis: Der BWS (1000H - 17FFH) wird rueckwaerts beschrieben. 17FFH ist
;links oben, 1000H rechts unten. 32 Zeilen zu 64 Zeichen.
;
CHOME:  LD   HL,17FFH     ;01h  Cursor home (links oben)
        LD   (CUPOS),HL
        JP   KONVT9
;
BCLS:   LD   A,20H        ;0Ch  Bildschirm loeschen
        CALL BCL1         ;Loeschroutine
        LD   (CUPOS),HL   ;Cursorposition
        LD   A,(COLOR)    ;Farbbyte
        AND  77H          ;Farb-BWS vorhanden?
        JP   Z,KONVT9     ;Z = nein, dann Ende
        CALL BWSCOL       ;Farbspeicher ein
        LD   A,(COLOR)
        CALL BCL1
        CALL BWSZEI       ;Farbspeicher aus
        JP   KONVT9
;
CLEFT:  INC  HL           ;08h  Cursor links
        JP   CHOLI        ;Begrenzung pruefen
;
CLF:    LD   DE,0040H     ;0Ah  Zeilenvorschub
        AND  A
        SBC  HL,DE        ;eine Zeile tiefer
        JP   SCROL
;
;gesamten BWS bzw. Farb-RAM fuellen,   IN: A = Fuellbyte,   OUT: HL = 17FFH
;
BCL1:   LD   HL,1000H     ;Anfang BWS
        LD   (HL),A
        LD   D,H
        LD   E,L
        INC  E
        PUSH BC
        LD   BC,07FFH     ;Laenge BWS
        LDIR
        POP  BC
        RET
;
CCRET:  LD   A,L          ;0Dh  Wagenruecklauf
        OR   3FH          ;HL = Zeilenanfang
        LD   L,A
        JP   SCROL
;
CBLOE:  PUSH HL
        LD   A,BWSEND     ;14h  BS ab Cursor loeschen
CBLO1:  LD   (HL),20H
        DEC  HL           ;naechste Position
        CP   H            ;BWS-Ende erreicht?
        JR   NZ,CBLO1
        POP  HL
        LD   A,(COLOR)    ;Farbbyte
        LD   B,A
        AND  77H          ;Farb-BWS vorhanden?
        JP   Z,KONVT9     ;nein, fertig
        CALL BWSCOL       ;Farbspeicher ein
        LD   A,BWSEND     ;BWS-Ende
CBLO2:  LD   (HL),B       ;Farbe setzen
        DEC  HL
        CP   H
        JR   NZ,CBLO2
        CALL BWSZEI       ;Farbspeicher aus
        JP   KONVT9
;
CRIGH:  DEC  HL           ;15h  Cursor nach rechts
        JP   SCROL
;
CZLOE:  PUSH HL           ;16h  Zeile ab Cursor loeschen
        LD   A,L
        AND  3FH          ;Restzeichen in der Zeile - 1
        LD   B,A
        INC  B
CZLO1:  LD   (HL),20H     ;Leerzeichen
        DEC  HL
        DJNZ CZLO1
        POP  HL
        LD   A,(COLOR)
        LD   C,A
        AND  77H          ;Farb-BWS vorhanden?
        JP   Z,KONVT9
        CALL BWSCOL       ;Farbspeicher ein
        LD   A,L
        AND  3FH
        LD   B,A
        INC  B
CZLO2:  LD   (HL),C       ;Farbe setzen
        DEC  HL
        DJNZ CZLO2
        CALL BWSZEI       ;Farbspeicher aus
        JP   KONVT9
;
CZLCR:  PUSH HL           ;18h  Zeile ab Cursor loeschen + CR
        LD   A,L
        OR   3FH          ;HL = Zeilenanfang
        LD   L,A
        LD   (CUPOS),HL
        PUSH HL
        LD   B,40H        ;Zeilenlaenge
CZLC1:  LD   (HL),20H     ;Leerzeichen
        DEC  HL
        DJNZ CZLC1
        POP  HL
        LD   A,(COLOR)
        LD   C,A
        AND  77H          ;Farb-BWS vorhanden?
        JP   Z,KONVT9
        CALL BWSCOL       ;Farbspeicher ein
        LD   B,40H        ;Zeilenlaenge
CZLC2:  LD   (HL),C       ;Farbe setzen
        DEC  HL
        DJNZ CZLC2
        CALL BWSZEI       ;Farbspeicher aus
        JP   KONVT9
;
CHOCH:  LD   DE,0040H     ;1Ah     Cursor hoch
        ADD  HL,DE        ;eine Zeile hoeher
;
CHOLI:  LD   A,18H        ;Begrenzung Cursor hoch und links
        CP   H
        JP   Z,KONVT9     ;oberhalb des BWS --> ignorieren
        LD   (CUPOS),HL
        JP   KONVT9
;
;Zeichen in A auf Position HL ausgeben, Cursor weiterstellen
;
CCHAR:  LD   (HL),A
        LD   A,(COLOR)
        LD   C,A
        AND  77H          ;Farb-BWS vorhanden?
        JR   Z,CCHA1
        CALL BWSCOL       ;Farbspeicher ein
        LD   (HL),C       ;Farbe zum Zeichen setzen
        CALL BWSZEI       ;Farbspeicher aus
CCHA1:  DEC  HL           ;naechste Position
;
;Cursorposition HL uebernehmen, am unteren Rand scrollen
;
SCROL:  LD   (CUPOS),HL
        EX   DE,HL        ;Test ob Scrollen noetig
        LD   HL,0FFFH     ;Adresse unterhalb des BWS
        AND  A
        SBC  HL,DE        ;DE = akt. Cursorpos.
        EX   DE,HL
        JP   C,KONVT9     ;CY = nicht scrollen
        LD   A,20H        ;Leerzeichen
        LD   DE,0040H     ;die Zeile rutscht nach oben, der Cursor mit:
        ADD  HL,DE        ;gleiche Spalte in der untersten Zeile
        LD   (CUPOS),HL
        CALL SCR11        ;Scrollen
        LD   A,(COLOR)
        AND  77H
        JP   Z,KONVT9     ;Z = kein Farbspeicher
        CALL BWSCOL       ;Farbspeicher ein
        LD   A,(COLOR)    ;Farbbyte
        CALL SCR11        ;Farb-RAM mitscrollen
        CALL BWSZEI       ;Farbspeicher aus
        JP   KONVT9
;
;eine Zeile hochschieben, unterste Zeile fuellen,   IN: A = Fuellbyte
;
SCR11:  LD   HL,17BFH     ;vorletzte Zeile (Ende)
        LD   DE,17FFH
        LD   BC,07C0H     ;31 Zeilen
        LDDR
        EX   DE,HL
        INC  HL
        LD   B,40H        ;eine Zeilenlaenge
SCR12:  DEC  L
        LD   (HL),A       ;Leerzeile schreiben
        DJNZ SCR12
        RET
;
;
;UP 'MBEEP' (Monitor-Beep)
;
MBEEP:  PUSH BC
        LD   B,02H        ;2 Wiederholungen
MBEEP1: PUSH BC
;       LD   BC,0040H     ;--> fuer 2 MHz
        LD   BC,0080H     ;--> fuer 4 MHz
        CALL UPTON        ;UP 'Ton', Reg, B = Tonlaenge, C = Tonhoehe
;       LD   BC,0F032H    ;--> fuer 2 MHz
        LD   BC,0F064H    ;--> fuer 4 MHz
        CALL UPTON        ;UP 'Ton', Reg, B = Tonlaenge, C = Tonhoehe
        POP  BC
        DJNZ MBEEP1
        POP  BC
        JP   COEN1
;
;
;UP 'Ton', Reg, B = Tonlaenge, C = Tonhoehe
;
UPTON:  PUSH AF
UPTON1: IN   A,(PIOBD)    ;PIO_B-Daten
        RRA               ;Lautsprecherbit (Bit0) --> CY
        CCF               ;umschalten
        RLA
        OUT  (PIOBD),A    ;ausgeben
        LD   A,C
UPTON2: DEC  A            ;Halbperiode abwarten
        JR   NZ,UPTON2
        DJNZ UPTON1
        POP  AF
        RET
;
;
;Farbdarstellung: COLOR = aktuell benutzte Farbe, COLO1 = Grundfarbe
;
BNORM:  LD   A,(COLO1)    ;84h  normale Darstellung
        AND  77H          ;Intensivbits loeschen
        LD   (COLOR),A
        LD   (COLO1),A
        JP   KONVT9
;
BINVN:  LD   A,(COLO1)    ;85h  invers EIN
        AND  77H
        RRCA              ;Vorder- und Hintergrundfarbe tauschen
        RRCA
        RRCA
        RRCA
        LD   (COLOR),A
        JP   KONVT9
;
BINTE:  LD   A,(COLO1)    ;86h  intensiv EIN
        AND  77H
        OR   08H          ;Intensivbit Vordergrund
        LD   (COLOR),A
        JP   KONVT9
;
BIVIN:  LD   A,(COLO1)    ;87h  intensiv + invers
        AND  77H
        OR   08H
        RRCA              ;Vorder- und Hintergrundfarbe tauschen
        RRCA
        RRCA
        RRCA
        LD   (COLOR),A
        JP   KONVT9
;
CUON:   LD   A,01H        ;82h Cursor EIN
        LD   (CUFLAG),A
        JP   KONVT9
;
CUOFF:  XOR  A            ;83h Cursor AUS
        LD   (CUFLAG),A
        JP   KONVT9
;
; Behandlung ESC-Sequenzen
;
; Input: ESC + 2 Steuerzeichen
; (1. Zeichen: 80h + Zeile, 2. Zeichen: Spalte)
; wenn 1. Zeichen > 80h dann Cursorposition
; sonst Auswertung Farbe / Grafikzeichen
; (stz00) = Zaehler fuer Zeichenanzahl
;
KONV10: LD   A,(STZ00)
        CP   02H          ;2 = 1. Steuerzeichen (Zeile)
        JR   NZ,KONV20    ;sonst 3. Durchlauf (Spalte)
        LD   A,C
        LD   (STZ01),A    ;erstes Zeichen merken
        LD   A,01H        ;Zeiger fuer 3. Durchlauf
        LD   (STZ00),A
        JP   KONVT9       ;nichts ausgeben
;
; Verzweigung Cursorposition / weitere Funktionen
;
KONV20: LD   A,C
        LD   (STZ02),A    ;zweites Zeichen merken
        XOR  A
        LD   (STZ00),A    ;Durchlaufzaehler ruecksetzen
        LD   HL,STZ01
        LD   A,(HL)
        BIT  7,A          ;welche Funktion? NZ = Cursor
        JR   Z,KONV22     ;Z = weitere Funktionen

; Berechnung direkte Cursorposition
; OUT:    HL = BWS-Adresse
;
        PUSH AF
        LD   A,C
        AND  3FH          ;max. Spaltenzahl
        LD   L,A
        POP  AF
        AND  1FH          ;max. Zeilenzahl
        LD   D,00H
        LD   H,D
        LD   E,A
        LD   B,06H
KONV21: SLA  E            ;DE = Zeile * 64
        RL   D
        DJNZ KONV21
        ADD  HL,DE        ;+ Spalte
        EX   DE,HL
        LD   HL,17FFH     ;Ende BWS-RAM
        AND  A
        SBC  HL,DE
;
; Cursor direkt positionieren
; IN:    HL = Adresse Cursor
;
        PUSH HL
        LD   HL,(CUPOS)   ;alte Position
        LD   A,(CHAR)     ;Zeichen holen
        LD   (HL),A       ;auf BS schreiben
        POP  HL
        LD   (CUPOS),HL   ;neue Position setzen
        LD   A,(HL)       ;neues Zeichen holen
        LD   (CHAR),A     ;und merken
        JP   KONVT9
;
; Auswertung weiterer ESC-Funktionen
; IN:      A = 1. Steuerzeichen
;
; Ausgabe Grafikzeichen aus AC1-ZG ( > 80h )
;
KONV22: CP   5FH          ;Grafikzeichen?
        JR   NZ,KONV24    ;NZ = nein
        INC  HL
        LD   A,(HL)       ;2. Zeichen holen
        LD   HL,(CUPOS)
        JP   CCHAR        ;Zeichen ausgeben
;
; Einstellen der Farbe (nur Color-BWS)
;
KONV24: CP   5DH          ;Farbe?
        JP   NZ,KONVT9    ;NZ = nein
        LD   A,(COLOR)    ;Color-BWS?
        AND  A
        JP   Z,KONVT9     ;Z = nein
        INC  HL
        LD   A,(HL)       ;2. Zeichen holen
        AND  77H          ;intensiv maskieren
        LD   B,A
        RRCA
        RRCA
        RRCA
        RRCA
        CP   B            ;Zeichen- und HG-Farbe gleich?
        JP   Z,KONVT9     ;Z = Ja, dann ignorieren
        LD   A,B
        LD   (COLOR),A    ;Farbe setzen
        AND  77H          ;intensiv maskieren
        LD   (COLO1),A    ;Backup
        JP   KONVT9
;
;Farb-RAM einblenden (statt Zeichen-RAM)
;
BWSCOL: IN   A,(BWSPRT)   ;Konfigbyte COLOR-BWS lesen
        SET  2,A          ;Farbspeicher ein
        JR   BWSZ1
;
;Zeichen-RAM einblenden
;
BWSZEI: IN   A,(BWSPRT)   ;Konfigbyte COLOR-BWS lesen
        RES  2,A          ;Farbspeicher aus
BWSZ1:  AND  07H          ;nur Bit0-2 benutzen
        OUT  (BWSPRT),A
        RET
;
;Farb-BWS suchen, Farb-RAM mit der Monitorfarbe fuellen
;
BWSINI: XOR  A            ;Farbbyte auf Monochrom setzen
        LD   (COLOR),A    ;Arbeitszelle Farbbyte im BIOS
        LD   (COLO2),A    ;Merkzelle fuer WBOOT im BIOS
        LD   C,BWSPRT     ;I/O-Adresse COLOR-BWS
        IN   B,(C)        ;Konfigbyte COLOR-BWS lesen
        INC  B            ;fuer COLOR-BWS muss B<255 sein
        RET  Z            ;kein COLOR-BWS vorhanden --> Ende
        ;hier wird die Routine verlassen, wenn kein CPLD vorh. ist
        DEC  B            ;Konfigbyte COLOR-BWS: Farb-RAM aus
        LD   D,B
        SET  2,D          ;Konfigbyte COLOR-BWS: Farb-RAM ein
        LD   HL,1000H
        LD   E,(HL)       ;Zeichen aus 1000h
        OUT  (C),D        ;Farb-RAM einschalten
        LD   A,(CBWSB)    ;Farbbyte aus dem AC1-Monitor
        LD   (HL),A       ;Farbe auf 1000h setzen
        CP   (HL)         ;ist Farb-RAM gesteckt?
        OUT  (C),B        ;Farb-RAM ausschalten
        LD   (HL),E       ;Zeichen auf 1000h zurueckschreiben
        RET  NZ           ;Farbe hat nicht geklappt --> Ende
        ;hier wird die Routine verlassen, wenn kein Farb-RAM steckt
        OUT  (C),D        ;Farb-RAM einschalten
        PUSH BC
        LD   DE,1001H
        LD   BC,07FFH
        LDIR              ;Farb-RAM initialisieren
        LD   A,(HL)       ;Farbe aus 17FFh ruecklesen
        POP  BC
        OUT  (C),B        ;Farb-RAM ausschalten
        LD   (COLOR),A    ;Arbeitszelle Farbbyte im BIOS
        LD   (COLO2),A    ;Merkzelle fuer WBOOT im BIOS
        RET
;
;******************************   LISTST   ******************************
;
;Druckerstatus: Drucker ist immer bereit,   OUT: A = 0FFH
;
LISTST: XOR  A
        DEC  A
        RET
;
;******************************   SELDSK   ******************************
;
;IN: C = LW-Nr.,   OUT: HL = DPH-Adresse, 0 = LW nicht vorhanden
;
SELDSK: LD   HL,NDISK     ;max. Anzahl der LW
        LD   A,C          ;C = akt. LW
        CP   (HL)
        LD   HL,0000H     ;HL=0 --> kein LW
        RET  NC           ;akt. LW >= NDISK!!!
        LD   HL,(DPHX)    ;AnfangsADR DPH(y)-Tabelle
        LD   B,00H        ;BC = akt. LW
        ADD  HL,BC
        ADD  HL,BC        ;HL = DPHY + (2 * LW)
        LD   E,(HL)
        INC  HL
        LD   D,(HL)       ;DE = (DPHY + (2 * LW))
        EX   DE,HL        ;HL = DPH-ADR vom akt. LW
        LD   A,H
        OR   L
        RET  Z            ;HL=0 --> kein DPH (kommt z.Zt. nicht vor)
        LD   A,C
        LD   (DRIVE),A    ;akt. LW-Nr. merken
        LD   (DPH),HL     ;DPH-Adresse merken
        RET
;
;******************************   HOME   ******************************
;
HOME:   LD   BC,0000H     ;Spur 0, weiter mit SETTRK
SETTRK: LD   (TRACK),BC   ;Spur merken
        RET
;
;******************************   SETSEC   ******************************
;
SETSEC: LD   (SECTOR),BC  ;Sektor (Record-Nr. ab 0) merken
        RET
;
;******************************   SETDMA   ******************************
;
SETDMA: LD   (DMA),BC     ;DMA-Adresse merken
        RET
;
;******************************   SECTRN   ******************************
;
;IN: BC = log. Sektor,   OUT: HL = phys. Sektor
;
SECTRN: LD   H,B          ;keine Umrechnung, XLT ist in allen DPH = 0
        LD   L,C
        RET
;
;******************************   READ + WRITE   ******************************
;
;Gemeinsamer Verteiler: springt ueber die Adresse vor dem DPB zur R/W-Routine
;des Laufwerks.   OUT: A = 0 --> in Ordnung, A = 1 --> Fehler
;
READ:   LD   C,02H        ;Schreibtyp 2 = ohne Bedeutung beim Lesen
        LD   A,04H        ;04 = Lesen
        DEFB 21H          ;LD HL,063EH mit nxt. Befehl!!!
WRITE:  LD   A,06H        ;06 = Schreiben (bei READ wirkungslos)
        LD   (RWBYTE),A   ;RWBYTE: 04 = Lesen; 06 = Schreiben
        LD   A,C
        LD   (WRTYP),A    ;Schreibtyp: 0=normal, 1=Directory, 2=neuer Block
        LD   HL,RWEND     ;Ruecksprungadresse fuer die R/W-Routine
        PUSH HL
        LD   HL,(DPH)
        LD   DE,000AH     ;Offset DPB-Adresse im DPH
        ADD  HL,DE
        LD   A,(HL)       ;NWT vom DPB
        INC  HL
        LD   H,(HL)       ;HWT vom DPB
        LD   L,A
        DEC  HL
        LD   A,(HL)       ;HWT der R/W-Funktion
        DEC  HL
        LD   L,(HL)       ;NWT der R/W-Funktion
        LD   H,A
        PUSH HL           ;Adresse der R/W-Funktion
        LD   HL,RWBYTE    ;HL -> R/W-Byte
        RET               ;JP R/W-Funktion, danach weiter mit RWEND
;
RWEND:  OR   A
        JR   Z,RWEND1
        LD   A,01H        ;Fehler
RWEND1: LD   (LWFEHL),A   ;fuer WBOOT merken
        OR   A
        RET
;
;******************************   RAM-Disk   ******************************
;
;IN: HL = Adresse RWBYTE (es folgen DRIVE, TRACK, SECTOR, DMA)
;
RWRDSK: LD   C,(HL)       ;RWBYTE: 04 = Lesen; 06 = Schreiben
        INC  HL           ;DRIVE wird uebersprungen
        INC  HL
        LD   A,(HL)       ;TRACK NWT
        LD   (RAFTRK),A
        INC  HL
        LD   A,(HL)       ;TRACK HWT
        AND  A
        JR   NZ,RDERR     ;muss 0 sein
        INC  HL
        LD   A,(HL)       ;SEKTOR NWT
        LD   (RAFSEC),A
        BIT  7,A
        JR   NZ,RDERR     ;Bit 7 muss 0 sein
        BIT  6,A
        JR   NZ,RDERR     ;Bit 6 muss 0 sein
        INC  HL
        LD   A,(HL)       ;SEKTOR HWT
        AND  A
        JR   NZ,RDERR     ;muss 0 sein
        INC  HL
        INC  HL           ;DMA wird uebersprungen
        LD   A,C
        CP   06H
        JR   Z,RDSKWR     ;C = 06 --> RDSK Schreiben
        CALL ADRRAF       ;Adresse ausgeben, C = Port, HL = DMA-Adresse
        INIR              ;128 Byte lesen, RAF zaehlt die L-Adresse selbst weiter
        XOR  A            ;in Ordnung
        RET
;
RDSKWR: CALL ADRRAF       ;Adresse ausgeben, C = Port, HL = DMA-Adresse
        OTIR              ;128 Byte schreiben
        XOR  A            ;in Ordnung
        RET
;
RDERR:  LD   A,0FFH       ;Fehler
        RET
;
TXTRDI: DEFM " =>INIT.."
        DEFB 0
;
TXTRDO: DEFM "OK"
        DEFB 0
;
TXTRDE: DEFM "RFL ERROR!"
        DEFB 0DH,0AH
        DEFB 0
;
; Test der RAM-Disk - Groesse (256 / 512 / 1024 / 2048 KByte)
;
RDTEST: XOR  A            ;Kapazitaet der RAM-Disk testen
        OUT  (RAFPRT+6),A ;H-Adresse ruecksetzen
        LD   C,RAFPRT     ;Test erfolgt in der 1. RAM-Bank
;
; Inhalte der 4 RAM-Testzellen sichern
;
        LD   HL,RDMERK    ;Merkzellen im RAM
        LD   B,4          ;4 Durchlaeufe
        LD   D,4          ;Startwert Extended-Adresse
RDTST1: XOR  A
        OUT  (RAFPRT+7),A ;L-Adresse ruecksetzen
        LD   A,D          ;Extended-Adresse
        OUT  (RAFPRT+5),A ;Extended-Adresse auswaehlen
        IN   A,(C)
        LD   (HL),A       ;Daten aus der RAM-Disk sichern
        INC  HL           ;Merkzelle++
        SRL  D            ;0 --> D7 ... D0 --> CY
        DJNZ RDTST1
;
; 4 Testwerte in die RAM-Disk schreiben
;
        LD   B,4          ;4 Durchlaeufe
        LD   D,4          ;Startwert Extended-Adresse
RDTST2: XOR  A
        OUT  (RAFPRT+7),A ;L-Adresse ruecksetzen
        LD   A,D
        OUT  (RAFPRT+5),A ;Extended-Adresse auswaehlen
        OUT  (C),A        ;Testwert in die RAM-Disk schreiben
        SRL  D            ;0 --> D7 ... D0 --> CY
        DJNZ RDTST2
;
;Tabelle der Test-Werte (mit *...* sind die zu testenden Werte):
;
;           RAM-Disk-Size =   256K   512K  1024K  2048K
;Extended-Adresse=00000100B    0      0      0     *4*
;Extended-Adresse=00000010B    0      0     *2*     2
;Extended-Adresse=00000001B    0     *1*     1      1
;Extended-Adresse=00000000B   *0*     0      0      0
;
; Groesse der RAM-Disk bestimmen
;
        LD   B,4          ;4 Durchlaeufe
        LD   D,4          ;Startwert Extended-Adresse
RDTST3: XOR  A
        OUT  (RAFPRT+7),A ;L-Adresse ruecksetzen
        LD   A,D
        OUT  (RAFPRT+5),A ;Extended-Adresse auswaehlen
        IN   A,(C)
        CP   D            ;Testwert wiedergefunden?
        JR   Z,RDTST4     ;2048(B=4),1024(B=3),512(B=2),256(B=1)
        SRL  D            ;0 --> D7 ... D0 --> CY
        DJNZ RDTST3
        JP   RDERRO       ;Fehler: hier stimmt was nicht!
;
RDTST4: LD   HL,RDSIZE
        DEC  B
        LD   (HL),B       ;RD-Size: 0=256K 1=512K 2=1024K 3=2048K
;
; gesicherte Daten in die RAM-Disk zurueckschreiben
;
        LD   HL,RDMERK+3  ;Merkzellen RAM (letzter Eintrag)
        INC  B            ;1 bis 4 Durchlaeufe, je nach RDSIZE
        LD   D,1          ;Startwert Ext.-Adr. (1 Bit n. rechts)
RDTST5: XOR  A
        OUT  (RAFPRT+7),A ;L-Adresse ruecksetzen
        LD   A,D
        SRL  A            ;0 --> A7 ... A0 --> CY
        OUT  (RAFPRT+5),A ;Extended-Adresse auswaehlen
        LD   A,(HL)
        OUT  (C),A        ;urspruengliche Daten zurueckschreiben
        DEC  HL
        SLA  D            ;CY <-- D7 ... D0 <-- 0
        DJNZ RDTST5       ;WICHTIG: nicht mehr als notwendig
        RET               ;in die RAM-Disk zurueckschreiben!
;
RDMERK: DEFS 4,0          ;4 Merkzellen fuer den RAM-Disk Test
RDSIZE: DEFB 0            ;RD-Size: 0=256K 1=512K 2=1024K 3=2048K
;
;RAM-Disk formatieren. Dazu wird ab 0C000H ein Programm aus je 256 Befehlen
;OUT (RAFPRT+0..3),A erzeugt. Es fuellt mit einem Aufruf 4 * 256 Byte.
;
RDFORM: LD   HL,TXTRDI    ;Formatierungstext...
        CALL OUTTXT
        LD   HL,0C002H    ;Hilfsprogramm von 0C000H bis 0C800H
        LD   D,H
        LD   E,L
        DEC  HL
        LD   (HL),RAFPRT  ;0C001H = Grundadresse der RAM-Disk
        DEC  HL
        LD   (HL),0D3H    ;0C000H = 0D3H --> OUT n
        LD   BC,0200H
        LDIR              ;0D3H,0E0H von 0C000H bis 0C1FFH
        INC  HL
        LD   (HL),RAFPRT+1
        DEC  HL
        LD   BC,0200H
        LDIR              ;0D3H,0E1H von 0C200H bis 0C3FFH
        INC  HL
        LD   (HL),RAFPRT+2
        DEC  HL
        LD   BC,0200H
        LDIR              ;0D3H,0E2H von 0C400H bis 0C5FFH
        INC  HL
        LD   (HL),RAFPRT+3
        DEC  HL
        LD   BC,0200H
        LDIR              ;0D3H,0E3H von 0C600H bis 0C7FFH
        LD   (HL),0C9H    ;RET auf 0C800H
;
        LD   HL,RDSIZE    ;RD-Size: 0=256K 1=512K 2=1024K 3=2048K
        LD   A,(HL)
        CP   0
        JR   Z,RDFOR1     ;RD 256K
        CP   1
        JR   Z,RDFOR1     ;RD 512K
        DEC  A
        SLA  A            ;A *= 2
        SLA  A            ;A *= 2
        DEC  A
RDFOR1: LD   D,A
        INC  D            ;D ==> 1=256K 2=512K 4=1024K 8=2048K
        XOR  A
        OUT  (RAFPRT+7),A ;L-Adresse setzen
        OUT  (RAFPRT+5),A ;Extended-Adresse
        LD   E,0          ;Merker fuer Extended-Adresse
        LD   B,0          ;256 Durchlaeufe
        LD   C,RAFPRT+6
RDFOR2: OUT  (C),B        ;H-Adresse setzen
        LD   A,0E5H       ;RD wird mit 0E5H formatiert
        CALL HPRDSK       ;Hilfsprog. Format RAM-Disk auf C000H
        DJNZ RDFOR2       ;fuer alle H-Adressen (256 Durchl.)
        INC  E
        LD   A,E
        OUT  (RAFPRT+5),A ;Extended-Adresse
        DEC  D
        JR   NZ,RDFOR2    ;naechste 256 KByte
;
;CCP + BDOS in die Systemspur schreiben
;
        LD   HL,WRITE     ;WRCCP soll schreiben (WBOOT stellt auf READ)
        LD   (WRCCP2),HL  ;CALL WRITE eintragen
        LD   B,2CH        ;44 Bloecke CCP+BDOS
        CALL WRCCP
        JP   NZ,CPMERR    ;Schreibfehler
        LD   HL,TXTRDO    ;"OK"
        CALL OUTTXT
        JP   WBOOT1
;
;B Records ab CCP in den Systemtrack von LW A: schreiben bzw. von dort lesen
;(je nach Adresse in WRCCP2),   OUT: Z --> in Ordnung
;
WRCCP:  PUSH BC           ;Zaehler retten
        LD   C,0          ;LW A:
        CALL SELDSK
        POP  BC
        LD   HL,0000H
        LD   (TRACK),HL   ;Track 0
        EX   DE,HL        ;DE = 0 = 1. Sektor
        LD   HL,CCP       ;HL = Speicheradresse
WRCCP1: LD   (SECTOR),DE  ;Sektor 0 ff.
        LD   (DMA),HL
        PUSH BC           ;Zaehler retten
        DEFB 0CDH         ;Code CALL, Adresse folgt in WRCCP2
WRCCP2: DEFW WRITE        ;kann durch READ ersetzt werden (siehe WBOOT)
        POP  BC
        JR   NZ,RDERRO    ;Fehler
        LD   HL,(DMA)
        LD   DE,0080H
        ADD  HL,DE        ;naechster Record im Speicher
        LD   DE,(SECTOR)
        INC  DE           ;naechster Sektor
        DJNZ WRCCP1
        XOR  A            ;in Ordnung
        RET
;
;Fehlermeldung RAM-Disk,   OUT: A = 0FFH, NZ
;
RDERRO: LD   HL,TXTRDE
        CALL OUTTXT
        XOR  A
        DEC  A
        RET
;
;Die Adresse wird aus RAFTRK und RAFSEC gebildet und ausgegeben.
;OUT: C = Datenport, B = 80H (Laenge), HL = DMA-Adresse
;Adressarithmetik RAF: L=RADR 0-7 , H=RADR 8-15 , A=RADR 16-19
;
ADRRAF: XOR  A            ;CY = 0
        LD   L,A
        LD   A,(RAFSEC)   ;8 bit
        LD   H,A          ;H=Sektor (max. 64 = Bit 0-5)
        RR   H
        RR   L            ;H0 -> L7 ...... H5 -> H4
        LD   A,(RAFTRK)   ;8 bit , A=Track (max. 128 bei 1M = Bit 0-6)
        RR   A            ;A0 -> CY
        JR   NC,ADRAF1
        SET  5,H          ;H5 = A0 (RADR13)
ADRAF1: RR   A            ;A1 -> CY
        JR   NC,ADRAF2
        SET  6,H          ;H6 = A1 (RADR14)
ADRAF2: RR   A            ;A2 -> CY
        JR   NC,ADRAF3
        SET  7,H          ;H7 = A2 (RADR15)
ADRAF3: PUSH AF
        AND  03H          ;RADR16/17 waehlt den Datenport
        OR   RAFPRT       ;Grundadresse der RAM-Disk
        LD   C,A
        LD   A,L
        OUT  (RAFPRT+7),A ;L-Adresse
        LD   A,H
        OUT  (RAFPRT+6),A ;H-Adresse
        POP  AF
        RR   A            ;RADR18-20 --> Bit0-2
        RR   A
        AND  07H          ;max. 2048K RAM-Disk
        OUT  (RAFPRT+5),A ;Extended-Adresse
        LD   B,80H        ;128 Byte
        LD   HL,(DMA)
        RET
;
;******************************   Zugriff auf den DPB   ******************************
;
;DPBAKT: DPH des akt. LW merken und Shift-Faktor holen
;DPBSHF: Shift-Faktor holen
;DPBBYT: Byte mit Offset L holen
;OUT: A = Byte (Z --> 0), HL = Adresse des Bytes im DPB
;
DPBAKT: LD   HL,(DPH)     ;zugeordneter DPH --> HL
        LD   (DPH3M),HL   ;Merkzelle DPH
DPBSHF: LD   L,0FH        ;Offset Shift-Faktor
DPBBYT: PUSH DE
        LD   DE,000AH     ;Offset DPB-Adresse im DPH
        LD   H,D          ;H = 0
        PUSH HL
        LD   HL,(DPH3M)   ;Merkzelle DPH
        ADD  HL,DE
        LD   E,(HL)       ;DE = DPB-Adresse
        INC  HL
        LD   D,(HL)
        POP  HL
        ADD  HL,DE        ;HL = DPB + Offset
        POP  DE
        LD   A,(HL)
        OR   A
        RET
;
;
;       READ/WRITE Routinen GIDE + Floppy-Disk
;       --------------------------------------
;
;IN: HL = Adresse RWBYTE
;Bit7 in DRIVE kennzeichnet GIDE-Laufwerke
;
RWGIDE: INC  HL           ;HL --> DRIVE
        SET  7,(HL)       ;GIDE-Kennung setzen
        DEC  HL
RWFLO:  XOR  A
        LD   (RWFEHL),A   ;Fehlerbyte loeschen
        CALL BLKRW
        LD   A,(RWFEHL)   ;Fehlerbyte --> A
        RET
;
;Blocken/Entblocken: Im Puffer DISKP steht immer ein phys. Sektor. Geaenderte
;Daten werden erst beim Wechsel des Sektors oder bei Directory-Zugriffen
;(Schreibtyp 1) auf den Datentraeger geschrieben.
;
BLKRW:  LD   C,(HL)       ;RWBYTE: 04 = Lesen; 06 = Schreiben
        CALL DPBAKT
        LD   A,C
        CP   06H
        LD   A,01H        ;1 = Lesen
        JR   NZ,BLKRW1
        XOR  A            ;0 = Schreiben
BLKRW1: LD   (RDFLAG),A
        CALL DPBSHF
        LD   B,A          ;Shift-Faktor
        LD   HL,(SECTOR)
BLKRW2: SRL  H            ;HL = Record-Nr. / 2^B
        RR   L
        DJNZ BLKRW2
        LD   (PHYSEC),HL
        LD   HL,PUFOK
        LD   A,(HL)
        LD   (HL),01H     ;Puffer ist ab jetzt belegt
        OR   A
        JR   Z,BLKLES     ;war leer --> Sektor lesen
        LD   A,(DRIVE)    ;gleiches LW, ...
        LD   HL,DRV2
        CP   (HL)
        JR   NZ,BLKFLS
        LD   HL,(TRK2)    ;... gleiche Spur ...
        LD   DE,(TRACK)
        SBC  HL,DE
        JR   NZ,BLKFLS
        LD   HL,(SEC2)    ;... und gleicher phys. Sektor?
        LD   DE,(PHYSEC)
        SBC  HL,DE
        JR   Z,BLKCPY     ;ja, Daten sind schon im Puffer
;
;anderer phys. Sektor: alten Pufferinhalt sichern
;Schlaegt das fehl, wird auch der laufende Zugriff mit Fehler beendet
;
BLKFLS: LD   A,(PUFDTY)   ;Puffer geaendert?
        OR   A
        CALL NZ,PUFSIC    ;ja, zurueckschreiben
        LD   A,(RWFEHL)
        OR   A
        JP   NZ,BLKERR    ;Schreibfehler an das BDOS melden
;
;neuen phys. Sektor in den Puffer lesen (auch vor dem Schreiben)
;
BLKLES: LD   HL,DRIVE
        LD   DE,DRV2      ;Kopie von DRIVE, TRACK, SECTOR, DMA, DPH
        LD   BC,9         ;9 Bytes kopieren
        LDIR
        LD   HL,(PHYSEC)
        LD   (SEC2),HL    ;phys. Sektor-Nr. statt Record-Nr.
        CALL PUFRD
        XOR  A
        LD   (PUFDTY),A   ;Puffer ist unveraendert
;
;Record im Puffer adressieren: HL = DISKP + (Record AND Maske) * 128
;
BLKCPY: CALL DPBSHF
        INC  HL           ;HL --> Maske
        LD   A,(SECTOR)
        AND  (HL)         ;Record-Nr. im phys. Sektor
        RRA               ;* 128: Bit0 --> CY
        LD   H,A
        LD   A,00H
        RRA               ;CY --> Bit7 von L
        LD   L,A
        LD   DE,DISKP
        ADD  HL,DE
        LD   DE,(DMA)
        LD   A,(RDFLAG)
        OR   A            ;Lesen?
        JR   NZ,BLKMOV    ;ja: Puffer --> DMA
        INC  A
        LD   (PUFDTY),A   ;Schreiben: Puffer ist geaendert
        EX   DE,HL        ;DMA --> Puffer
BLKMOV: LD   BC,0080H     ;128 Byte
        LDIR
        LD   A,(RWFEHL)   ;phys. Fehler aufgetreten?
        OR   A
        JR   NZ,BLKERR
        LD   A,(WRTYP)
        DEC  A            ;Schreibtyp 1 = Directory?
        RET  NZ           ;nein, fertig (Rueckschreiben erfolgt spaeter)
        LD   (PUFDTY),A   ;Puffer gilt als gesichert
        CALL PUFWR        ;Directory sofort schreiben
        LD   A,(RWFEHL)
        OR   A
        RET  Z
;
;Fehler: Pufferinhalt verwerfen, damit er nicht spaeter geschrieben wird
;
BLKERR: XOR  A
        LD   (PUFDTY),A   ;nicht zurueckschreiben
        LD   (PUFOK),A    ;Puffer ungueltig
        RET
;
;geaenderten Puffer zurueckschreiben und Fehler sofort anzeigen, da der Fehler
;zu einem frueheren Zugriff gehoert (evtl. anderes LW),   OUT: RWFEHL
;
PUFSIC: XOR  A
        LD   (RWFEHL),A
        CALL PUFWR
        LD   A,(RWFEHL)
        OR   A
        RET  Z            ;in Ordnung
        LD   A,(DRV2)     ;LW des Puffers
        AND  7FH          ;ohne GIDE-Kennung
        ADD  A,'A'
        LD   (TXTSFL),A
        LD   HL,TXTSFE
        JP   OUTTXT
;
TXTSFE: DEFB 0DH,0AH
        DEFM "Schreibfehler LW "
TXTSFL: DEFM "?:"         ;hier wird der LW-Buchstabe eingetragen
        DEFB 0DH,0AH,0
;
;phys. Sektor schreiben (PUFWR) bzw. lesen (PUFRD), Puffer = DISKP
;
PUFWR:  LD   A,06H        ;06 = Schreiben
        DEFB 21H          ;LD HL,043EH -> 21 3E 04
PUFRD:  LD   A,04H        ;04 = Lesen (bei PUFWR wirkungslos)
        LD   (MERKRW),A
        LD   HL,DISKP
        LD   (DMA2),HL    ;Pufferadresse statt DMA-Adresse
        LD   HL,DRV2
        LD   DE,DRV3
        LD   BC,9         ;9 Bytes kopieren
        LDIR
        LD   A,(DRV3)
        RLA               ;Bit7 = GIDE-Kennung --> CY
        JP   C,GIDERW     ;GIDE
        LD   A,(TRK3+1)   ;HWT von Spur und Sektor ...
        LD   HL,SEC3+1
        OR   (HL)
        JP   NZ,FDCERR    ;... muessen 0 sein, sonst Fehler
;
;FDC-Befehlsblock aus dem DPB aufbauen (B = 0, C = 0 nach LDIR)
;
        CALL DPBSHF
        LD   (CMDLEN),A   ;N: Sektorlaenge = 128 * 2^N
        LD   A,80H        ;DTL wird vom FDC nur bei N = 0 ausgewertet
        LD   (CMDDTL),A
        INC  HL
        INC  HL
        LD   A,(HL)       ;Sektoren je Spur und Seite
        LD   (CMDEOT),A
        LD   A,(SEC3)
        CP   (HL)         ;Sektor auf Seite 0?
        JR   C,FDCPA1
        SUB  (HL)         ;nein, Seite 1
        LD   BC,0104H     ;B = Kopf 1, C = Kopfbit (Bit2)
FDCPA1: INC  A            ;Sektoren zaehlen ab 1
        LD   (CMDSEC),A
        INC  HL
        LD   A,(HL)       ;GPL aus dem DPB
        LD   (CMDGPL),A
        INC  HL
        LD   A,(TRK3)
        LD   (CMDCYL),A
        INC  HL
        LD   A,(HL)       ;LW-Nr.
        OR   C            ;+ Kopfbit
        LD   (CMDHDS),A
        LD   A,B
        LD   (CMDHED),A
        INC  HL           ;HL --> Modusbyte
        LD   A,(MERKRW)
        LD   D,05H        ;05 = FDC-Befehl WRITE DATA
        CP   06H
        JR   Z,FDCPA2
        LD   D,06H        ;06 = FDC-Befehl READ DATA
FDCPA2: LD   A,(HL)
        AND  40H          ;MFM-Bit
        OR   D
        LD   (CMDRW),A
        INC  HL
        INC  HL           ;HL --> SPECIFY-Parameter
        LD   DE,SPECTB
        LD   BC,2
        LDIR
;
;bis zu 2 * 2 Versuche, dazwischen Spur 0 anfahren
;
        LD   C,02H
FDCWH1: LD   B,02H
FDCWH2: PUSH BC
        CALL FDCRW
        POP  BC
        RET  C            ;Abbruch, keine Wiederholung
        OR   A
        RET  Z            ;in Ordnung
        DJNZ FDCWH2
        DEC  C
        RET  Z            ;endgueltiger Fehler, A = 0FFH
        PUSH BC
        CALL RECAL        ;Kopf neu ausrichten
        POP  BC
        JR   NC,FDCWH1
        RET               ;Abbruch (RWFEHL ist noch gesetzt)
;
;ein phys. Lese-/Schreibversuch
;OUT: A = 0  --> in Ordnung,  A = 0FFH --> Fehler
;     CY = 1 --> Abbruch: FDC antwortet nicht, Zeitueberschreitung oder ^C
;
FDCRW:  CALL MOTON        ;Motor ein, LW bereit?
        JR   C,FDCABB
        LD   A,03H        ;FDC-Befehl SPECIFY
        LD   B,02H        ;2 Parameter
        LD   HL,SPECTB    ;SPECIFY-Parameter
        OUT  (DFDC),A     ;Datenport FDC
        CALL FDCOUT       ;Parameter senden
        CALL NC,SEEK      ;Spur anfahren
        JR   C,FDCABB
        JR   NZ,FDCERR    ;SEEK-Fehler
        LD   HL,0040H     ;64 * 2^(N+1) = Sektorlaenge
        LD   A,(CMDLEN)
        INC  A
FDCRW1: ADD  HL,HL
        DEC  A
        JR   NZ,FDCRW1
;
;Schleifenzaehler fuer RW: E = Bytes im 1. Durchlauf (0=256), D = Durchlaeufe
;
        DEC  HL
        INC  H
        INC  L
        PUSH HL
        LD   HL,(DMA3)    ;Pufferadresse
        PUSH HL
        LD   A,(CMDRW)
        LD   C,A
        LD   B,09H        ;Befehl mit 9 Bytes
        RRCA              ;05 (Schreiben) --> CY = 1
        LD   A,51H
        ADC  A,A          ;A = 0A2H + CY
        LD   (MODE0),A    ;A2 --> INI
        LD   (MODE1),A    ;A3 --> OUTI
        PUSH BC
        CALL MOTON        ;braucht freigegebene Interrupts, daher vor DI
        POP  BC
        DI
        CALL NC,FDCCM1    ;READ/WRITE an den FDC senden
        POP  HL           ;HL = Pufferadresse
        POP  DE           ;D, E = Zaehler
        JR   C,FDCRW2
        LD   B,E
        LD   C,DFDC       ;Datenport FDC
        CALL RW           ;FDC RW-Routine
FDCRW2: EI
        CALL NC,RDRES     ;Ergebnisphase
        JR   C,FDCABB
        LD   HL,FDCRES
        LD   A,(HL)
        AND  0C0H         ;ST0: Bit6/7 = 0 --> in Ordnung
        JR   Z,FDCEND
FDCERR: LD   A,0FFH       ;Fehler
FDCEND: LD   (RWFEHL),A
        OR   A
        RET
;
FDCABB: LD   A,0FFH       ;Abbruch
        LD   (RWFEHL),A
        SCF
        RET
;
;Der FDC liefert 7 Bytes: ST0,ST1,ST2,C,H,R,N
;OUT: CY = 1 --> FDC antwortet nicht
;
RDRES:  LD   B,07H        ;7 Ergebnisbytes
        LD   HL,FDCRES
RDRES1: CALL RBYTE
        RET  C
        LD   (HL),A
        INC  HL
        DJNZ RDRES1
        RET
;
;Spur 0 anfahren, bei Bedarf 2 mal (der FDC gibt max. 77 Schritte aus)
;OUT: Z --> in Ordnung, CY --> Abbruch
;
RECAL:  LD   BC,0207H     ;Befehl RECALIBRATE, 2 Bytes
        CALL FDCCMD
        CALL NC,SENSE
        RET  C
        RET  Z
        LD   BC,0207H     ;2. Versuch
        CALL FDCCMD
        RET  C
        JR   SENSE
;
;Zylinder CMDCYL anfahren,   OUT: Z --> in Ordnung, CY --> Abbruch
;
SEEK:   LD   A,(CMDCYL)
        OR   A
        JR   Z,RECAL      ;Zylinder 0 --> RECAL
        LD   BC,030FH     ;Befehl SEEK, 3 Bytes
        CALL FDCCMD
        RET  C
;
;Ende der Kopfbewegung abwarten,   OUT: Z --> in Ordnung, CY --> Abbruch
;
SENSE:  LD   DE,SEEKZT    ;max. Anzahl der Abfragen
SENSE1: LD   BC,0108H     ;Befehl SENSE INTERRUPT STATUS, 1 Byte
        CALL FDCCMD
        CALL NC,RBYTE     ;ST0
        RET  C
        LD   B,A
        LD   (FDCRES),A
        CP   80H          ;80H = ungueltiger Befehl, kein weiteres Byte
        CALL NZ,RBYTE     ;PCN holen (setzt CY neu)
        RET  C
        BIT  5,B          ;SEEK Ende?
        JR   NZ,SENSE2
        DEC  DE
        LD   A,D
        OR   E
        JR   NZ,SENSE1
        SCF               ;Zeitueberschreitung
        RET
SENSE2: LD   A,B
        AND  0F0H
        XOR  20H          ;A = 0, wenn SEEK fehlerfrei beendet
        RET
;
;FDC-Befehl senden,   IN: C = Befehlsbyte, B = Anzahl der Bytes
;OUT: CY --> Abbruch (auch bei FDCCM1 und FDCOUT)
;
FDCCMD: PUSH BC
        CALL MOTON        ;Motor ein, LW bereit?
        POP  BC
        RET  C
FDCCM1: LD   HL,CMDBYT
        LD   (HL),C       ;Befehlsbyte in den Befehlsblock
;
;B Bytes ab HL an den FDC senden
;
FDCOUT: LD   C,DFDC       ;Datenport FDC
        PUSH DE
FDCOU1: LD   DE,1FFFH
FDCOU2: LD   A,E
        OR   D
        JR   Z,FDCOU3     ;Abbruch nach 8192 Versuchen
        IN   A,(CFDC)     ;Lese Hauptstatusregister
        AND  0C0H
        CP   80H          ;FDC bereit zum Schreiben?
        DEC  DE
        JR   NZ,FDCOU2    ;noch nicht bereit
        OUTI              ;1 Byte --> FDC
        JR   NZ,FDCOU1    ;Wdhlg., bis B=0
        OR   A            ;CY = 0, OUTI kann CY veraendern
        POP  DE
        RET
FDCOU3: LD   B,00H        ;OUT: B = 0
        SCF               ;Zeitueberschreitung
        POP  DE
        RET
;
;1 Byte vom FDC lesen,   OUT: A = Byte,  CY = 1 --> Zeitueberschreitung
;
RBYTE:  PUSH HL           ;1 Byte lesen
        LD   HL,1FFFH
RBYTE1: LD   A,L
        OR   H
        LD   A,0C0H       ;Wert bei Abbruch
        JR   Z,RBYTE2     ;Abbruch nach 8192 Versuchen
        IN   A,(CFDC)     ;Lese Hauptstatusregister
        AND  0C0H
        CP   0C0H         ;FDC bereit zum Lesen?
        DEC  HL
        JR   NZ,RBYTE1    ;noch nicht bereit
        IN   A,(DFDC)     ;1 Byte vom FDC lesen --> A
        POP  HL
        RET               ;CY = 0 durch CP 0C0H
RBYTE2: SCF
        POP  HL
        RET
;
;Reste eines abgebrochenen Befehls (Ergebnisbytes) aus dem FDC lesen
;
FDCCLR: LD   B,0          ;max. 256 Versuche
FDCCL1: IN   A,(CFDC)     ;Lese Hauptstatusregister
        BIT  4,A          ;Befehl noch aktiv?
        RET  Z            ;nein, der Normalfall
        AND  0C0H
        CP   0C0H         ;FDC bereit zum Lesen?
        JR   NZ,FDCCL2
        IN   A,(DFDC)     ;Byte verwerfen
FDCCL2: DJNZ FDCCL1
        RET
;
;
;       FDC READ/WRITE Routine
;       ----------------------
;
;IN: HL = Puffer, C = Datenport, B = Bytes 1. Durchlauf, D = Durchlaeufe
;INI/OUTI wird vorher in MODE0 und MODE1 eingetragen
;
;Beim Warten auf das 1. Byte sind Interrupts der CTC erlaubt. Liefert der FDC
;nichts (z.B. weil sich die Diskette nicht dreht), bricht ISRCTC nach Ablauf
;von CTCCNT ueber RWABBR ab. Ein Zaehler in der Schleife RW01 waere zu langsam.
;OUT: CY = 1 --> Abbruch
;
RW:     LD   A,(LATPU)
        SET  1,A
        OUT  (LATCH),A    ;WAIT-Freigabe
        LD   A,03H
        OUT  (PIOAC),A    ;Tastatur-Interrupt sperren
        LD   (RWWART),A   ;Abbruch durch ISRCTC erlauben (<> 0)
        EI
RW01:   IN   A,(CFDC)     ;Lese Hauptstatusregister
        RLCA
        JR   NC,RW01      ;FDC noch nicht bereit
        DEFB 0EDH         ;ED A2 = INI
MODE0:  DEFB 0A2H         ;ED A3 = OUTI
        DI                ;(gleiche Laufzeit wie vorher NOP)
RW02:   OUT  (FLWAIT),A   ;WAIT bis Interrupt FDC
        NOP
        DEFB 0EDH         ;ED A2 = INI
MODE1:  DEFB 0A2H         ;ED A3 = OUTI
        JP   NZ,RW02      ;bis 256 Byte uebertragen sind
        DEC  D            ;naechste 256 Byte
        JP   NZ,RW02
        OR   A            ;CY = 0
RWTC:   LD   A,(LATPU)
        SET  4,A          ;Terminal Count
        OUT  (LATCH),A    ;TC + WAIT-Sperrung
        LD   A,0          ;CY nicht veraendern!
        LD   (RWWART),A
        LD   A,83H
        OUT  (PIOAC),A    ;Tastatur-Interrupt wieder freigeben
        RET
;
RWABBR: SCF               ;Einsprung aus ISRCTC: Zeitueberschreitung
        JR   RWTC
;
;Motor des angeforderten Floppy-LW einschalten, Hochlauf und Ready abwarten
;CTCCNT zaehlt per Interrupt mit 32,8 ms (2 MHz) bzw. 16,4 ms (4 MHz) herunter
;
;OUT: CY = 1 --> FDC antwortet nicht oder Abbruch mit ^C
;
MOTON:  EI                ;ohne Interrupts zaehlt CTCCNT nicht
        LD   HL,FDDAKT    ;zuletzt benutztes LW
        LD   A,(CMDHDS)
        AND  03H          ;LW-Nr.
        CP   (HL)         ;gleiches LW wie zuletzt?
        LD   (HL),A
        INC  HL           ;HL --> CTCCNT
        LD   C,(HL)       ;alter Zaehlerstand
        LD   (HL),48H     ;Motor-Nachlauf neu starten
        PUSH AF
        CALL MOTEIN       ;Motor einschalten
        POP  AF
        JR   NZ,MOTHL     ;anderes LW --> Hochlauf abwarten
        LD   A,C
        AND  A            ;lief der Motor noch?
        JR   NZ,DRVRDY    ;ja, kein Hochlauf noetig
MOTHL:  LD   A,12H        ;48H / 4
        CP   (HL)         ;CTCCNT schon auf 12H gefallen?
        JR   C,MOTHL      ;nein, weiter warten
;
;auf "Ready" warten. Immer wenn CTCCNT abgelaufen ist (ISRCTC hat dann den Motor
;abgeschaltet), "DISC?" ausgeben und den Motor wieder einschalten
;
DRVRDY: LD   A,(HL)       ;Wartezeit abgelaufen?
        AND  A
        JR   NZ,DRVRD1
        LD   (HL),48H     ;Wartezeit neu starten
        PUSH BC
        PUSH HL
        CALL MOTEIN       ;Motor wieder einschalten
        LD   HL,DISCTX    ;Text "DISC?"
        CALL OUTTXT
        LD   A,(ZEIPUF)   ;Taste gedrueckt?
        OR   A
        CALL NZ,CONIN     ;ja, Zeichen holen
        POP  HL
        POP  BC
        CP   03H          ;^C?
        SCF
        RET  Z            ;ja, Abbruch mit CY = 1
DRVRD1: PUSH BC
        PUSH HL
        CALL FDCCLR       ;Reste eines abgebrochenen Befehls loeschen
        LD   BC,0204H     ;Befehl SENSE DRIVE STATUS, 2 Bytes
        CALL FDCCM1
        CALL NC,RBYTE     ;ST3
        POP  HL
        POP  BC
        RET  C            ;FDC antwortet nicht
        BIT  5,A          ;LW bereit?
        JR   Z,DRVRDY
        LD   (HL),90H     ;Motor-Nachlauf (4,7 s bei 2 MHz)
        RET               ;CY = 0
;
;Motor des LW aus CMDHDS einschalten,   HL, BC und DE bleiben erhalten
;
MOTEIN: PUSH HL
        LD   HL,LATPU
        LD   A,(CMDHDS)
        RRCA              ;LW-Nr. Bit0 --> CY
        JR   C,MOTEI1
        SET  0,(HL)       ;Floppy-LW 0 (und 2): Motor an
        JR   MOTEI2
MOTEI1: SET  3,(HL)       ;Floppy-LW 1 (und 3): Motor an
MOTEI2: LD   A,(HL)
        OUT  (LATCH),A
        POP  HL
        RET
;
DISCTX: DEFM ' DISC? ^C'
        DEFB 8,8,8,8,8,8,8,8,8  ;Cursor zurueck auf Textanfang
        NOP               ;Textende
;
;
; Interrupteinsprung von CTC Kanal 3
;
ISRCTC: PUSH AF           ;DI kann wegbleiben
        LD   A,(CTCCNT)   ;CTC-Zusatzzaehler lesen
        AND  A
        JR   Z,ISRCTE     ;bei "0", die Fkt. beenden
        ;Beim Start von HRCPM wird CTCCNT per Interrupt von 255 auf 0 heruntergezaehlt.
        ;--> verzoegerte Steuerung von LATPU und LATCH
        DEC  A
        LD   (CTCCNT),A
        JR   NZ,ISRCTE
        PUSH HL           ;Bei 2 MHz CPU-Takt wird nach 8 Sekunden diese Stelle erreicht
        LD   HL,LATPU
        RES  0,(HL)       ;Floppy-LW 0: Motor aus
        RES  3,(HL)       ;Floppy-LW 1: Motor aus
        LD   A,(HL)
        OUT  (LATCH),A    ;Latch auf dem Floppy-Controller ruecksetzen
        LD   A,(RWWART)   ;wartet RW noch auf den FDC?
        OR   A
        JR   NZ,ISRABB    ;ja, abbrechen
        POP  HL
ISRCTE: POP  AF
INTEND: EI                ;ist zusaetzlich Einsprungpunkt fuer nicht genutzte Interrupts
        RETI
;
ISRABB: POP  HL           ;Ruecksprung nach RWABBR statt in die Schleife RW01
        POP  AF
        LD   HL,RWABBR
        EX   (SP),HL
        RETI              ;Interrupts bleiben gesperrt
;
;-------------  R/W GIDE HW  -----------------------------------------------------------

;IN: DRV3, TRK3, SEC3, DMA3, MERKRW
;OUT: RWFEHL = 0 --> in Ordnung, 0FFH --> Fehler oder Zeitueberschreitung
;
GIDERW: CALL GIDBSY       ;warten, bis die HDD bereit ist
        JP   C,FDCERR
        LD   L,19H        ;Offset Sektoren/Spur
        CALL DPBBYT
        LD   C,A          ;BC = Sektoren/Spur
        LD   HL,(SEC3)
        INC  HL           ;phys. Sektor-Nr. + 1
        XOR  A
        LD   B,A
GIDHD1: INC  A            ;Kopf-Nr. + 1
        SBC  HL,BC        ;Sektoren einer Spur abziehen
        JR   Z,GIDHD2
        JR   NC,GIDHD1
GIDHD2: ADD  HL,BC        ;HL = Sektor-Nr. (1 - 32)
        DEC  A            ;A = Kopf-Nr.
        LD   D,A
        LD   E,L
        LD   L,11H        ;Offset Grundwert Drive/Head
        CALL DPBBYT
        OR   D            ;Kopf-Nr. einblenden
        OUT  (GIDDHD),A   ;Drive and Head
        LD   A,E
        OUT  (GIDSEC),A   ;Sector Number
        INC  HL
        LD   E,(HL)       ;DE = 1. Zylinder der Partition
        INC  HL
        LD   D,(HL)
        LD   HL,(TRK3)
        ADD  HL,DE        ;+ Spur = phys. Zylinder
        LD   A,L
        OUT  (GIDCYL),A   ;Cylinder Low
        LD   A,H
        OUT  (GIDCYH),A   ;Cylinder High
        LD   A,01H
        OUT  (GIDCNT),A   ;Sector Count
        LD   A,(MERKRW)
        CP   06H
        JR   Z,GIDWR      ;6 = schreiben
;
;  GIDE lesen 1 Sektor = 512 Bytes nach Puffer
;
        LD   A,20H        ;Read Sector
        OUT  (GIDCMD),A   ;Command / Status
        CALL GIDDRQ       ;auf Daten warten
        JP   C,FDCERR
        LD   HL,(DMA3)
        LD   BC,GIDDAT    ;B = 0 (counter), C = I/O address (Data Register)
        INIR
        INIR              ;512 bytes gesamt lesen
        JR   GIDEND
;
;  GIDE schreiben 1 Sektor = 512 Bytes von Puffer
;
GIDWR:  LD   A,30H        ;Write Sector
        OUT  (GIDCMD),A   ;Command / Status
        CALL GIDDRQ       ;warten, bis Daten angenommen werden
        JP   C,FDCERR
        LD   HL,(DMA3)
        LD   BC,GIDDAT    ;B = 0 (counter), C = I/O address (Data Register)
        OTIR
        OTIR              ;512 bytes gesamt schreiben
;
GIDEND: CALL GIDBSY       ;Befehlsende abwarten
        JP   C,FDCERR
        IN   A,(GIDCMD)   ;Command / Status
        AND  0A9H         ;10101001b - BSY, Schreibfehler (DF), DRQ oder ERR?
        JP   Z,FDCEND     ;nein: in Ordnung, RWFEHL = 0
        JP   FDCERR
;
;Warten, bis BSY = 0 ist,   OUT: C = Status,  CY = 1 --> Zeitueberschreitung
;max. ca. 30 s bei 4 MHz (Anlaufzeit einer HDD), 60 s bei 2 MHz. Bleibt der
;Status 0FFH (keine GIDE vorhanden), Abbruch nach 0,8 s bzw. 1,6 s
;
GIDBSY: LD   B,25H        ;37 Durchlaeufe zu je 0,8 s (4 MHz)
        LD   DE,0000H
GIDBS1: IN   A,(GIDCMD)   ;Command / Status
        LD   C,A
        RLA               ;BSY (Bit7) --> CY
        RET  NC           ;fertig
        DEC  DE
        LD   A,D
        OR   E
        JR   NZ,GIDBS1
        INC  C            ;Status 0FFH?
        JR   Z,GIDBS2     ;ja, keine GIDE vorhanden
        DJNZ GIDBS1
GIDBS2: SCF
        RET
;
;Warten auf DRQ,   OUT: CY = 1 --> Fehler oder Zeitueberschreitung
;
GIDDRQ: LD   HL,0000H     ;max. 65536 Versuche (ca. 2 s bei 4 MHz)
GIDDR1: CALL GIDBSY
        RET  C
        BIT  3,C          ;DRQ?
        RET  NZ           ;ja, CY = 0
        LD   A,C
        AND  21H          ;Fehler (DF oder ERR)?
        JR   NZ,GIDBS2
        DEC  HL
        LD   A,H
        OR   L
        JR   NZ,GIDDR1
        JR   GIDBS2
;
;-----------------  ENDE GIDE HW  ------------------------------------------
;
;Stackbereiche: Die Texte sind nur Fuellbytes und werden vom Stack
;ueberschrieben. Der jeweilige Stack waechst von der Marke nach unten.
;
        DEFM "CONIN-ZBIOS-STACK==26BYTES"  ;Stack CONIN (52 Byte)
        DEFM "CONIN-ZBIOS-STACK==26BYTES"
CINSP:  DEFM "CONOUT-STACK_CONOUT-STACK_CONOUT-STACK"  ;Stack CONOUT (37 Byte)
COUTSP: DEFM "ZBIOS(C)ML-SOFT 2003 & AC1-BIOS(C)HR 2011"  ;Stack BOOT / WBOOT (40 Byte)
CPMSTK: NOP
;
;******************************  Ende CP/M-Stack  ******************************
;
;******************************   Merkzellen   ******************************
;
COLOR:  DEFB 0            ;Merkzelle aktuelle BWS-Farbe (0=Monochrom)
COLO1:  DEFB 0            ;aktuelle Farbe ohne invers und intensiv
COLO2:  DEFB 0            ;Farbe fuer Monitor und CP/M Warmstart
;
RAFTRK: DEFB 0            ;RAM-Disk: akt. Track
RAFSEC: DEFB 0            ;RAM-Disk: akt. Sektor
;
CUFLAG: DEFB 1            ;CUON/CUOFF  KursorFlag
STZ00:  DEFB 0            ;Merkzelle Anz. BS-Steuerzeichen
STZ01:  DEFB 0            ;Merkzelle fuer 1. ESC-Steuerzeichen
STZ02:  DEFB 0            ;dto. 2. Zeichen (muss direkt hinter STZ01 liegen)
;
CHAR:   DEFB 0            ;Merkzelle Zeichen <> Cursor
;
SPCIN:  DEFW 0            ;Merkzelle Stackpointer waehrend CONIN
SPCOUT: DEFW 0            ;Merkzelle Stackpointer waehrend CONOUT
OLDNMI: DEFW 0            ;2 Bytes fuer alten NMI
;
CMDRW:  NOP               ;Merkzelle R/W-Befehlsbyte: 45H = Schreiben, 46H = Lesen
;
;
;FDC-Befehlsblock (9 Bytes, Reihenfolge nicht veraendern!)
;
CMDBYT: NOP               ;Befehlsbyte
CMDHDS: NOP               ;Kopf (Bit2) + LW (Bit0-1)
CMDCYL: NOP               ;C   = Zylinder
CMDHED: NOP               ;H   = Kopf
CMDSEC: NOP               ;R   = Sektor
CMDLEN: NOP               ;N   = Sektorlaenge
CMDEOT: NOP               ;EOT = letzter Sektor der Spur
CMDGPL: NOP               ;GPL = Gap-Laenge
CMDDTL: NOP               ;DTL = Datenlaenge
;
SPECTB: NOP               ;SPECIFY: SRT/HUT
        NOP               ;SPECIFY: HLT/ND
;
;FDDAKT, CTCCNT und LATPU muessen in dieser Reihenfolge stehen (siehe MOTON)
;
FDCRES: DEFS 7,0          ;7 FDC-Ergebnisbytes: ST0,ST1,ST2,C,H,R,N
FDDAKT: NOP               ;zuletzt benutztes Floppy-LW
CTCCNT: DEFB 0            ;CTC-Counter - Zusatzzaehler fuer CTC-Interrupt
LATPU:  DEFB 0            ;Merkzelle FDC-Latch: Bit0=Motor LW0, 1=WAIT, 3=Motor LW1, 4=TC
;
LWFEHL: DEFB 0            ;<> 0: letzter READ/WRITE-Aufruf war fehlerhaft
RWWART: DEFB 0            ;<> 0: RW wartet auf den FDC, Abbruch durch ISRCTC erlaubt
;
;hier beginnt eine Bytefolge fuer Read/Write Operationen
;
;Reihenfolge von RWBYTE bis DPH nicht veraendern!
;
RWBYTE: DEFB 4            ;4 = READ, 6 = WRITE
DRIVE:  DEFB 0            ;LW-Nr., Bit7 = GIDE
TRACK:  DEFW 0            ;akt. Track
SECTOR: DEFW 0            ;akt. Sektor
DMA:    DEFW 0            ;DMA-Adresse
DPH:    DEFW 0            ;akt. DPH
;
;Daten des phys. Sektors im Puffer DISKP
;
DRV2:   DEFB 0            ;9 Bytes Kopie ab DRIVE:
TRK2:   DEFW 0            ;Track
SEC2:   DEFW 0            ;phys. Sektor
DMA2:   DEFW 0            ;DMA-Adresse
        DEFW 0            ;DPH-Adresse
;
;Daten des gerade laufenden phys. Zugriffs
;
DRV3:   DEFB 0            ;9 Bytes Kopie ab DRIVE:
TRK3:   DEFW 0            ;Track
SEC3:   DEFW 0            ;phys. Sektor
DMA3:   DEFW 0            ;DMA-Adresse
DPH3M:  DEFW 0            ;Merkzelle akt. DPH
;
MERKRW: DEFB 4            ;Merkzelle: 4 = READ, 6 = WRITE
PHYSEC: DEFW 0            ;phys. Sektor des angeforderten Records
PUFOK:  DEFB 0            ;1 = Puffer gueltig
PUFDTY: DEFB 0            ;1 = Puffer geaendert, noch nicht geschrieben
RWFEHL: DEFB 0            ;Fehlerbyte: 0 = in Ordnung, 0FFH = Fehler
RDFLAG: DEFB 0            ;1 = Lesen, 0 = Schreiben
WRTYP:  DEFB 0            ;Schreibtyp vom BDOS: 0=normal, 1=Directory, 2=neuer Block
;
DISKP:  DEFS 1024,0       ;HW-Sektor Puffer aller LW (1k max. fuer FDD)
DIRBF:  DEFS 128,0        ;1 REC Puffer fuer Directory
ALL00:  DEFS 128,0        ;2048k(max.) / 2k / 8 = 128
ALL01:  DEFS 50,0         ;390 Bloecke / 8 = 49
ALL02:  DEFS 248,0        ;1984 Bloecke / 8 = 248
ALL03:  DEFS 128,0        ;1024 Bloecke / 8 = 128
ALL04:  DEFS 128,0        ;1024 Bloecke / 8 = 128
ALL05:  DEFS 50,0         ;320 Bloecke / 8 = 40
ALL06:  DEFS 50,0         ;400 Bloecke / 8 = 50
CHK01:  DEFS 32,0         ;128 DIR-Eintraege / 4 = 32
CHK05:  DEFS 32,0         ;dto.
CHK06:  DEFS 32,0         ;dto.
;
        DEFM "BIOS-Ende"  ;nur fuer Frieder zur Info
;
;
;Interrupt-Tabelle (IM 2, I = 0FFH)
;
IVCTC0  EQU  0FF80H       ;Interrupt-Einsprungpunkt CTC Kanal 0
IVCTC1  EQU  0FF82H       ;Interrupt-Einsprungpunkt CTC Kanal 1
IVCTC2  EQU  0FF84H       ;Interrupt-Einsprungpunkt CTC Kanal 2
IVCTC3  EQU  0FF86H       ;Interrupt-Einsprungpunkt CTC Kanal 3
IVPIO1  EQU  0FF88H       ;Interrupt-Einsprungpunkt Nr.1 PIO1A
;
;******************************   PortAdressen   ******************************
;
CTC0    EQU  00H          ;CTC Kanal 0
CTC1    EQU  01H          ;CTC Kanal 1
CTC2    EQU  02H          ;CTC Kanal 2
CTC3    EQU  03H          ;CTC Kanal 3
;
PIOAD   EQU  04H          ;PIO_A-Daten
PIOBD   EQU  05H          ;PIO_B-Daten
PIOAC   EQU  06H          ;PIO_A-Control
;
MODPRT  EQU  1EH          ;CP/M - Umschalter
;
GIDDAT  EQU  88H          ;GIDE Data Register
GIDCNT  EQU  8AH          ;GIDE Sector Count
GIDSEC  EQU  8BH          ;GIDE Sector Number
GIDCYL  EQU  8CH          ;GIDE Cylinder Low
GIDCYH  EQU  8DH          ;GIDE Cylinder High
GIDDHD  EQU  8EH          ;GIDE Drive and Head
GIDCMD  EQU  8FH          ;GIDE Command/Status
;
        .DEPHASE
        END
;
