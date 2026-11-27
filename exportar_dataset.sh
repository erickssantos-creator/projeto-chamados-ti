#!/bin/bash

# [FLUXO] Configuração de locale UTF-8, endpoints e arquivos de saída
export LC_ALL=C.UTF-8 2>/dev/null || export LANG=C.UTF-8
export LC_NUMERIC=C
export PATH="$HOME/.local/bin:$PWD/.venv/bin:$PATH"

API_BASE="http://localhost:3009/api/v1"
API_URL="$API_BASE/chamados"
CSV_OUT="dataset_analitico.csv"
DAT_OUT="dados_termgraph.dat"
LOG_EXEC="resultado_execucao.log"

# Paleta TrueColor / 256-ANSI
RST="\033[0m"
BLD="\033[1m"
DIM="\033[2m"
C_PRI="\033[38;5;39m"    # Azul Ciano
C_SUC="\033[38;5;48m"    # Verde Esmeralda
C_WRN="\033[38;5;214m"   # Âmbar
C_ERR="\033[38;5;196m"   # Vermelho
C_PUR="\033[38;5;141m"   # Roxo
C_MUT="\033[38;5;242m"   # Cinza Discreto
C_TXT="\033[38;5;252m"   # Branco Suave

# Badges com fundo colorido
BG_ERR="\033[48;5;52m\033[38;5;210m\033[1m"
BG_WRN="\033[48;5;58m\033[38;5;221m\033[1m"
BG_SUC="\033[48;5;22m\033[38;5;120m\033[1m"
BG_INF="\033[48;5;24m\033[38;5;117m\033[1m"

