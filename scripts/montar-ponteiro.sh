#!/usr/bin/env bash
# Monta o ponteiro schema 2 (sem assinatura). Variaveis de entrada (env):
# ID CANAL VERSAO SHA256 SHA256_ARQUIVOS TAMANHO MIN_LAUNCHER PERCENTUAL PAUSADO NOTAS COMMIT PUBLICADO_EM
# Uso: montar-ponteiro.sh <saida.json>
set -euo pipefail
jq -n \
  --arg id "$ID" --arg canal "$CANAL" --arg versao "$VERSAO" --arg sha "$SHA256" --arg shaarq "$SHA256_ARQUIVOS" \
  --argjson tamanho "$TAMANHO" --arg minl "$MIN_LAUNCHER" --argjson pct "$PERCENTUAL" \
  --argjson pausado "$PAUSADO" --arg notas "$NOTAS" --arg commit "$COMMIT" --arg pub "$PUBLICADO_EM" \
  '{schema:2,id:$id,canal:$canal,versao:$versao,
    pacote:("pacotes/"+$id+"/"+$versao+"/pacote.zip"),sha256:$sha,tamanho:$tamanho,
    arquivos:("pacotes/"+$id+"/"+$versao+"/arquivos.json"),sha256_arquivos:$shaarq,
    min_launcher:$minl,percentual:$pct,pausado:$pausado,notas:$notas,commit:$commit,publicado_em:$pub}' > "$1"
