---
tags:
  - lezione
  - ruby
  - vagrant
aliases:
  - Lezione — Ruby per leggere un Vagrantfile
---
# Lezione — Ruby per leggere un Vagrantfile

Il `Vagrantfile` è un programma Ruby. Questa lezione copre solo la sintassi che ci compare, per capire ogni riga invece di copiarla. Si inserisce dentro la [[lezione-vagrant|lezione su Vagrant]], prima del passo 2.

## Come si lavora

Vale la «Modalità lezione»: prima la domanda, poi la spiegazione, poi il comando. I riquadri **Spiegazione** restano chiusi finché non ho risposto. Nessuna VM: si scrivono piccoli file `.rb` sul Mac e si lanciano nella sessione registrata.

```bash
mkdir -p ~/prove-ruby && cd ~/prove-ruby
ruby -v
```

Sul Mac ci sono due Ruby: quello di sistema (2.6.10), che usiamo qui, e quello che Vagrant porta con sé (3.3.8), con cui legge il `Vagrantfile`. Gli esempi sono stati provati con tutti e due il 2026-12-29: cambia solo il testo di alcuni errori.

## La mappa

| # | Passo | Nel Vagrantfile |
|---|---|---|
| 1 | Variabili e stringhe | `"bento/rockylinux-9"` |
| 2 | Oggetti, metodi e il punto | `config.vm` |
| 3 | L'assegnazione che è un metodo | `config.vm.box = …` |
| 4 | Parentesi facoltative, simboli e hash | `network "forwarded_port", guest: 22` |
| 5 | I blocchi | `do \|config\| … end` |
| 6 | Un Vagrant finto | tutto il file |
| 7 | Cicli e here-doc | più macchine, script nel file |

Stato: 1 ✅, 2 ✅, 3 ✅, 4 ✅, 5 ✅, 6 ✅, 7 ✅

---

## 1. Variabili e stringhe

```ruby
nome = "uno"
puts "ciao #{nome}"
puts 'ciao #{nome}'
```

**Domanda.** Che cosa stampano le due righe `puts`? Pensa agli apici in Bash.

> [!note]- Spiegazione
> - `puts` è *put string*, «metti fuori la stringa»: stampa e va a capo, come `echo`.
> - Attorno a `=` gli spazi si possono mettere, al contrario di Bash. La variabile si legge con il solo nome, senza `$`.
> - `#{…}` è l'**interpolazione**: inserisce un valore nella stringa. Funziona fra virgolette doppie e non fra apici singoli, come `$nome` in Bash.
> - Un numero non si unisce da solo a una stringa: `"a" + 1` dà `TypeError`. `"a#{1}"` invece funziona.
> - `#` fuori da una stringa inizia un commento.

> **D1.** Che cosa stampano `puts "ciao #{nome}"` e `puts 'ciao #{nome}'`?
> **R.** Con le virgolette doppie il valore viene inserito, con gli apici singoli il testo resta alla lettera, come in Bash. ✅ Il termine è *interpolazione*, non *parameter expansion*.

> **Errore.** Riga 1 `name = "uno"`, riga 2 `nome`: `NameError`, segnalato alla riga in cui il nome viene usato. L'ho trovato confrontando le due righe.

> **D2.** Che cosa fa `puts "a" + 1` in fondo al file, e le righe prima vengono stampate?
> **R.** Avevo previsto `a1`: no, dà `TypeError`, perché `+` fra stringhe vuole un'altra stringa. ❌ Le righe precedenti si stampano, perché l'errore arriva durante l'esecuzione: l'ho visto lanciandolo.

## 2. Oggetti, metodi e il punto

```ruby
nome = "uno"
puts nome.upcase
puts nome.upcase()
puts nome.length
```

**Domanda.** A che cosa serve il punto? Che differenza c'è fra la seconda e la terza riga?

> [!note]- Spiegazione
> - In Ruby ogni valore è un **oggetto**: un dato insieme alle operazioni che sa fare. Un'operazione si chiama **metodo**.
> - `nome.upcase` si legge «chiedi a `nome` di eseguire `upcase`». Le parentesi vuote si possono omettere, quindi le due righe sono uguali.
> - Una **classe** è il tipo di un oggetto: `"uno"` è di classe `String`.
> - Il punto si può ripetere: `config.vm.box` chiede `vm` a `config`, poi `box` a ciò che ha ricevuto.

> **D3.** Che cosa stampano `nome.upcase`, `nome.upcase()` e `nome.length`, e che cosa fa il punto?
> **R.** Sono metodi dell'oggetto, che è di tipo stringa: maiuscolo e lunghezza. ✅ `nome` è la variabile, l'oggetto è `"uno"`. Le parentesi vuote sono facoltative: visto lanciandolo.

