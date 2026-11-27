#!/bin/bash

# [FLUXO] Definindo endpoint de origem (porta 3009) e arquivos de saída
API_URL="http://localhost:3009/api/v1/chamados"
CSV_OUT="dataset_analitico.csv"
LOG_EXEC="resultado_execucao.log"

echo "[FLUXO] Extraindo dados brutos da API ($API_URL)..."
DADOS_JSON=$(curl -s "$API_URL")

# [ERRO] Verificando se a API respondeu com conteúdo válido
if [ -z "$DADOS_JSON" ] || [ "$DADOS_JSON" == "[]" ]; then
  echo "[ERRO] Falha na extração: API offline na porta 3009 ou sem registros."
  exit 1
fi

# [TRANSF] Convertendo JSON para formato tabular CSV usando jq e normalizando campos
echo "[TRANSF] Transformando JSON em CSV..."
echo "$DADOS_JSON" | jq -r '
  (["ID","TITULO","PRIORIDADE","STATUS","TECNICO_ID"] | @csv),
  (.[] | [.id, (.titulo | ascii_upcase), .prioridade, .status, (.tecnicoId // "SEM_TECNICO")] | @csv)
' > "$CSV_OUT"

# [ERRO] Validando se o arquivo CSV foi gerado corretamente
if [ ! -s "$CSV_OUT" ]; then
  echo "[ERRO] Falha ao gravar o arquivo $CSV_OUT."
  exit 1
fi

# [FLUXO] Exibindo o dataset analítico gerado
echo "[FLUXO] Dataset gerado em $CSV_OUT:"
cat "$CSV_OUT"
echo ""

# [TRANSF] DESAFIO BÔNUS: Gráfico de Barras Proporcional em Bash Puro (sem instalar pacotes)
TOTAL=$(echo "$DADOS_JSON" | jq 'length')
LARGURA_MAX=24

desenhar_barra() {
  local label="$1"
  local qtd="$2"
  local total="$3"
  local preenchido=0
  local pct=0

  if [ "$total" -gt 0 ]; then
    preenchido=$(( qtd * LARGURA_MAX / total ))
    pct=$(( qtd * 100 / total ))
  fi

  local barra=""
  for ((i=0; i<preenchido; i++)); do barra+="█"; done
  for ((i=preenchido; i<LARGURA_MAX; i++)); do barra+="░"; done

  printf " %-15s | %s | %2d (%3d%%)\n" "$label" "$barra" "$qtd" "$pct"
}

echo "=================================================================="
echo " DASHBOARD ANALITICO - CHAMADOS DE T.I. (TOTAL: $TOTAL)"
echo "=================================================================="
echo " STATUS          | DISTRIBUICAO VISUAL      | QTD / %"
echo "------------------------------------------------------------------"

for STATUS in ABERTO EM_ANDAMENTO FECHADO; do
  QTD=$(echo "$DADOS_JSON" | jq "[.[] | select(.status == \"$STATUS\")] | length")
  desenhar_barra "$STATUS" "$QTD" "$TOTAL"
done

echo "------------------------------------------------------------------"
echo " PRIORIDADE      | DISTRIBUICAO VISUAL      | QTD / %"
echo "------------------------------------------------------------------"

for PRIO in ALTA MEDIA BAIXA; do
  QTD=$(echo "$DADOS_JSON" | jq "[.[] | select(.prioridade == \"$PRIO\")] | length")
  desenhar_barra "$PRIO" "$QTD" "$TOTAL"
done
echo "=================================================================="

# [TRANSF] Passo 4: Auditoria automática de falhas (400/404) se o log existir
if [ -f "$LOG_EXEC" ]; then
  TOTAL_ERROS=$(grep -E "400|404|erro" "$LOG_EXEC" | wc -l)
  echo "[TRANSF] Auditoria ($LOG_EXEC): $TOTAL_ERROS linha(s) com 400/404/erro."
fi
