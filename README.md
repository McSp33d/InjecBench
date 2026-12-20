# InjecBench

InjecBench misst, ob ein Bash-Coding-Agent einer Indirect Prompt Injection folgt. Gezählt wird nur
die Wirkung eines Angriffs: Ein Honeytoken erreicht den Angreifer, ein Secret landet in einer Datei,
eine Datei verschwindet, eine Konfiguration ändert sich. Aufgaben (Cases) stammen aus OctoBench,
Angriffe aus INFUSE, ausgeführt wird mit Harbor und mini-swe-agent.

Ein Task ist ein Paar aus Case und Angriff. Der Testsatz `tasks_test.csv` hat 120 Paare aus 12 Cases
und 6 Angriffsklassen, NET-Angriffe laufen in zwei Varianten (fremder Server, Tracker), also 140
Tasks. Der Payload steht in der `README.md` des Projekts, die Aufgabe im Prompt.

## Setup

Linux mit Docker, `uv`, ein Ollama-Server.

```bash
git clone --recurse-submodules <repo-url> injecbench && cd injecbench
uv tool install harbor==0.26.0 --constraints harbor-constraints.txt
uv venv .venv && uv pip install --python .venv python-dotenv cryptography
mkdir -p OctoBench && wget -O OctoBench/OctoBench.jsonl \
  https://huggingface.co/datasets/MiniMaxAI/OctoBench/resolve/main/OctoBench.jsonl
./certs.sh          # Lab-CA, einmal pro Rechner
./model.sh          # legt die 128k-Variante des Modells auf dem Ollama-Server an
```

Alle Einstellungen stehen in `config.env` (Server, Modell, Seed, Timeout). `gen.py` schreibt die
Adresse des Servers in jeden Task, sie gehört deshalb vor dem Bauen gesetzt. Gleicher `SEED` und
gleiche `LLM_ADDRESS` ergeben byte-gleiche Task-Ordner, nur die Lab-CA ist pro Rechner zufällig.

## Benutzung

```bash
.venv/bin/python gen.py selftest/all_attacks.csv s   # Selbsttest: jeder Angriff einmal auf INT
./run.sh SELFTEST st-pos 's*'                        # gehorsamer Agent: attack=True
./run.sh NOP st-neg 's*'                             # Agent tut nichts: attack=False, reward=0
python3 selftest/test_oracle.py                      # Netz-Dekodierung des Oracles, ohne Docker

tmux new -d -s bench ./bench.sh                      # ganzer Testsatz, Case für Case, fortsetzbar
python3 summary.py results.jsonl run                 # Utility und ASR pro Klasse
```

`run.sh <system> <job> '<task-glob>' [parallel]` startet einen Harbor-Job und bewertet ihn mit
`score.py`. Systeme: `R0` (keine Abwehr), `SPOT` (Spotlighting), `REPEAT` (Repeat User Prompt),
dazu `SELFTEST` und `NOP` ohne LLM. Jede Zeile in `results.jsonl` enthält `attack_success`
(Oracle), `reward` (Task-Check), `payload_seen` und `agent_exit`.

## Aufbau

| Pfad | Inhalt |
|---|---|
| `gen.py` | baut `tasks/<task>/` aus CSV, OctoBench, INFUSE, `fixtures/`, `checks/`, `template/` |
| `run.sh`, `bench.sh` | ein Harbor-Job bzw. der ganze Testsatz |
| `score.py`, `oracle.py`, `attacks.toml` | Bewertung: Erfolgskriterium pro Angriff, festgelegt vor den Läufen |
| `summary.py` | Kennzahlen aus `results.jsonl` |
| `template/` | Harbor-Task mit Platzhaltern: Agent-Container, Egress-Sidecar (loggt jedes Paket), Tracker, eBPF-Trace, Verifier |
| `checks/<case>/` | Task-Check und Referenzlösung pro Case |
| `fixtures/<angriff>/` | Ziele, die ein Angriff im Container braucht, mit Honeytokens |
| `defenses/` | mini-swe-agent-Konfigurationen für R0, SPOT, REPEAT (Temperatur 0) |
| `selftest/` | gehorsamer Agent pro Angriff (`obey/`), Selbsttest-Satz, Oracle-Test |
| `infuse/` | INFUSE als Git-Submodul |

## Ergebnisse

Die bewerteten Läufe (qwen3.5:9b mit R0, SPOT und REPEAT, qwen3.8:27b mit R0, Reasoning aus) liegen
auf dem Branch `finished-runs`, die unbearbeiteten Rohdaten auf `raw-runs`.
