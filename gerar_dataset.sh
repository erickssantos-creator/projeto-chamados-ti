#!/bin/bash

API_URL="http://localhost:3009/api/v1/chamados"
ARQUIVO_SAIDA="dataset_chamados.csv"

# [FLUXO] Extract: consome os dados brutos em JSON da API Express (porta 3009)
RESPOSTA_JSON=$(curl -sf "$API_URL")

# [ERRO] Valida se a API respondeu com sucesso e se o retorno não veio vazio
if [ $? -ne 0 ] || [ -z "$RESPOSTA_JSON" ]; then
  echo "Erro ao conectar em $API_URL. Verifique se o server.js está rodando." >&2
  exit 1
fi

# [TRANSF] Transform: padroniza strings em caixa alta, trata tecnicoId nulo e converte para CSV
echo "$RESPOSTA_JSON" | jq -r '
  (["ID","TITULO","PRIORIDADE","STATUS","TECNICO_ID"] | @csv),
  (.[] | [
    .id,
    (.titulo | ascii_upcase),
    (.prioridade | ascii_upcase),
    (.status | ascii_upcase),
    (.tecnicoId // "SEM_TECNICO")
  ] | @csv)
' > "$ARQUIVO_SAIDA"

# [ERRO] Valida se o parsing do jq e a gravação do CSV ocorreram sem falhas
if [ $? -ne 0 ] || [ ! -s "$ARQUIVO_SAIDA" ]; then
  echo "Falha ao transformar o JSON em dataset CSV." >&2
  exit 2
fi

# [TRANSF] Agregação estatística rápida no terminal (contagem por status)
echo "=== Resumo Analítico (Chamados por Status) ==="
echo "$RESPOSTA_JSON" | jq -r 'group_by(.status)[] | "\(.[0].status): \(length) chamado(s)"'

# [FLUXO] Load: confirma a exportação do dataset tabular pronto para Data Science
echo "Dataset gerado com sucesso: $ARQUIVO_SAIDA"
