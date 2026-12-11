#!/usr/bin/env bash
# Uso: canonicalizar.sh <ponteiro.json>  -> stdout: JSON canonico (sem "assinatura", chaves em ordem alfabetica, sem espacos, UTF-8, sem quebra de linha final)
set -euo pipefail
f="$1"
if command -v jq >/dev/null 2>&1; then
  jq -S -c 'del(.assinatura)' "$f" | tr -d '\r\n'
else
  # python -I ignora PYTHONUTF8: trabalha so com bytes
  python -I -c 'import json,sys; d=json.loads(open(sys.argv[1],"rb").read().decode("utf-8")); d.pop("assinatura",None); sys.stdout.buffer.write(json.dumps(d,sort_keys=True,separators=(",",":"),ensure_ascii=False).encode("utf-8"))' "$f"
fi
