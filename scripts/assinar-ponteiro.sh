#!/usr/bin/env bash
# Uso: assinar-ponteiro.sh <ponteiro.json> <chave-privada.pem> <chave_id>
# Preenche "chave_id" e "assinatura" (Ed25519, base64) no proprio arquivo.
set -euo pipefail
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
f="$1"; key="$2"; kid="$3"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
# 1) grava chave_id (entra no conteudo assinado)
if command -v jq >/dev/null 2>&1; then
  jq --arg k "$kid" '.chave_id=$k | del(.assinatura)' "$f" > "$tmp/p.json"
else
  PYTHONUTF8=1 python -I -c 'import json,sys; d=json.load(open(sys.argv[1],encoding="utf-8")); d["chave_id"]=sys.argv[2]; d.pop("assinatura",None); json.dump(d,open(sys.argv[3],"w",encoding="utf-8"),ensure_ascii=False)' "$f" "$kid" "$tmp/p.json"
fi
# 2) assina o JSON canonico
"$dir/canonicalizar.sh" "$tmp/p.json" > "$tmp/canon.bin"
openssl pkeyutl -sign -rawin -inkey "$key" -in "$tmp/canon.bin" -out "$tmp/sig.bin"
sig="$(openssl base64 -A -in "$tmp/sig.bin")"
# 3) grava assinatura
if command -v jq >/dev/null 2>&1; then
  jq --arg s "$sig" '.assinatura=$s' "$tmp/p.json" > "$f"
else
  PYTHONUTF8=1 python -I -c 'import json,sys; d=json.load(open(sys.argv[1],encoding="utf-8")); d["assinatura"]=sys.argv[2]; json.dump(d,open(sys.argv[3],"w",encoding="utf-8"),ensure_ascii=False,indent=2)' "$tmp/p.json" "$sig" "$f"
fi
