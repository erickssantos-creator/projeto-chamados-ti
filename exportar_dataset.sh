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

# Paleta Executiva Dark + Laranja (ANSI 256)
RST="\033[0m"
BLD="\033[1m"
C_ORG="\033[38;5;208m"   # Laranja Destaque
C_CYN="\033[38;5;39m"    # Azul Ciano
C_SUC="\033[38;5;48m"    # Verde Esmeralda
C_WRN="\033[38;5;214m"   # Âmbar
C_ERR="\033[38;5;196m"   # Vermelho
C_PUR="\033[38;5;141m"   # Roxo
C_MUT="\033[38;5;243m"   # Cinza Secundário
C_LINE="\033[38;5;238m"  # Bordas Sutis
C_TXT="\033[38;5;253m"   # Branco Suave

# Badges e Botão Ativo Laranja
BG_ORG="\033[48;5;208m\033[38;5;16m\033[1m"
BG_ERR="\033[48;5;52m\033[38;5;210m\033[1m"
BG_WRN="\033[48;5;58m\033[38;5;221m\033[1m"
BG_SUC="\033[48;5;22m\033[38;5;120m\033[1m"
BG_INF="\033[48;5;24m\033[38;5;117m\033[1m"

# [FLUXO] Restaura cursor e cores ao encerrar (Q ou Ctrl+C)
cleanup() {
  printf "\033[?25h${RST}\n"
  exit 0
}
trap cleanup EXIT INT TERM
printf "\033[?25l"

