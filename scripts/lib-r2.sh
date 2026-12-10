#!/usr/bin/env bash
# Funcoes comuns de acesso ao R2. Requer env: R2_BUCKET, R2_ENDPOINT, AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY.
# Uso: source scripts/lib-r2.sh
export AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-auto}"
: "${R2_BUCKET:?R2_BUCKET vazio}" "${R2_ENDPOINT:?R2_ENDPOINT vazio}"

# r2_existe <chave>: 0 = existe, 1 = nao existe (404). Qualquer outro erro aborta (exit 2).
r2_existe() {
  local out
  if out="$(aws s3api head-object --bucket "$R2_BUCKET" --key "$1" --endpoint-url "$R2_ENDPOINT" 2>&1)"; then return 0; fi
  if printf '%s' "$out" | grep -qiE '404|Not Found|NoSuchKey'; then return 1; fi
  echo "::error::Falha ao consultar $1 no R2: $out"; exit 2
}
r2_baixar() { aws s3 cp "s3://$R2_BUCKET/$1" "$2" --endpoint-url "$R2_ENDPOINT" --only-show-errors; }
r2_enviar() { aws s3 cp "$1" "s3://$R2_BUCKET/$2" --endpoint-url "$R2_ENDPOINT" --only-show-errors; }

# salvar_historico <canal> <id>: copia o ponteiro atual (se existir) para canais/<canal>/historico/<id>/<timestamp>.json
salvar_historico() {
  local canal="$1" id="$2" ts
  ts="$(date -u +%Y%m%dT%H%M%SZ)"
  if r2_existe "canais/$canal/$id.json"; then
    aws s3 cp "s3://$R2_BUCKET/canais/$canal/$id.json" "s3://$R2_BUCKET/canais/$canal/historico/$id/$ts.json" --endpoint-url "$R2_ENDPOINT" --only-show-errors
    echo "Historico salvo: canais/$canal/historico/$id/$ts.json"
  fi
}

# gravar_chave_privada <destino>: grava MANIFEST_SIGNING_KEY em arquivo com permissao restrita (falha se vazio)
gravar_chave_privada() {
  if [ -z "${MANIFEST_SIGNING_KEY:-}" ]; then echo "::error::Secret MANIFEST_SIGNING_KEY vazio: nao e possivel assinar."; exit 1; fi
  ( umask 077; printf '%s\n' "$MANIFEST_SIGNING_KEY" > "$1" )
  chmod 600 "$1"
}
