# newsystem-desktop-ci

Esteira reutilizável (GitHub Actions) dos apps desktop .NET da NewSystem. Cada app chama estes workflows; nada de copiar YAML entre repositórios.
Formato do R2, do ponteiro e da assinatura: ver `especificacao-fase2.md`.

## Workflows
- **build.yml**: valida a tag (`<prefixo>X.Y.Z` ou `X.Y.Z-rc.N`; prefixo errado = falha), roda testes (opcional), `dotnet publish -p:Version=<versão da tag>`, assina `.exe` (Authenticode, pulado com aviso se `CODE_SIGNING_CERTIFICATE` vazio), gera `arquivos.json` e `pacote.zip`. Saídas: `versao`, `canal` (`beta` se tem `-rc`, senão `estavel`).
- **publicar.yml**: falha se `pacotes/<id>/<versao>/pacote.zip` já existe (nunca sobrescreve); sobe pacote e `arquivos.json`; monta o ponteiro schema 2, assina (Ed25519) e grava **somente** `canais/beta/<id>.json`. O estável nunca é escrito aqui.
- **promover.yml**: ações `promover`, `rollback`, `pausar`, `despausar` sobre `canais/estavel/<id>.json`. Promover exige que a versão (sem `-rc`) exista em `pacotes/` e já tenha passado pelo beta (ou `confirmar_sem_beta`). Antes de sobrescrever qualquer ponteiro, a cópia vai para `canais/<canal>/historico/<id>/<timestamp>.json`.

## Secrets (no caller, com `secrets: inherit`)
`R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`, `R2_ENDPOINT`, `R2_BUCKET`, `MANIFEST_SIGNING_KEY` (obrigatório para assinar); `CODE_SIGNING_CERTIFICATE`/`CODE_SIGNING_PASSWORD` (opcionais).

## Como um app adota (`.github/workflows/release.yml`)
```yaml
name: Release
on:
  push: { tags: ['updater-coletor-v*'] }
  workflow_dispatch:
    inputs:
      acao: { type: choice, options: [promover, rollback, pausar, despausar], required: true }
      versao: { type: string }
      percentual: { type: string, default: '100' }
jobs:
  build:
    if: github.event_name == 'push'
    uses: carlosbonb2/newsystem-desktop-ci/.github/workflows/build.yml@v1.2.1
    with: { id: updater-coletor, tag_prefix: updater-coletor-v, csproj: Caminho/App.csproj }
    secrets: inherit
  publicar:
    needs: build
    uses: carlosbonb2/newsystem-desktop-ci/.github/workflows/publicar.yml@v1.2.1
    with: { id: updater-coletor, versao: '${{ needs.build.outputs.versao }}' }
    secrets: inherit
  promover:
    if: github.event_name == 'workflow_dispatch'
    uses: carlosbonb2/newsystem-desktop-ci/.github/workflows/promover.yml@v1.2.1
    with: { id: updater-coletor, acao: '${{ inputs.acao }}', versao: '${{ inputs.versao }}', percentual: '${{ inputs.percentual }}' }
    secrets: inherit
```

## Versões da esteira
As tags `v*` desta esteira são imutáveis: nunca se move uma tag publicada. Mudança nova = nova tag (v1.1, v1.2...). Cada app escolhe a versão no `@` do `uses:` e atualiza essa referência quando quiser; o input `ci_ref` (padrão `v1.2.1`) deve ser igual ao `@`. A v1.1 acrescenta `sha256_arquivos` ao ponteiro e o catálogo de erros em `erros/`. A v1.2.1 corrige a montagem do ponteiro da v1.2 (use a v1.2.1; a v1.2 falha ao publicar). A v1.2 acrescenta `emitido_em`, `rollback` e `prazo_saude_s` ao ponteiro assinado (anti-replay e rollback autorizado) e os códigos NS-ATU-060 a 064.

## Layout do R2
```
pacotes/<id>/<versao>/pacote.zip      imutável
pacotes/<id>/<versao>/arquivos.json
canais/beta/<id>.json                 ponteiro assinado
canais/estavel/<id>.json
canais/<canal>/historico/<id>/<timestamp>.json
```

## Fluxo
1. `git tag updater-coletor-v1.1.0-rc.1 && git push origin <tag>` -> build + beta.
2. Testar no beta. Para ir ao estável, publicar a versão final (`...-v1.1.0`, que também passa pelo beta) e rodar a ação **promover** com `versao=1.1.0`.
3. **Rollback**: ação `rollback` com a versão anterior. **Freio**: `pausar` (e `despausar`).

## Scripts
- `scripts/testar-local.sh`: teste offline completo (assina, verifica, adultera). Rode antes de mexer na assinatura.
- `scripts/verificar-canal.sh <ponteiro.json> <chave.pub> [pacote.zip] [arquivos.json]`: valida assinatura e, com o zip, sha256 e tamanho; com o arquivos.json, o `sha256_arquivos`.
- `scripts/assinar-ponteiro.sh`, `canonicalizar.sh`, `montar-ponteiro.sh`, `lib-r2.sh`: usados pelos workflows. Canônico = JSON sem `assinatura`, chaves em ordem alfabética, sem espaços, UTF-8.
