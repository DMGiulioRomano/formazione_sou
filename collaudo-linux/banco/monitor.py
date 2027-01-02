"""monitor.py SOCKET COMANDO: manda un comando al monitor di QEMU e aspetta che finisca.

Esce 1 se il monitor risponde qualcosa che comincia con «Error».
"""
import socket
import sys

PRONTO = b"(qemu) "


def leggi(s):
    dati = b""
    while not dati.endswith(PRONTO):
        pezzo = s.recv(65536)
        if not pezzo:
            sys.exit("il monitor ha chiuso la connessione")
        dati += pezzo
    return dati[: -len(PRONTO)].decode(errors="replace")


s = socket.socket(socket.AF_UNIX)
s.settimeout(600)
s.connect(sys.argv[1])
leggi(s)
s.sendall(sys.argv[2].encode() + b"\n")
righe = leggi(s).replace("\r", "").split("\n")[1:]  # la prima è l'eco del comando
testo = "\n".join(righe).strip()
if testo:
    print(testo)
sys.exit(any(r.startswith("Error") for r in righe))