# Função para alinhamento exato considerando caracteres UTF-8 (acentos)
pad() {
  local texto="$1"
  local largura="$2"
  local tam=${#texto}
  if [ "$tam" -gt "$largura" ]; then
    printf "%s" "${texto:0:$((largura - 1))}…"
  else
    printf "%s%*s" "$texto" $((largura - tam)) ""
  fi
}

hr() {
  echo -e "  ${C_MUT}────────────────────────────────────────────────────────────────────────${RST}"
}

clear
echo ""
echo -e "  ${C_PRI}${BLD}◆ CHAMADOS T.I.${RST} ${C_MUT}│${RST} ${C_TXT}${BLD}DATA PIPELINE & OBSERVABILITY${RST}   ${C_MUT}$(date '+%d/%m/%Y %H:%M:%S')${RST}"
hr

# [FLUXO] Extract: consumindo API Express e medindo latência em milissegundos
TMP_RESP=$(mktemp)
META=$(curl -s -o "$TMP_RESP" -w "%{http_code}|%{time_total}" "$API_URL")
HTTP_CODE="${META%%|*}"
TEMPO_SEC="${META##*|}"
TEMPO_MS=$(awk "BEGIN {printf \"%.0f\", $TEMPO_SEC * 1000}")
DADOS_JSON=$(cat "$TMP_RESP")
rm -f "$TMP_RESP"

# [ERRO] Validando status HTTP e integridade do payload JSON
if [ "$HTTP_CODE" != "200" ] || [ -z "$DADOS_JSON" ] || [ "$DADOS_JSON" == "[]" ]; then
  echo -e "  ${C_ERR}${BLD}✖ [ERRO]${RST} Falha na extração (HTTP ${HTTP_CODE:-000}) em ${BOLD}$API_URL${RST}"
  echo ""
  exit 1
fi

echo -e "  ${C_PRI}▸ [FLUXO]${RST}  Extract   ${C_MUT}→${RST} ${C_TXT}$API_URL${RST} ${C_SUC}(HTTP 200 · ${TEMPO_MS}ms)${RST}"

# [TRANSF] Transform & Load: normalizando campos e gerando dataset CSV
echo "$DADOS_JSON" | jq -r '
  (["ID","TITULO","PRIORIDADE","STATUS","TECNICO_ID"] | @csv),
  (.[] | [.id, (.titulo | ascii_upcase), .prioridade, .status, (.tecnicoId // "SEM_TECNICO")] | @csv)
' > "$CSV_OUT"

# [ERRO] Validando gravação física do arquivo CSV
if [ ! -s "$CSV_OUT" ]; then
  echo -e "  ${C_ERR}${BLD}✖ [ERRO]${RST} Falha ao gravar o arquivo ${BOLD}$CSV_OUT${RST}"
  exit 1
fi

BYTES_CSV=$(wc -c < "$CSV_OUT" | tr -d ' ')
echo -e "  ${C_SUC}▸ [TRANSF]${RST} Transform ${C_MUT}→${RST} ${C_TXT}$CSV_OUT${RST} ${C_MUT}(${BYTES_CSV} bytes · UTF-8)${RST}"

# [TRANSF] Agregando indicadores executivos (KPIs)
TOTAL=$(echo "$DADOS_JSON" | jq 'length')
ABERTOS=$(echo "$DADOS_JSON" | jq '[.[] | select(.status == "ABERTO")] | length')
ANDAMENTO=$(echo "$DADOS_JSON" | jq '[.[] | select(.status == "EM_ANDAMENTO")] | length')
FECHADOS=$(echo "$DADOS_JSON" | jq '[.[] | select(.status == "FECHADO")] | length')
TAXA=0
[ "$TOTAL" -gt 0 ] && TAXA=$(( FECHADOS * 100 / TOTAL ))

echo ""
echo -e "  ${C_PRI}▎${RST}${C_MUT}TOTAL${RST} ${BLD}${C_TXT}$TOTAL${RST}      ${C_ERR}▎${RST}${C_MUT}ABERTOS${RST} ${BLD}${C_ERR}$ABERTOS${RST}      ${C_WRN}▎${RST}${C_MUT}EM ANDAMENTO${RST} ${BLD}${C_WRN}$ANDAMENTO${RST}      ${C_SUC}▎${RST}${C_MUT}RESOLUÇÃO${RST} ${BLD}${C_SUC}${TAXA}%${RST}"

# [FLUXO] Exibindo tabela analítica formatada com badges coloridos
echo ""
echo -e "  ${BLD}${C_TXT}DATASET ANALÍTICO${RST} ${C_MUT}($CSV_OUT)${RST}"
hr
printf "  ${C_MUT}${BLD}%-4s  %-26s  %-12s  %-15s  %-8s${RST}\n" "ID" "TÍTULO" "PRIORIDADE" "STATUS" "TÉCNICO"
hr

echo "$DADOS_JSON" | jq -r '.[] | "\(.id)|\(.titulo | ascii_upcase)|\(.prioridade)|\(.status)|\(.tecnicoId // "N/A")"' | \
while IFS='|' read -r ID TITULO PRIO STATUS TEC; do
  ID_COL=$(pad "#$ID" 4)
  TIT_COL=$(pad "$TITULO" 26)
  TEC_COL=$(pad "TEC-$TEC" 8)

  case "$PRIO" in
    ALTA)  PRIO_BADGE="${BG_ERR} $(pad "$PRIO" 8) ${RST}  " ;;
    MEDIA) PRIO_BADGE="${BG_WRN} $(pad "$PRIO" 8) ${RST}  " ;;
    *)     PRIO_BADGE="${BG_INF} $(pad "$PRIO" 8) ${RST}  " ;;
  esac

  case "$STATUS" in
    ABERTO)       ST_BADGE="${BG_ERR} $(pad "$STATUS" 12) ${RST} " ;;
    EM_ANDAMENTO) ST_BADGE="${BG_WRN} $(pad "$STATUS" 12) ${RST} " ;;
    *)            ST_BADGE="${BG_SUC} $(pad "$STATUS" 12) ${RST} " ;;
  esac

  echo -e "  ${C_MUT}${ID_COL}${RST}  ${C_TXT}${TIT_COL}${RST}  ${PRIO_BADGE}${ST_BADGE} ${C_MUT}${TEC_COL}${RST}"
done

