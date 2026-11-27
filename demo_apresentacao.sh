#!/bin/bash

# [FLUXO] Endpoint base da API Express (porta 3009)
BASE="http://localhost:3009/api/v1"

# [FLUXO] Função wrapper para disparar requisições HTTP e imprimir evidências no terminal
executar_passo() {
  local titulo="$1"
  local esperado="$2"
  local comando="$3"

  echo ""
  echo "=================================================================="
  echo " PASSO: $titulo"
  echo " ESPERADO: $esperado"
  echo " COMANDO:  $comando"
  echo "------------------------------------------------------------------"
  eval "$comando"
  echo ""
}

clear
echo "##################################################################"
echo "#   RESUMO E DEMONSTRACAO AO VIVO - API CHAMADOS DE SUPORTE T.I. #"
echo "#   Projeto Integrador PBE1 - SENAI Maua (2026)                  #"
echo "#   Autores: Arthur Walcafre Oliveira & Erick Simionato Santos   #"
echo "##################################################################"

# [FLUXO] 1. Entrada POST: envia payload JSON para criar novo chamado (HTTP 201)
echo ""
echo "=================================================================="
echo " PASSO: 1. Criar novo chamado (POST)"
echo " ESPERADO: HTTP 201 Created"
CMD1="curl -s -i -X POST $BASE/chamados -H 'Content-Type: application/json' -d '{\"titulo\":\"Teclado com defeito\",\"descricao\":\"Tecla Enter falhando\",\"prioridade\":\"ALTA\",\"tecnicoId\":1}'"
echo " COMANDO:  $CMD1"
echo "------------------------------------------------------------------"
RESP1=$(eval "$CMD1")
echo "$RESP1"
# [TRANSF] Parsing da resposta HTTP: isola o JSON da última linha e extrai o .id com jq
CID=$(echo "$RESP1" | tail -n1 | jq -r '.id')
echo ""

# [FLUXO] 2. Consulta GET por parâmetro de rota :id (HTTP 200)
executar_passo \
  "2. Buscar chamado criado por ID (GET /:id)" \
  "HTTP 200 OK" \
  "curl -s -i -X GET $BASE/chamados/$CID"

# [FLUXO] 3. Consulta GET com query params (?status e ?prioridade) para filtragem (HTTP 200)
executar_passo \
  "3. Filtrar chamados por Query Parameters (status=ABERTO & prioridade=ALTA)" \
  "HTTP 200 OK (apenas chamados filtrados)" \
  "curl -s -i -X GET '$BASE/chamados?status=ABERTO&prioridade=ALTA'"

# [FLUXO] 4. Requisição PATCH: envia payload parcial para atualizar status (HTTP 200)
executar_passo \
  "4. Fechar chamado com atualizacao parcial (PATCH)" \
  "HTTP 200 OK (status alterado para FECHADO)" \
  "curl -s -i -X PATCH $BASE/chamados/$CID -H 'Content-Type: application/json' -d '{\"status\":\"FECHADO\"}'"

# [FLUXO] 5. Requisição PUT: envia payload completo para substituir chamado (HTTP 200)
executar_passo \
  "5. Substituir dados completos do chamado (PUT)" \
  "HTTP 200 OK" \
  "curl -s -i -X PUT $BASE/chamados/$CID -H 'Content-Type: application/json' -d '{\"titulo\":\"Teclado substituido\",\"descricao\":\"Troca realizada no setor\",\"prioridade\":\"BAIXA\",\"status\":\"FECHADO\",\"tecnicoId\":1}'"

# [FLUXO] 6. Requisição DELETE: remove o chamado criado pelo ID (HTTP 200)
executar_passo \
  "6. Excluir chamado pelo ID (DELETE)" \
  "HTTP 200 OK (chamado removido)" \
  "curl -s -i -X DELETE $BASE/chamados/$CID"

# [ERRO] 7. Teste de exceção: consulta ID inexistente esperando HTTP 404 Not Found
executar_passo \
  "7. Buscar chamado ja excluido ou inexistente (GET /999)" \
  "HTTP 404 Not Found" \
  "curl -s -i -X GET $BASE/chamados/999"

# [ERRO] 8. Teste de validação crítica: envia payload incompleto esperando HTTP 400 Bad Request
executar_passo \
  "8. Tentar criar chamado sem campos obrigatorios (POST invalido)" \
  "HTTP 400 Bad Request" \
  "curl -s -i -X POST $BASE/chamados -H 'Content-Type: application/json' -d '{\"titulo\":\"Chamado incompleto\"}'"

# [FLUXO] Finalização da suíte de demonstração da API
echo "=================================================================="
echo " DEMONSTRACAO CONCLUIDA COM SUCESSO!"
echo "=================================================================="
