# REPERTI — terza review della PR 6

Testa recensita: `6502079`. I numeri di riga sono quelli di `6502079`.
Livelli di prova: 1 lettura; 2 sorgente o manuale di VirtualBox 7.2.22;
3 simulatore; 4 network namespace; 5 QEMU.

## T01 — [minore] Con `main` attuale, il messaggio per `lab-arch` mancante rimanda a un laboratorio che non la usa più (riapre in parte R05)

- **Dove:** `lab/networking/crea-banco.sh:51-55`.
- **Livello:** 3 (simulatore) e 1 (lettura di `main`).
- **Prova:** `log/T101.log`, sez. D. Con `lab-arch` tolta, `make rete-crea` stampa:

  ```
  Manca la VM di partenza 'lab-arch'.
    è una VM del laboratorio port scanner (studio/lezioni/laboratorio-port-scanner.md)
  ```

  Alla base della PR (`ce0e565`) il laboratorio port scanner usava `lab-rocky` e
  `lab-arch`. Su `main` attuale (`a0395d5`, commit `205b482` e `181dc04`) usa
  `lab-rocky` e una Debian minimal, attraverso i cloni `rock_clone` e `deb_clone`
  («Il target è una Debian minimal su richiesta del tutor, al posto di `lab-arch`»).
  `lab-arch` nasce in `studio/lezioni/laboratorio-installazione-arch.md:56`,
  `lab-rocky` in `laboratorio-installazione-rocky.md`.
- **Smentita tentata:** il messaggio è giusto alla base della PR, e il merge di
  prova è pulito (`log/T002.log`). Ma il merge porta in `main` il testo nuovo
  del port scanner insieme al kit: dopo il merge il rimando è sbagliato.
- **Effetto:** chi ha perso `lab-arch` apre il port scanner e non trova come
  crearla. R05 è corretto nella sostanza (niente più Debian per Arch), ma il
  rimando va aggiornato.
- **Proposta:** rimandare al laboratorio d'installazione, per VM:

  ```diff
  -      echo "  è una VM del laboratorio port scanner (studio/lezioni/laboratorio-port-scanner.md)" >&2
  +      case "$base" in
  +        "$CLIENT_BASE") echo "  si crea con studio/lezioni/laboratorio-installazione-arch.md" >&2 ;;
  +        "$SERVER_BASE") echo "  si crea con studio/lezioni/laboratorio-installazione-rocky.md" >&2 ;;
  +      esac
  ```

  Alternativa: rimandare alla tabella del banco in `00-percorso.md` (righe 18-22),
  che dice da quale VM nasce ogni clone. Scelgo i laboratori: sono il punto in
  cui la VM si crea davvero.
