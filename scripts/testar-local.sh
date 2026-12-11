#!/usr/bin/env bash
# Teste offline ponta a ponta (sem R2): assinar, verificar, adulterar.
set -uo pipefail
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
erros=0
esperar(){ # esperar <ok|falha> <descricao> -- cmd...
  local exp="$1" desc="$2"; shift 3
  if "$@" >"$t/out.txt" 2>&1; then r=ok; else r=falha; fi
  if [ "$r" = "$exp" ]; then echo "[PASSOU] $desc (resultado: $r) -> $(tail -1 "$t/out.txt")"; else echo "[ERRO] $desc: esperado $exp, veio $r"; cat "$t/out.txt"; erros=$((erros+1)); fi
}
openssl genpkey -algorithm ed25519 -out "$t/key.pem" 2>/dev/null
openssl pkey -in "$t/key.pem" -pubout -out "$t/key.pub"
head -c 4096 /dev/urandom > "$t/pacote.zip"
sha="$(openssl dgst -sha256 -r "$t/pacote.zip" | cut -d' ' -f1)"; tam="$(wc -c < "$t/pacote.zip" | tr -d ' ')"
printf '{"arquivos":[{"caminho":"a.dll","sha256":"00"}]}' > "$t/arquivos.json"
sha_arq="$(openssl dgst -sha256 -r "$t/arquivos.json" | cut -d' ' -f1)"
cat > "$t/ponteiro.json" <<JSON
{"schema":2,"id":"teste","canal":"beta","versao":"1.1.0-rc.1","pacote":"pacotes/teste/1.1.0-rc.1/pacote.zip","sha256":"$sha","tamanho":$tam,"arquivos":"pacotes/teste/1.1.0-rc.1/arquivos.json","sha256_arquivos":"$sha_arq","min_launcher":"2.0.0","percentual":100,"pausado":false,"notas":"Correção na abertura de caixa.","commit":"abc1234","publicado_em":"2026-12-20T14:00:00Z","chave_id":"","assinatura":""}
JSON
"$dir/assinar-ponteiro.sh" "$t/ponteiro.json" "$t/key.pem" "2026-1" || { echo "[ERRO] assinar"; exit 1; }
V="$dir/verificar-canal.sh"
esperar ok    "ponteiro original + zip" -- "$V" "$t/ponteiro.json" "$t/key.pub" "$t/pacote.zip" "$t/arquivos.json"
# adultera campo (versao)
sed 's/"versao": *"1.1.0-rc.1"/"versao":"9.9.9"/' "$t/ponteiro.json" > "$t/adulterado.json"
esperar falha "campo versao adulterado" -- "$V" "$t/adulterado.json" "$t/key.pub"
# pausado true -> false/true
sed 's/"pausado": *false/"pausado":true/' "$t/ponteiro.json" > "$t/adulterado2.json"
esperar falha "campo pausado adulterado" -- "$V" "$t/adulterado2.json" "$t/key.pub"
# adultera zip
cp "$t/pacote.zip" "$t/zip2.zip"; printf 'X' | dd of="$t/zip2.zip" bs=1 seek=10 conv=notrunc 2>/dev/null
esperar falha "zip adulterado (mesmo tamanho)" -- "$V" "$t/ponteiro.json" "$t/key.pub" "$t/zip2.zip"
# arquivos.json adulterado
printf '{"arquivos":[{"caminho":"a.dll","sha256":"11"}]}' > "$t/arq2.json"
esperar falha "arquivos.json adulterado" -- "$V" "$t/ponteiro.json" "$t/key.pub" "$t/pacote.zip" "$t/arq2.json"
# canonicalizacao com acentos (sem jq: python; com jq: compara com jq)
printf '{"b":"Correção de ação","a":1,"assinatura":"x"}' > "$t/ac.json"
[ "$("$dir/canonicalizar.sh" "$t/ac.json")" = '{"a":1,"b":"Correção de ação"}' ] && echo "[PASSOU] canonicalizar com acentos" || { echo "[ERRO] canonicalizar com acentos"; erros=$((erros+1)); }
# chave errada
openssl genpkey -algorithm ed25519 -out "$t/k2.pem" 2>/dev/null; openssl pkey -in "$t/k2.pem" -pubout -out "$t/k2.pub"
esperar falha "chave publica errada" -- "$V" "$t/ponteiro.json" "$t/k2.pub"
[ $erros -eq 0 ] && { echo "TODOS OS TESTES PASSARAM"; exit 0; } || { echo "$erros teste(s) com erro"; exit 1; }
