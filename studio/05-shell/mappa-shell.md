---
tags:
  - shell
  - mappa
aliases:
  - Shell
---
# Shell

La shell come ambiente di lavoro.

- [[tipi-di-shell|Tipi di shell e su]] — login/non login, interattiva, `su` vs `su -`
- [[variabili-opzioni|Variabili e opzioni della shell]] — `export`, `unset`, `set`, `shopt`
- [[path|PATH]] — la variabile PATH e la deduplicazione in zsh
- [[redirezione-pipe|Redirezione e pipe]] — stdin, stdout, stderr e `|`
- [[file-descriptor|File descriptor]] — i canali numerati di un processo
- [[pipe|Come funziona una pipe]] — buffer del kernel, backpressure, `SIGPIPE`
- [[while-read|Leggere righe con while read]] — `read`, il ciclo e un esempio completo
- [[aritmetica|Aritmetica nella shell]] — interi a 64 bit, troncamento, overflow, bit, `(( ))` e `set -e`, decimali con `awk` e `bc`
- [[condizioni-modelli|Condizioni, modelli e trappole]] — `[` e `[[`, glob, eccezioni di `set -e`, here-string
- [[nss-utenti|Da dove vengono gli utenti]] — NSS, `nsswitch.conf`, LDAP e SSSD, `getent`
- [[eseguire-uno-script|Eseguire uno script]] — shebang, `execve`, `bash x.sh` contro `./x.sh`, perché `./`
- [[alias-history|Alias e history]] — alias, `type`, cronologia
- [[debug-script|Fare debug di uno script]] — chi stampa l'errore, `bash -x`, `shellcheck`

---

↑ [[00-home|Home]]