> **D4.** Dopo le chiamate a `upcase`, che cosa stampa `puts nome`?
> **R.** Avevo previsto che `nome` non venisse riconosciuto: no, stampa `uno`. ❌ La variabile è assegnata alla riga 1 e resta disponibile; il `NameError` del passo 1 nasceva da un nome mai assegnato.

> **D5.** Perché `nome` vale ancora `uno`?
> **R.** `upcase` non modifica la stringa: restituisce un valore nuovo. ✅ Lessico: è un metodo, non un modulo, e restituisce un *valore di ritorno*, non un parametro, a chi lo ha chiamato.

## 3. L'assegnazione che è un metodo

```ruby
class Macchina
  attr_accessor :memoria
end

m = Macchina.new
m.memoria = 1024
puts m.memoria
m.colore = "rosso"
```

**Domanda.** `m.memoria = 1024` funziona. Che cosa succede con `m.colore = "rosso"`, e perché?

> [!note]- Spiegazione
> - `class` definisce un tipo nuovo e `Macchina.new` ne crea un oggetto. `attr_accessor` (*attribute accessor*, «accesso all'attributo») crea due metodi: `memoria`, che legge, e `memoria=`, che scrive.
> - `m.memoria = 1024` sembra un'assegnazione ma **chiama il metodo `memoria=`** con argomento 1024. Per questo un nome che non esiste dà `NoMethodError: undefined method 'colore='`.
> - In un `Vagrantfile` un errore di battitura produce un messaggio simile: il nome da correggere è quello prima di `=`.
> - `memoria = 1024`, senza `m.`, crea solo una variabile locale. Non dà errore, e l'oggetto non cambia.

> **D6.** Che cosa fanno `puts m.memoria` e `m.colore = "rosso"`?
> **R.** La prima stampa 1024, la seconda dà errore perché `colore` non esiste. ✅ L'errore dice che manca il *metodo* `colore=`.

> **D7.** Che cosa fa Ruby alla riga `m.memoria = 1024`, e chi ha creato ciò che serve?
> **R.** «Non lo so», poi «usa il metodo `attr_accessor`»: no, quello viene eseguito una volta sola, quando Ruby legge la classe. ◐ Con l'indizio sull'errore che darebbe una classe vuota ci sono arrivato: chiama il metodo `memoria=`, con argomento 1024. Lo ha creato `attr_accessor`, insieme a `memoria`.

## 4. Parentesi facoltative, simboli e hash

```ruby
def network(tipo, opzioni = {})
  puts tipo
  puts opzioni
end

network "forwarded_port", guest: 22, host: 2230
network("forwarded_port", { :guest => 22, :host => 2230 })
```

**Domanda.** Le due chiamate fanno la stessa cosa? Quanti argomenti riceve `network`?

> [!note]- Spiegazione
> - `def … end` definisce un metodo. Anche con gli argomenti le parentesi sono facoltative, e la riga assomiglia a un comando di shell. Gli argomenti però si separano con la **virgola**.
> - `:guest` è un **simbolo**: un nome fisso usato come etichetta.
> - `{ chiave => valore }` è un **hash**, l'equivalente dell'array associativo di Bash. `guest: 22` è la forma breve di `:guest => 22`.
> - Se l'hash è l'ultimo argomento, le graffe si possono omettere. Qui gli argomenti sono due: la stringa e l'hash. Le due chiamate sono uguali.
> - `=>` non c'entra con `>=`: separa la chiave dal valore.

> **D8.** In `network "forwarded_port", guest: 22, host: 2230`, con due parametri, che cosa finisce in `tipo` e in `opzioni`?
> **R.** Avevo previsto un errore, tre argomenti per due parametri. ❌ Gli argomenti sono due: le coppie `chiave: valore` in fondo vengono raccolte in un solo hash.

> **D9.** Che ruolo hanno `:guest` e `22`?
> **R.** Chiave e valore, come in un array associativo. ✅ In Ruby si chiama *hash*; `:guest` è un simbolo.

> **D10.** Riscrivere la chiamata con parentesi e graffe.
> **R.** `network("forwarded_port", {:guest=>22, :host=>2230})`, stesso output. ✅ Al primo tentativo mancavano le parentesi.

## 5. I blocchi

```ruby
class Macchina
  attr_accessor :memoria
end

def configura
  m = Macchina.new
  puts "prima"
  yield m
  puts "dopo: #{m.memoria}"
end

configura do |config|
  config.memoria = 1024
end
```

**Domanda.** In che ordine vengono eseguite le righe? Da dove arriva `config`, che nessuno ha assegnato?

> [!note]- Spiegazione
> - Un **blocco** è un pezzo di codice consegnato a un metodo, fra `do` ed `end`. Non parte quando viene letto: lo fa partire il metodo, con `yield` («cedere»: cede il controllo al blocco).
> - Il nome fra le barre è il **parametro** del blocco: riceve ciò che il metodo passa a `yield`. Le barre qui non hanno niente a che fare con la pipe.
> - Il nome lo scelgo io: `|config|` o `|c|` è lo stesso, purché lo usi anche dentro.
> - `{ |c| … }` è la forma su una riga di `do |c| … end`.
> - `end` chiude il blocco. Il rientro serve solo a chi legge.

> **D11.** In che ordine compaiono `prima`, `nel blocco` e `dopo: …`?
> **R.** Non lo sapevo: pensavo a un ciclo, come il `do` di Bash. ❌ `do … end` delimita solo un pezzo di codice; quante volte eseguirlo lo decide chi lo riceve.

> **D12.** Quale riga di `configura` fa eseguire il blocco?
> **R.** Avevo indicato la 14, dentro il blocco; spiegazione chiesta. ❌ È `yield m`. L'esempio era troppo carico, l'ho capito con uno più semplice:

```ruby
def panino
  puts "pane sotto"
  yield "maionese"
  puts "pane sopra"
end

panino do |salsa|
  puts "prosciutto e #{salsa}"
end
```

> **D13.** Che cosa stampa il panino, senza la salsa?
> **R.** `pane sotto`, `prosciutto`, `pane sopra`. ✅ Con parole mie: il blocco è un argomento in più, che dentro la funzione non chiamo con un nome ma con `yield`. È una funzione anonima (una *callback*), non una macro: non viene sostituito del testo.

> **D14.** Che cosa stampa la riga di mezzo con `yield "maionese"` e `|salsa|`?
> **R.** `prosciutto e maionese`. ✅ `salsa` è il parametro del blocco e riceve ciò che segue `yield`.

## 6. Un Vagrant finto

Per vedere chi chiama chi, si scrive un Vagrant che non crea niente e stampa soltanto. In `sei.rb`:

```ruby
class Macchina
  attr_accessor :box
end

class Config
  attr_accessor :vm
end

module Vagrant
  def self.configure(versione)
    c = Config.new
    c.vm = Macchina.new
    yield c
    puts "creo una VM dalla box #{c.vm.box}"
  end
end

Vagrant.configure("2") do |config|
  config.vm.box = "bento/rockylinux-9"
end
```

Le ultime tre righe sono un `Vagrantfile` vero; il resto è la parte che di solito non si vede.

**Domande**, una alla volta:

1. Prima di lanciarlo: che cosa stampa, e in che ordine?
2. Se scrivo `config.vm.bxo`, chi si accorge dell'errore: la lettura del file o l'esecuzione?
3. E se dimentico l'ultimo `end`?

> [!note]- Spiegazione
> - `Vagrant` è un **modulo**, un contenitore con un nome; `configure` è un suo metodo, `"2"` il suo argomento, il blocco il codice che gli consegno.
> - `bxo` è scritto secondo le regole, quindi il file si legge: l'errore (`NoMethodError`, con `Did you mean?  box=`) arriva quando quella riga viene eseguita.
> - Senza `end` il file non si può nemmeno leggere: `syntax error`, e non parte nessuna riga. `ruby -c file` controlla solo questo, come `bash -n`.
> - Vagrant vero è fatto allo stesso modo: il blocco riempie un oggetto di configurazione, e dopo Vagrant lo usa per comandare il provider.

> **D15.** A che cosa corrispondono, nel Vagrantfile, `panino`, `salsa`, il corpo del blocco e `"maionese"`?
> **R.** `Vagrant.configure`, `config`, `config.vm.box = …`; il corrispettivo di `"maionese"` non si vede. ✅ Sta nel codice di Vagrant: è `yield c`.

> **D16.** Che cosa riceve `config`?
> **R.** `c`, un'istanza di `Config` creata dentro `configure`. ✅ `configure` è un metodo del modulo, non di classe.

> **Domanda mia.** `Vagrant.configure("2") do |config|` è la chiamata?
> **R.** Sì. Nella stessa riga chiamo `configure` e scrivo la funzione da passarle. La definizione sta nei file di Vagrant, caricati prima del mio.

> **D17.** Che cosa stampa `sei.rb`?
> **R.** `creo una VM dalla box bento/rockylinux-9`. ✅ Il blocco riempie l'oggetto, poi `configure` lo legge.

> **D18.** `ruby -c` scopre `config.vm.bxo` o l'`end` mancante?
> **R.** L'`end` mancante, perché è un costrutto sintattico. ✅ `bxo` rispetta la sintassi: che il metodo `bxo=` non esista si sa solo eseguendo la riga.

## 7. Cicli e here-doc

```ruby
{ "alfa" => 11, "beta" => 12 }.each do |nome, n|
  puts "#{nome} 192.168.56.#{n}"
end

testo = <<-'SCRIPT'
  echo "ciao #{nome}"
SCRIPT
puts testo
```

**Domanda.** Quante volte viene eseguito il blocco, e con quali valori? Che cosa stampa `puts testo`, e che cosa cambierebbe senza gli apici attorno a `SCRIPT`?

> [!note]- Spiegazione
> - `each`, «ciascuno», è un metodo che esegue il blocco una volta per elemento. Con un hash passa due valori, chiave e valore.
> - `<<-'SCRIPT'` è un here-doc, come in Bash: il testo fino a `SCRIPT` diventa una stringa. Il trattino permette di rientrare la riga di chiusura.
> - Con gli apici il testo resta com'è. Senza, Ruby sostituisce `#{…}` prima che lo script arrivi alla macchina.

> **D19.** Quante volte `each` chiama il blocco?
> **R.** Lanciato: due righe, una per coppia. Credevo che qui il blocco non fosse chiamato con `yield`: lo è, ma lo `yield` sta nel codice di `each`. ◐ La ripetizione viene da `each`, non da `do … end`.

> **D20.** Scrivere `due_nodi`, un metodo con lo stesso output di `each` senza usarlo.
> **R.** Un `yield` per nodo, con due valori separati da virgola: `yield "alfa", 11` e `yield "beta", 12`. ◐ Con più indizi; pensavo di dover leggere chiave e valore dall'hash. Al primo tentativo `alfa` senza virgolette: `NameError`, perché senza virgolette è un nome di variabile o di metodo.

> **Domanda mia.** Come si legge un valore da un hash?
> **R.** Con la chiave fra quadre: `nodi["alfa"]` dà 11; `nodi.keys` e `nodi.values` danno tutte le chiavi e tutti i valori. Dentro un metodo le variabili definite fuori non si vedono, al contrario delle funzioni di Bash.

> **D22.** Lo stesso metodo con un ciclo `for`, che valga per qualunque numero di nodi.
> **R.** Soluzione chiesta. ❌ Il `for` dà già chiave e valore a ogni giro, quindi non serve indicizzare: volevo ancora cercare `alfa` e `beta` nell'hash.
>
> ```ruby
> def due_nodi(dizionario)
>   for nome, n in dizionario
>     yield nome, n
>   end
> end
> ```
>
> Prima avevo passato `nodi` come argomento senza usarlo, poi scritto `yield dizionario[alfa]`: mancavano le virgolette, e l'espressione restituisce solo il valore, non la coppia.

> [!warning] Nel Vagrantfile si usa `each`
> Con `for` le variabili del ciclo sono una sola coppia, riscritta a ogni giro. Vagrant esegue alcuni blocchi a ciclo finito, e leggerebbero tutti l'ultimo valore.

> **D21.** Con `<<-'FINE'`, l'here-doc contiene `nodo: alfa` o `nodo: #{nome}`?
> **R.** `nodo: #{nome}`. ✅ Gli apici singoli fermano l'interpolazione, come nelle stringhe e come `<<'EOF'` in Bash.

---

## Prova finale

Senza guardare gli appunti, spiego ogni riga e ogni segno di questo file, quello dello step 5: quali sono metodi, quali argomenti, dov'è l'hash, che cos'è `config`.

```ruby
Vagrant.configure("2") do |config|
  config.vm.box = "bento/rockylinux-9"
  config.vm.network "forwarded_port", guest: 22, host: 2230, id: "ssh", auto_correct: true
end
```

> **R.** Svolta il 2026-12-29. ◐
> - Riga 1: chiamo il metodo `configure` del modulo `Vagrant`, con argomento `"2"` (una stringa), e gli passo un blocco. `config` arriva da dentro `configure`, con `yield`.
> - Riga 2: `config.vm` dà un oggetto, e su quello viene chiamato il metodo `box=`. Ho avuto bisogno della spiegazione sui punti in fila: ognuno fa una richiesta all'oggetto che ha a sinistra e ne riceve un altro.
> - Riga 3: chiamo `network` con due argomenti, una stringa e un hash.

## Sintesi

- Un blocco è come un argomento in più, che dentro la funzione non chiamo con un nome ma con `yield`.
- In un `Vagrantfile` vedo solo la chiamata a `configure`: la definizione sta nel codice di Vagrant. Il blocco riempie un oggetto, che Vagrant legge dopo.
- `oggetto.nome = valore` chiama il metodo `nome=`. Un nome sbagliato dà `NoMethodError`, e solo quando la riga viene eseguita.
- Le coppie `chiave: valore` in fondo a una chiamata sono un solo hash.
- Fra virgolette è testo; senza virgolette è il nome di una variabile o di un metodo. In Bash è il contrario.

---

↑ [[00-home|Home]]