# [TRANSF] OPÇÃO 1: Gráfico de Barras de Alta Definição em Bash Puro
render_bar() {
  local nome="$1"
  local qtd="$2"
  local total="$3"
  local cor="$4"
  local largura_max=32
  local cheios=0
  local pct=0

  if [ "$total" -gt 0 ]; then
    cheios=$(( qtd * largura_max / total ))
    pct=$(( qtd * 100 / total ))
  fi

  local bar_on=""
  local bar_off=""
  for ((i=0; i<cheios; i++)); do bar_on+="▇"; done
  for ((i=cheios; i<largura_max; i++)); do bar_off+="·"; done

  local lbl_col
  lbl_col=$(pad "$nome" 14)
  printf "  ${C_TXT}%s${RST} ${cor}%s${C_MUT}%s${RST}  ${BLD}${C_TXT}%2d${RST} ${C_MUT}(%3d%%)${RST}\n" \
    "$lbl_col" "$bar_on" "$bar_off" "$qtd" "$pct"
}

echo ""
echo -e "  ${BLD}${C_TXT}OPÇÃO 1 · DISTRIBUIÇÃO POR STATUS${RST} ${C_MUT}(BASH PURO)${RST}"
hr
render_bar "ABERTO" "$ABERTOS" "$TOTAL" "$C_ERR"
render_bar "EM_ANDAMENTO" "$ANDAMENTO" "$TOTAL" "$C_WRN"
render_bar "FECHADO" "$FECHADOS" "$TOTAL" "$C_SUC"

echo ""
echo -e "  ${BLD}${C_TXT}OPÇÃO 1 · DISTRIBUIÇÃO POR PRIORIDADE${RST} ${C_MUT}(BASH PURO)${RST}"
hr
for PRIO in ALTA MEDIA BAIXA; do
  QTD=$(echo "$DADOS_JSON" | jq "[.[] | select(.prioridade == \"$PRIO\")] | length")
  COR="$C_PRI"
  [ "$PRIO" == "ALTA" ] && COR="$C_ERR"
  [ "$PRIO" == "MEDIA" ] && COR="$C_WRN"
  render_bar "$PRIO" "$QTD" "$TOTAL" "$COR"
done

# [TRANSF] OPÇÃO 2: Preparando dados e renderizando gráfico Python (termgraph)
> "$DAT_OUT"
for STATUS in ABERTO EM_ANDAMENTO FECHADO; do
  QTD=$(echo "$DADOS_JSON" | jq "[.[] | select(.status == \"$STATUS\")] | length")
  echo "$STATUS $QTD" >> "$DAT_OUT"
done

# [FLUXO] Exibindo visualização complementar via Python termgraph
if command -v termgraph >/dev/null 2>&1; then
  echo ""
  echo -e "  ${BLD}${C_TXT}OPÇÃO 2 · VISUALIZAÇÃO PYTHON${RST} ${C_PUR}(TERMGRAPH)${RST}"
  hr
  termgraph "$DAT_OUT" --color cyan --width 32 --format '{:.0f}' | sed 's/^/  /'
fi

# [FLUXO] OPÇÃO 3 & Auditoria de Logs: Status consolidado no rodapé
DASH_CODE=$(curl -s -o /dev/null -w "%{http_code}" "$API_BASE/dashboard")
echo ""
hr
if [ "$DASH_CODE" == "200" ]; then
  echo -e "  ${C_SUC}●${RST} ${C_MUT}Opção 3 (GET /api/v1/dashboard):${RST} ${C_SUC}ATIVO (HTTP 200)${RST}"
else
  echo -e "  ${C_ERR}●${RST} ${C_MUT}Opção 3 (GET /api/v1/dashboard):${RST} ${C_ERR}OFFLINE${RST}"
fi

# [TRANSF] Contagem de incidentes (HTTP 400/404) no log de execução
if [ -f "$LOG_EXEC" ]; then
  TOTAL_ERROS=$(grep -E "400|404|erro" "$LOG_EXEC" | wc -l)
  echo -e "  ${C_WRN}▲${RST} ${C_MUT}Auditoria ($LOG_EXEC):${RST} ${BLD}${C_TXT}$TOTAL_ERROS${RST} ${C_MUT}ocorrências 400/404/erro${RST}"
fi
echo ""
