#!/usr/bin/env bash
# Monta o ponteiro schema 2 (sem assinatura). Variaveis de entrada (env):
# ID CANAL VERSAO SHA256 SHA256_ARQUIVOS TAMANHO MIN_LAUNCHER PERCENTUAL PAUSADO NOTAS COMMIT PUBLICADO_EM
# Opcionais: EMITIDO_EM (UTC ISO; padrao = agora), ROLLBACK (true|false; padrao false), PRAZO_SAUDE_S (padrao 120)
# emitido_em e rollback entram na assinatura: o Launcher recusa manifesto mais antigo que o ultimo aceito e so aceita versao MENOR com rollback:true.
# Uso: montar-ponteiro.sh <saida.json>
set -euo pipefail
EMITIDO_EM="${EMITIDO_EM:-$(date -u +%Y-%m-%dT%H:%M:%SZ)}"
ROLLBACK="${ROLLBACK:-false}"
PRAZO_SAUDE_S="${PRAZO_SAUDE_S:-120}"
case "$ROLLBACK" in true|false) ;; *) echo "ROLLBACK deve ser true ou false" >&2; exit 1;; esac
printf '%s' "$PRAZO_SAUDE_S" | grep -Eq '^[0-9]+$' || { echo "PRAZO_SAUDE_S deve ser inteiro" >&2; exit 1; }
jq -n \
  --arg id "$ID" --arg canal "$CANAL" --arg versao "$VERSAO" --arg sha "$SHA256" --arg shaarq "$SHA256_ARQUIVOS" \
  --argjson tamanho "$TAMANHO" --arg minl "$MIN_LAUNCHER" --argjson pct "$PERCENTUAL" \
  --argjson pausado "$PAUSADO" --arg notas "$NOTAS" --arg commit "$COMMIT" --arg pub "$PUBLICADO_EM" \
  --arg emi "$EMITIDO_EM" --argjson rb "$ROLLBACK" --argjson prazo "$PRAZO_SAUDE_S" \
  '{schema:2,id:$id,canal:$canal,versao:$versao,
    pacote:("pacotes/"+$id+"/"+$versao+"/pacote.zip"),sha256:$sha,tamanho:$tamanho,
    arquivos:("pacotes/"+$id+"/"+$versao+"/arquivos.json"),sha256_arquivos:$shaarq,
    min_launcher:$minl,percentual:$pct,pausado:$pausado,notas:$notas,commit:$commit,publicado_em:$pub,emitido_em:$emi,rollback:$rb,prazo_saude_s:$prazo}' > "$1"
