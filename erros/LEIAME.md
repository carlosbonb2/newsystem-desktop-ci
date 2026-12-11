# Catálogo de erros NewSystem

`catalogo.json` lista os códigos de erro mostrados ao usuário, com mensagem e ação.

## Regras
- Um código nunca muda de sentido e nunca é reaproveitado (nem depois de aposentado).
- Código desconhecido: o app mostra o próprio código.
- Prefixos por área: `NS-ATU` (atualização/distribuição), `NS-PDV`, `NS-CMD` (Comanda), `NS-COL` (Coletor).
- Formato: `NS-<ÁREA>-<NNN>`; faixas por assunto (001-009 rede/API, 010-019 segurança/integridade, 020-029 instalação, 030-039 sistema, 040-049 abertura).

## Como adicionar
1. Escolha o próximo número livre da área (nunca um já usado).
2. Acrescente a entrada em `catalogo.json` com `mensagem` (para o usuário, sem jargão) e `acao` (o que fazer).
3. Não altere nem remova entradas existentes. Só `versao` sobe se o formato mudar.
4. Arquivo em UTF-8 sem BOM, quebras LF.
