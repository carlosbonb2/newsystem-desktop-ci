#!/usr/bin/env bash
# Uso: verificar-canal.sh <ponteiro.json> <chave.pub> [pacote.zip] [arquivos.json]
# exit 0 = OK; exit 1 = FALHA
set -uo pipefail
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
f="${1:?ponteiro.json}"; pub="${2:?chave.pub}"; zip="${3:-}"; arq="${4:-}"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
falha(){ echo "FALHA: $*"; exit 1; }
get(){ if command -v jq >/dev/null 2>&1; then jq -r ".$1" "$f"; else PYTHONUTF8=1 python -I -c 'import json,sys; print(json.load(open(sys.argv[1],encoding="utf-8")).get(sys.argv[2],""))' "$f" "$1"; fi; }
sig="$(get assinatura)"; [ -n "$sig" ] && [ "$sig" != "null" ] || falha "ponteiro sem assinatura"
printf '%s' "$sig" | openssl base64 -d -A -out "$tmp/sig.bin" 2>/dev/null || falha "assinatura nao e base64 valido"
"$dir/canonicalizar.sh" "$f" > "$tmp/canon.bin" || falha "JSON invalido"
openssl pkeyutl -verify -rawin -pubin -inkey "$pub" -in "$tmp/canon.bin" -sigfile "$tmp/sig.bin" >/dev/null 2>&1 || falha "assinatura invalida"
echo "assinatura: valida"
if [ -n "$zip" ]; then
  [ -f "$zip" ] || falha "zip nao encontrado: $zip"
  esp_sha="$(get sha256)"; esp_tam="$(get tamanho)"
  real_sha="$(openssl dgst -sha256 -r "$zip" | cut -d' ' -f1)"; real_tam="$(wc -c < "$zip" | tr -d ' ')"
  [ "$real_sha" = "$esp_sha" ] || falha "sha256 do zip difere (esperado $esp_sha, obtido $real_sha)"
  [ "$real_tam" = "$esp_tam" ] || falha "tamanho do zip difere (esperado $esp_tam, obtido $real_tam)"
  echo "pacote: sha256 e tamanho conferem"
fi
if [ -n "$arq" ]; then
  [ -f "$arq" ] || falha "arquivos.json nao encontrado: $arq"
  esp_arq="$(get sha256_arquivos)"; [ -n "$esp_arq" ] || falha "ponteiro sem sha256_arquivos"
  real_arq="$(openssl dgst -sha256 -r "$arq" | cut -d' ' -f1)"
  [ "$real_arq" = "$esp_arq" ] || falha "sha256 do arquivos.json difere (esperado $esp_arq, obtido $real_arq)"
  echo "arquivos.json: sha256 confere"
fi
echo "OK"
