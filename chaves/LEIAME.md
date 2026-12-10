# Chaves públicas do manifesto

Aqui fica a chave **pública** Ed25519 que verifica os ponteiros dos canais (`2026-1.pub`, a ser adicionada pelo Carlos).
A chave **privada** nunca entra no repositório: vive só no secret `MANIFEST_SIGNING_KEY`.

Gerar o par (uma vez, fora do repositório):

    openssl genpkey -algorithm ed25519 -out 2026-1.pem
    openssl pkey -in 2026-1.pem -pubout -out 2026-1.pub

Cole o conteúdo de `2026-1.pem` no secret e guarde a cópia da privada em local seguro. O nome (`2026-1`) é o `chave_id` gravado no ponteiro.
Para trocar de chave: adicione `2026-2.pub`, embuta as duas no Launcher, depois passe os workflows a `chave_id: 2026-2`.