# [FLUXO] Funções auxiliares de alinhamento exato UTF-8
pad() {
  local texto="$1"
  local largura="$2"
  [ "$largura" -lt 1 ] && return
  local tam=${#texto}
  if [ "$tam" -gt "$largura" ]; then
    if [ "$largura" -gt 1 ]; then
      printf "%s" "${texto:0:$((largura - 1))}…"
    else
      printf "%s" "${texto:0:1}"
    fi
  else
    printf "%s%*s" "$texto" $((largura - tam)) ""
  fi
}

rep() {
  local char="$1"
  local qtd="$2"
  [ "$qtd" -lt 1 ] && return
  local out=""
  for ((i=0; i<qtd; i++)); do out+="$char"; done
  printf "%s" "$out"
}

# [FLUXO] Extract & Transform: consome API Express e gera arquivos analíticos
carregar_dados() {
  local tmp_resp
  tmp_resp=$(mktemp)
  local meta
  meta=$(curl -s -o "$tmp_resp" -w "%{http_code}|%{time_total}" "$API_URL")
  HTTP_CODE="${meta%%|*}"
  local tempo_sec="${meta##*|}"
  TEMPO_MS=$(awk "BEGIN {printf \"%.0f\", $tempo_sec * 1000}")
  DADOS_JSON=$(cat "$tmp_resp")
  rm -f "$tmp_resp"

  # [ERRO] Valida resposta HTTP 200 e presença de registros
  if [ "$HTTP_CODE" != "200" ] || [ -z "$DADOS_JSON" ] || [ "$DADOS_JSON" == "[]" ]; then
    printf "\033[?25h"
    echo -e "\n  ${C_ERR}${BLD}✖ [ERRO]${RST} Falha na extração (HTTP ${HTTP_CODE:-000}) em ${BLD}$API_URL${RST}\n"
    exit 1
  fi

  # [TRANSF] Normaliza payload JSON para dataset_analitico.csv
  echo "$DADOS_JSON" | jq -r '
    (["ID","TITULO","PRIORIDADE","STATUS","TECNICO_ID"] | @csv),
    (.[] | [.id, (.titulo | ascii_upcase), .prioridade, .status, (.tecnicoId // "SEM_TECNICO")] | @csv)
  ' > "$CSV_OUT"

  # [ERRO] Verifica se o CSV foi gravado corretamente
  if [ ! -s "$CSV_OUT" ]; then
    printf "\033[?25h"
    echo -e "\n  ${C_ERR}${BLD}✖ [ERRO]${RST} Falha ao gravar o arquivo ${BLD}$CSV_OUT${RST}\n"
    exit 1
  fi

  BYTES_CSV=$(wc -c < "$CSV_OUT" | tr -d ' ')
  TOTAL=$(echo "$DADOS_JSON" | jq 'length')
  ABERTOS=$(echo "$DADOS_JSON" | jq '[.[] | select(.status == "ABERTO")] | length')
  ANDAMENTO=$(echo "$DADOS_JSON" | jq '[.[] | select(.status == "EM_ANDAMENTO")] | length')
  FECHADOS=$(echo "$DADOS_JSON" | jq '[.[] | select(.status == "FECHADO")] | length')

  ALTA=$(echo "$DADOS_JSON" | jq '[.[] | select(.prioridade == "ALTA")] | length')
  MEDIA=$(echo "$DADOS_JSON" | jq '[.[] | select(.prioridade == "MEDIA")] | length')
  BAIXA=$(echo "$DADOS_JSON" | jq '[.[] | select(.prioridade == "BAIXA")] | length')

  TAXA=0; PCT_AB=0; PCT_AN=0
  if [ "$TOTAL" -gt 0 ]; then
    TAXA=$(( FECHADOS * 100 / TOTAL ))
    PCT_AB=$(( ABERTOS * 100 / TOTAL ))
    PCT_AN=$(( ANDAMENTO * 100 / TOTAL ))
  fi

  # [TRANSF] Gera arquivo de entrada para Python termgraph
  > "$DAT_OUT"
  for ST in ABERTO EM_ANDAMENTO FECHADO; do
    local q
    q=$(echo "$DADOS_JSON" | jq "[.[] | select(.status == \"$ST\")] | length")
    echo "$ST $q" >> "$DAT_OUT"
  done

  TMP_DASH=$(mktemp)
  DASH_CODE=$(curl -s -o "$TMP_DASH" -w "%{http_code}" "$API_BASE/dashboard")
  DASH_JSON=$(cat "$TMP_DASH")
  rm -f "$TMP_DASH"

  TOTAL_ERROS=0
  [ -f "$LOG_EXEC" ] && TOTAL_ERROS=$(grep -E "400|404|erro" "$LOG_EXEC" | wc -l | tr -d ' ')
  ULTIMA_ATT=$(date '+%d/%m/%Y %H:%M:%S')
}

# [TRANSF] Constrói barra horizontal limpa (sem blocos pixelados)
make_bar_line() {
  local label="$1"
  local qtd="$2"
  local total="$3"
  local cor="$4"
  local largura_barra="$5"
  local fill=0
  local pct=0

  if [ "$total" -gt 0 ]; then
    fill=$(( qtd * largura_barra / total ))
    pct=$(( qtd * 100 / total ))
  fi

  local b_on b_off lbl_fmt num_fmt
  b_on=$(rep "▇" "$fill")
  b_off=$(rep "·" $((largura_barra - fill)))
  lbl_fmt=$(pad "$label" 14)
  num_fmt=$(printf "%3d (%3d%%)" "$qtd" "$pct")

  printf "${C_TXT}%s ${cor}%s${C_LINE}%s ${BLD}${C_TXT}%s${RST}" \
    "$lbl_fmt" "$b_on" "$b_off" "$num_fmt"
}

# ==============================================================================
# RENDERIZAÇÃO EM TELA INTEIRA (SIDEBAR ESQUERDA + PAINEL DIREITO)
# ==============================================================================
render_tela() {
  COLS=$(tput cols 2>/dev/null || echo "${COLUMNS:-120}")
  LINES_TERM=$(tput lines 2>/dev/null || echo "${LINES:-34}")
  [ -z "$COLS" ] || [ "$COLS" -lt 92 ] && COLS=105
  [ -z "$LINES_TERM" ] || [ "$LINES_TERM" -lt 26 ] && LINES_TERM=28

  SIDE_W=26
  MAIN_W=$((COLS - SIDE_W - 3))
  BODY_ROWS=$((LINES_TERM - 2))

  # 1. Monta as linhas da Barra Lateral Esquerda (largura fixa exata: 26 chars)
  declare -a SIDE
  SIDE[0]="  ${C_ORG}${BLD}$(pad "◆ BINÁRIO TECH" 24)${RST}"
  SIDE[1]="  ${C_MUT}$(pad "IT Support Intelligence" 24)${RST}"
  SIDE[2]="${C_LINE}$(rep "─" 26)${RST}"
  SIDE[3]="$(printf '%26s' '')"

  local itens=(
    "1:[1] Visão Geral"
    "2:[2] Status (Bash)"
    "3:[3] Prioridades"
    "4:[4] Python Termgraph"
    "5:[5] Dataset CSV"
    "6:[6] Auditoria & Logs"
  )

  local idx=4
  for item in "${itens[@]}"; do
    local key="${item%%:*}"
    local txt="${item#*:}"
    if [ "$ABA" == "$key" ]; then
      SIDE[$idx]=" ${BG_ORG} $(pad "$txt" 22) ${RST} "
    else
      SIDE[$idx]="  ${C_TXT}$(pad "$txt" 23)${RST} "
    fi
    ((idx++))
  done

  # Preenche meio da sidebar até o card de Meta/SLA no rodapé
  local sla_start=$((BODY_ROWS - 7))
  [ "$sla_start" -lt 11 ] && sla_start=11
  while [ "$idx" -lt "$sla_start" ]; do
    SIDE[$idx]="$(printf '%26s' '')"
    ((idx++))
  done

  local sla_fill=$(( TAXA * 22 / 100 ))
  local sla_on sla_off
  sla_on=$(rep "━" "$sla_fill")
  sla_off=$(rep "━" $((22 - sla_fill)))

  SIDE[$idx]="${C_LINE}$(rep "─" 26)${RST}"; ((idx++))
  SIDE[$idx]="  ${C_MUT}${BLD}$(pad "META DE RESOLUÇÃO (SLA)" 24)${RST}"; ((idx++))
  SIDE[$idx]="  ${BLD}${C_TXT}$(pad "$FECHADOS / $TOTAL chamados" 24)${RST}"; ((idx++))
  SIDE[$idx]="  ${C_ORG}${sla_on}${C_LINE}${sla_off}${RST}  "; ((idx++))
  SIDE[$idx]="  ${C_MUT}$(pad "Concluídos: ${TAXA}%" 24)${RST}"; ((idx++))
  if [ "$DASH_CODE" == "200" ]; then
    SIDE[$idx]="  ${BG_SUC} $(pad "● API :3009 HTTP 200" 20) ${RST}  "
  else
    SIDE[$idx]="  ${BG_ERR} $(pad "✖ API :3009 OFFLINE" 20) ${RST}  "
  fi
  ((idx++))
  SIDE[$idx]="  ${C_MUT}$(pad "[R] Atualizar  [Q] Sair" 24)${RST}"

  # 2. Monta as linhas do Painel Principal Direito (largura MAIN_W)
  declare -a MAIN
  local m=0

  # Cabeçalho Superior
  local top_left="CHAMADOS T.I. · DATA PIPELINE DASHBOARD"
  local top_right="Latência: ${TEMPO_MS}ms · ${ULTIMA_ATT}"
  local gap_top=$((MAIN_W - ${#top_left} - ${#top_right}))
  [ "$gap_top" -lt 2 ] && gap_top=2
  MAIN[$m]="${BLD}${C_TXT}${top_left}${RST}$(printf '%*s' "$gap_top" '')${C_ORG}${top_right}${RST}"; ((m++))
  MAIN[$m]="${C_LINE}$(rep "─" "$MAIN_W")${RST}"; ((m++))

  # Faixa de 5 KPIs divididos por │
  local kw=$(( (MAIN_W - 12) / 5 ))
  [ "$kw" -lt 12 ] && kw=12
  MAIN[$m]="${C_MUT}$(pad "TOTAL CHAMADOS" "$kw")${C_LINE} │ ${C_MUT}$(pad "FILA ABERTA" "$kw")${C_LINE} │ ${C_MUT}$(pad "EM ANDAMENTO" "$kw")${C_LINE} │ ${C_MUT}$(pad "RESOLVIDOS" "$kw")${C_LINE} │ ${C_MUT}$(pad "AUDITORIA LOG" "$kw")${RST}"; ((m++))
  MAIN[$m]="${BLD}${C_TXT}$(pad "$TOTAL" "$kw")${RST}${C_LINE} │ ${BLD}${C_CYN}$(pad "$ABERTOS" "$kw")${RST}${C_LINE} │ ${BLD}${C_WRN}$(pad "$ANDAMENTO" "$kw")${RST}${C_LINE} │ ${BLD}${C_SUC}$(pad "$FECHADOS" "$kw")${RST}${C_LINE} │ ${BLD}${C_ORG}$(pad "$TOTAL_ERROS" "$kw")${RST}"; ((m++))
  MAIN[$m]="${C_SUC}$(pad "▲ 100% CSV" "$kw")${C_LINE} │ ${C_CYN}$(pad "▲ ${PCT_AB}% ABERTO" "$kw")${C_LINE} │ ${C_WRN}$(pad "● ${PCT_AN}% ATIVO" "$kw")${C_LINE} │ ${C_SUC}$(pad "▲ ${TAXA}% SLA" "$kw")${C_LINE} │ ${C_ERR}$(pad "▲ 400/404/erro" "$kw")${RST}"; ((m++))
  MAIN[$m]="${C_LINE}$(rep "─" "$MAIN_W")${RST}"; ((m++))

  local bar_w=$((MAIN_W - 28))
  [ "$bar_w" -lt 20 ] && bar_w=20
  local tit_w=$((MAIN_W - 50))
  [ "$tit_w" -lt 18 ] && tit_w=18

  # Conteúdo dinâmico conforme a aba selecionada (1 a 6)
  case "$ABA" in
    1)
      MAIN[$m]="${BLD}${C_ORG}DISTRIBUIÇÃO POR STATUS${RST} ${C_MUT}(OPÇÃO 1 · BASH PURO)${RST}"; ((m++))
      MAIN[$m]="$(make_bar_line "ABERTO" "$ABERTOS" "$TOTAL" "$C_CYN" "$bar_w")"; ((m++))
      MAIN[$m]="$(make_bar_line "EM_ANDAMENTO" "$ANDAMENTO" "$TOTAL" "$C_WRN" "$bar_w")"; ((m++))
      MAIN[$m]="$(make_bar_line "FECHADO" "$FECHADOS" "$TOTAL" "$C_SUC" "$bar_w")"; ((m++))
      MAIN[$m]="${C_LINE}$(rep "─" "$MAIN_W")${RST}"; ((m++))

      MAIN[$m]="${BLD}${C_ORG}DISTRIBUIÇÃO POR PRIORIDADE${RST} ${C_MUT}(OPÇÃO 1 · BASH PURO)${RST}"; ((m++))
      MAIN[$m]="$(make_bar_line "ALTA" "$ALTA" "$TOTAL" "$C_ERR" "$bar_w")"; ((m++))
      MAIN[$m]="$(make_bar_line "MEDIA" "$MEDIA" "$TOTAL" "$C_ORG" "$bar_w")"; ((m++))
      MAIN[$m]="$(make_bar_line "BAIXA" "$BAIXA" "$TOTAL" "$C_CYN" "$bar_w")"; ((m++))
      MAIN[$m]="${C_LINE}$(rep "─" "$MAIN_W")${RST}"; ((m++))

      MAIN[$m]="${BLD}${C_ORG}DATASET ANALÍTICO${RST} ${C_MUT}($CSV_OUT · ${BYTES_CSV} bytes)${RST}"; ((m++))
      MAIN[$m]="${C_MUT}${BLD}$(pad "ID" 5) $(pad "TÍTULO" "$tit_w") $(pad "PRIORIDADE" 12) $(pad "STATUS" 15) $(pad "TÉCNICO" 11)${RST}"; ((m++))

      while IFS='|' read -r ID TITULO PRIO STATUS TEC; do
        [ "$m" -ge $((BODY_ROWS - 2)) ] && break
        local id_c tit_c tec_t tec_c p_b s_b
        id_c=$(pad "#$ID" 5)
        tit_c=$(pad "$TITULO" "$tit_w")
        tec_t="TEC-$TEC"; [ "$TEC" == "SEM_TECNICO" ] && tec_t="SEM_TECNICO"
        tec_c=$(pad "$tec_t" 11)
        case "$PRIO" in
          ALTA)  p_b="${BG_ERR} $(pad "$PRIO" 8) ${RST}  " ;;
          MEDIA) p_b="${BG_WRN} $(pad "$PRIO" 8) ${RST}  " ;;
          *)     p_b="${BG_INF} $(pad "$PRIO" 8) ${RST}  " ;;
        esac
        case "$STATUS" in
          ABERTO)       s_b="${BG_ERR} $(pad "$STATUS" 12) ${RST} " ;;
          EM_ANDAMENTO) s_b="${BG_WRN} $(pad "$STATUS" 12) ${RST} " ;;
          *)            s_b="${BG_SUC} $(pad "$STATUS" 12) ${RST} " ;;
        esac
        MAIN[$m]="${C_MUT}${id_c}${RST} ${C_TXT}${tit_c}${RST} ${p_b}${s_b} ${C_MUT}${tec_c}${RST}"; ((m++))
      done < <(echo "$DADOS_JSON" | jq -r '.[] | "\(.id)|\(.titulo | ascii_upcase)|\(.prioridade)|\(.status)|\(.tecnicoId // "SEM_TECNICO")"')
      ;;

    2)
      MAIN[$m]="${BLD}${C_ORG}GRÁFICO 1 · DISTRIBUIÇÃO POR STATUS${RST} ${C_MUT}(BASH PURO · LARGURA TOTAL)${RST}"; ((m++))
      MAIN[$m]=""; ((m++))
      MAIN[$m]="$(make_bar_line "ABERTO" "$ABERTOS" "$TOTAL" "$C_CYN" "$bar_w")"; ((m++))
      MAIN[$m]=""; ((m++))
      MAIN[$m]="$(make_bar_line "EM_ANDAMENTO" "$ANDAMENTO" "$TOTAL" "$C_WRN" "$bar_w")"; ((m++))
      MAIN[$m]=""; ((m++))
      MAIN[$m]="$(make_bar_line "FECHADO" "$FECHADOS" "$TOTAL" "$C_SUC" "$bar_w")"; ((m++))
      MAIN[$m]=""; ((m++))
      MAIN[$m]="${C_LINE}$(rep "─" "$MAIN_W")${RST}"; ((m++))
      MAIN[$m]="${C_MUT}▸ [FLUXO] Fonte: ${C_TXT}$API_URL${RST} · ${C_SUC}Taxa de Resolução: ${BLD}${TAXA}%${RST}"; ((m++))
      ;;

    3)
      MAIN[$m]="${BLD}${C_ORG}GRÁFICO 2 · DISTRIBUIÇÃO POR PRIORIDADE${RST} ${C_MUT}(BASH PURO · LARGURA TOTAL)${RST}"; ((m++))
      MAIN[$m]=""; ((m++))
      MAIN[$m]="$(make_bar_line "ALTA" "$ALTA" "$TOTAL" "$C_ERR" "$bar_w")"; ((m++))
      MAIN[$m]=""; ((m++))
      MAIN[$m]="$(make_bar_line "MEDIA" "$MEDIA" "$TOTAL" "$C_ORG" "$bar_w")"; ((m++))
      MAIN[$m]=""; ((m++))
      MAIN[$m]="$(make_bar_line "BAIXA" "$BAIXA" "$TOTAL" "$C_CYN" "$bar_w")"; ((m++))
      MAIN[$m]=""; ((m++))
      MAIN[$m]="${C_LINE}$(rep "─" "$MAIN_W")${RST}"; ((m++))
      MAIN[$m]="${C_MUT}▸ [TRANSF] Criticidade calculada a partir de ${C_TXT}$CSV_OUT${RST}"; ((m++))
      ;;

    4)
      MAIN[$m]="${BLD}${C_ORG}GRÁFICO 3 · VISUALIZAÇÃO PYTHON${RST} ${C_PUR}(TERMGRAPH)${RST}"; ((m++))
      MAIN[$m]=""; ((m++))
      if command -v termgraph >/dev/null 2>&1; then
        local tw=$((MAIN_W - 22))
        [ "$tw" -lt 20 ] && tw=20
        while IFS= read -r tg_line; do
          MAIN[$m]="${C_CYN}${tg_line}${RST}"; ((m++))
        done < <(termgraph "$DAT_OUT" --color cyan --width "$tw" --format '{:.0f}')
      else
        MAIN[$m]="${C_ERR}[ERRO] Pacote Python termgraph não instalado.${RST}"; ((m++))
      fi
      MAIN[$m]=""; ((m++))
      MAIN[$m]="${C_LINE}$(rep "─" "$MAIN_W")${RST}"; ((m++))
      MAIN[$m]="${C_MUT}▸ [TRANSF] Arquivo alimentador: ${C_TXT}$DAT_OUT${RST}"; ((m++))
      ;;

    5)
      MAIN[$m]="${BLD}${C_ORG}TABELA 4 · DATASET ANALÍTICO COMPLETO${RST} ${C_MUT}($CSV_OUT · ${BYTES_CSV} bytes)${RST}"; ((m++))
      MAIN[$m]="${C_MUT}${BLD}$(pad "ID" 5) $(pad "TÍTULO" "$tit_w") $(pad "PRIORIDADE" 12) $(pad "STATUS" 15) $(pad "TÉCNICO" 11)${RST}"; ((m++))
      while IFS='|' read -r ID TITULO PRIO STATUS TEC; do
        local id_c tit_c tec_t tec_c p_b s_b
        id_c=$(pad "#$ID" 5)
        tit_c=$(pad "$TITULO" "$tit_w")
        tec_t="TEC-$TEC"; [ "$TEC" == "SEM_TECNICO" ] && tec_t="SEM_TECNICO"
        tec_c=$(pad "$tec_t" 11)
        case "$PRIO" in
          ALTA)  p_b="${BG_ERR} $(pad "$PRIO" 8) ${RST}  " ;;
          MEDIA) p_b="${BG_WRN} $(pad "$PRIO" 8) ${RST}  " ;;
          *)     p_b="${BG_INF} $(pad "$PRIO" 8) ${RST}  " ;;
        esac
        case "$STATUS" in
          ABERTO)       s_b="${BG_ERR} $(pad "$STATUS" 12) ${RST} " ;;
          EM_ANDAMENTO) s_b="${BG_WRN} $(pad "$STATUS" 12) ${RST} " ;;
          *)            s_b="${BG_SUC} $(pad "$STATUS" 12) ${RST} " ;;
        esac
        MAIN[$m]="${C_MUT}${id_c}${RST} ${C_TXT}${tit_c}${RST} ${p_b}${s_b} ${C_MUT}${tec_c}${RST}"; ((m++))
      done < <(echo "$DADOS_JSON" | jq -r '.[] | "\(.id)|\(.titulo | ascii_upcase)|\(.prioridade)|\(.status)|\(.tecnicoId // "SEM_TECNICO")"')
      MAIN[$m]=""; ((m++))
      MAIN[$m]="${C_LINE}$(rep "─" "$MAIN_W")${RST}"; ((m++))
      MAIN[$m]="${C_MUT}Conteúdo bruto CSV (${CSV_OUT}):${RST}"; ((m++))
      while IFS= read -r csv_l; do
        [ "$m" -ge $((BODY_ROWS - 1)) ] && break
        MAIN[$m]="${C_CYN}$(pad "$csv_l" "$MAIN_W")${RST}"; ((m++))
      done < "$CSV_OUT"
      ;;

    6)
      MAIN[$m]="${BLD}${C_ORG}AUDITORIA DE LOGS & ENDPOINT /DASHBOARD${RST} ${C_MUT}(OPÇÃO 3 + PASSO 4)${RST}"; ((m++))
      MAIN[$m]="${C_WRN}▲ Ocorrências de erro (400/404/erro) em ${LOG_EXEC}: ${BLD}${TOTAL_ERROS}${RST}"; ((m++))
      MAIN[$m]="${C_LINE}$(rep "─" "$MAIN_W")${RST}"; ((m++))
      MAIN[$m]="${C_MUT}Resposta ao vivo de GET /api/v1/dashboard:${RST}"; ((m++))
      while IFS= read -r j_line; do
        [ "$m" -ge $((BODY_ROWS - 1)) ] && break
        MAIN[$m]="${C_SUC}$(pad "$j_line" "$MAIN_W")${RST}"; ((m++))
      done < <(echo "$DASH_JSON" | jq .)
      ;;
  esac

  # 3. Desenha a tela combinando Sidebar Esquerda + Divisor Vertical + Painel Direito
  clear
  echo ""
  local total_rows=$BODY_ROWS
  [ "${#MAIN[@]}" -gt "$total_rows" ] && total_rows=${#MAIN[@]}

  for ((r=0; r<total_rows; r++)); do
    local left_cell="${SIDE[$r]}"
    [ -z "$left_cell" ] && left_cell="$(printf '%26s' '')"
    local right_cell="${MAIN[$r]}"
    echo -e "${left_cell}${C_LINE}│${RST} ${right_cell}"
  done
}

# ==============================================================================
# LOOP INTERATIVO DO MINI APLICATIVO
# ==============================================================================
ABA="1"
carregar_dados

while true; do
  render_tela
  read -rsn1 TECLA
  case "$TECLA" in
    1|2|3|4|5|6) ABA="$TECLA" ;;
    r|R) carregar_dados ;;
    q|Q) cleanup ;;
  esac
done

