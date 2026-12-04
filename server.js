const express = require('express');
const app = express();
const PORT = 3009;
const BASE = '/api/v1';

const path = require('path');

// [FLUXO] Middleware de entrada: faz parsing do JSON e garante req.body inicializado
app.use(express.json());
app.use((req, res, next) => {
  req.body = req.body || {};
  next();
});

// ---------- Tempo real (Server-Sent Events) para o painel dos técnicos ----------
const clientesSSE = new Set();

// [FLUXO] Avisa todos os painéis abertos que os dados mudaram
const avisarPaineis = () => {
  clientesSSE.forEach((client) => client.write('event: atualizar\ndata: {}\n\n'));
};

// [FLUXO] Toda escrita (POST/PUT/PATCH/DELETE) bem-sucedida na API dispara a atualização dos painéis
app.use((req, res, next) => {
  if (req.method !== 'GET') {
    res.on('finish', () => {
      // [ERRO] Respostas 4xx/5xx não alteraram dados, então não notificam
      if (res.statusCode < 400) avisarPaineis();
    });
  }
  next();
});

// ---------- "Banco de Dados" em Memória ----------
const STATUS_VALIDOS = ['ABERTO', 'EM_ANDAMENTO', 'FECHADO'];
const PRIORIDADES_VALIDAS = ['BAIXA', 'MEDIA', 'ALTA'];

let tecnicos = [
  { id: 1, nome: 'Carlos Silva', email: 'carlos@empresa.com', especialidade: 'REDES' },
  { id: 2, nome: 'Ana Souza', email: 'ana@empresa.com', especialidade: 'HARDWARE' },
];

let chamados = [
  { id: 1, titulo: 'Internet caiu', descricao: 'Sem conexão na sala 3', prioridade: 'ALTA', status: 'ABERTO', tecnicoId: 1 },
  { id: 2, titulo: 'Monitor sem imagem', descricao: 'Monitor do financeiro não liga', prioridade: 'MEDIA', status: 'EM_ANDAMENTO', tecnicoId: 2 },
];

let proximoTecnicoId = 3;
let proximoChamadoId = 3;

// ---------- Funções Auxiliares e Validações ----------
// [ERRO] Verifica se um valor obrigatório está indefinido, nulo ou vazio
const vazio = (v) => v === undefined || v === null || String(v).trim() === '';

// [ERRO] Filtra e retorna os campos obrigatórios ausentes no payload
const camposFaltando = (body, campos) => campos.filter((c) => vazio(body[c]));

// [TRANSF] Extrai apenas os campos permitidos do corpo da requisição
const pegarCampos = (body, campos) => {
  const obj = {};
  campos.forEach((c) => {
    if (body[c] !== undefined) obj[c] = body[c];
  });
  return obj;
};

// [ERRO] Valida regras de negócio (prioridade, status e existência do técnico)
function validarChamado(dados) {
  if (dados.prioridade !== undefined && !PRIORIDADES_VALIDAS.includes(dados.prioridade)) {
    return `prioridade deve ser uma de: ${PRIORIDADES_VALIDAS.join(', ')}`;
  }
  if (dados.status !== undefined && !STATUS_VALIDOS.includes(dados.status)) {
    return `status deve ser um de: ${STATUS_VALIDOS.join(', ')}`;
  }
  if (
    dados.tecnicoId !== undefined &&
    dados.tecnicoId !== null &&
    !tecnicos.find((t) => t.id === Number(dados.tecnicoId))
  ) {
    return 'tecnicoId informado não existe';
  }
  return null;
}

// =====================================================
//                      1. TÉCNICOS
// =====================================================
const CAMPOS_TECNICO = ['nome', 'email', 'especialidade'];

// [FLUXO] Entrada GET para listar técnicos (suporta query param ?especialidade)
app.get(`${BASE}/tecnicos`, (req, res) => {
  let resultado = tecnicos;
  if (req.query.especialidade) {
    // [TRANSF] Filtra técnicos normalizando especialidade em caixa baixa
    resultado = resultado.filter(
      (t) => t.especialidade.toLowerCase() === req.query.especialidade.toLowerCase()
    );
  }
  // [FLUXO] Saída da lista de técnicos (HTTP 200)
  res.status(200).json(resultado);
});

// [FLUXO] Entrada GET para buscar técnico por parâmetro de rota :id
app.get(`${BASE}/tecnicos/:id`, (req, res) => {
  // [TRANSF] Converte req.params.id para número e localiza registro
  const tecnico = tecnicos.find((t) => t.id === Number(req.params.id));
  // [ERRO] Retorna 404 caso o técnico não exista
  if (!tecnico) return res.status(404).json({ erro: 'Técnico não encontrado' });
  // [FLUXO] Saída do técnico encontrado (HTTP 200)
  res.status(200).json(tecnico);
});

// [FLUXO] Entrada POST com req.body para cadastrar novo técnico
app.post(`${BASE}/tecnicos`, (req, res) => {
  // [ERRO] Validação crítica de campos obrigatórios (HTTP 400)
  const faltando = camposFaltando(req.body, CAMPOS_TECNICO);
  if (faltando.length) {
    return res.status(400).json({ erro: 'Campos obrigatórios ausentes', campos: faltando });
  }
  // [TRANSF] Monta novo objeto com ID incremental e campos filtrados
  const novo = { id: proximoTecnicoId++, ...pegarCampos(req.body, CAMPOS_TECNICO) };
  tecnicos.push(novo);
  // [FLUXO] Saída confirmando criação do técnico (HTTP 201)
  res.status(201).json(novo);
});

// [FLUXO] Entrada PUT com req.body para atualização completa de técnico
app.put(`${BASE}/tecnicos/:id`, (req, res) => {
  // [TRANSF] Converte :id para número e localiza técnico
  const tecnico = tecnicos.find((t) => t.id === Number(req.params.id));
  // [ERRO] Retorna 404 se o técnico não for encontrado
  if (!tecnico) return res.status(404).json({ erro: 'Técnico não encontrado' });

  // [ERRO] Valida presença de todos os campos obrigatórios (HTTP 400)
  const faltando = camposFaltando(req.body, CAMPOS_TECNICO);
  if (faltando.length) {
    return res.status(400).json({ erro: 'Campos obrigatórios ausentes', campos: faltando });
  }
  // [TRANSF] Atualiza todas as propriedades do técnico em memória
  Object.assign(tecnico, pegarCampos(req.body, CAMPOS_TECNICO));
  // [FLUXO] Saída do técnico atualizado (HTTP 200)
  res.status(200).json(tecnico);
});

// [FLUXO] Entrada PATCH com req.body para atualização parcial de técnico
app.patch(`${BASE}/tecnicos/:id`, (req, res) => {
  // [TRANSF] Converte :id para número e localiza técnico
  const tecnico = tecnicos.find((t) => t.id === Number(req.params.id));
  // [ERRO] Retorna 404 se o técnico não for encontrado
  if (!tecnico) return res.status(404).json({ erro: 'Técnico não encontrado' });

  // [TRANSF] Extrai apenas os campos válidos enviados no payload
  const dados = pegarCampos(req.body, CAMPOS_TECNICO);
  // [ERRO] Rejeita requisição sem nenhum campo atualizável (HTTP 400)
  if (Object.keys(dados).length === 0) {
    return res.status(400).json({ erro: `Envie ao menos um campo: ${CAMPOS_TECNICO.join(', ')}` });
  }
  // [ERRO] Impede atualização de campos com valores vazios (HTTP 400)
  const vazios = Object.keys(dados).filter((c) => vazio(dados[c]));
  if (vazios.length) {
    return res.status(400).json({ erro: 'Campos não podem ser vazios', campos: vazios });
  }

  // [TRANSF] Mescla alterações parciais no objeto do técnico
  Object.assign(tecnico, dados);
  // [FLUXO] Saída do técnico atualizado (HTTP 200)
  res.status(200).json(tecnico);
});

// [FLUXO] Entrada DELETE para remover técnico por :id
app.delete(`${BASE}/tecnicos/:id`, (req, res) => {
  // [TRANSF] Converte :id e localiza índice no array
  const indice = tecnicos.findIndex((t) => t.id === Number(req.params.id));
  // [ERRO] Retorna 404 se o técnico não existir
  if (indice === -1) return res.status(404).json({ erro: 'Técnico não encontrado' });

  // [TRANSF] Remove técnico e aplica integridade referencial nos chamados vinculados
  const [removido] = tecnicos.splice(indice, 1);
  chamados.forEach((c) => {
    if (c.tecnicoId === removido.id) c.tecnicoId = null;
  });
  // [FLUXO] Saída confirmando remoção do técnico (HTTP 200)
  res.status(200).json({ mensagem: 'Técnico removido com sucesso', tecnico: removido });
});

// =====================================================
//                      2. CHAMADOS
// =====================================================
const CAMPOS_CHAMADO = ['titulo', 'descricao', 'prioridade', 'status', 'tecnicoId'];
const OBRIGATORIOS_CHAMADO = ['titulo', 'descricao', 'prioridade'];

// [FLUXO] Entrada GET para listar chamados (suporta ?status e ?prioridade)
app.get(`${BASE}/chamados`, (req, res) => {
  let resultado = chamados;
  if (req.query.status) {
    // [TRANSF] Filtra chamados pelo status normalizado
    resultado = resultado.filter((c) => c.status.toLowerCase() === req.query.status.toLowerCase());
  }
  if (req.query.prioridade) {
    // [TRANSF] Filtra chamados pela prioridade normalizada
    resultado = resultado.filter(
      (c) => c.prioridade.toLowerCase() === req.query.prioridade.toLowerCase()
    );
  }
  // [FLUXO] Saída da lista filtrada de chamados (HTTP 200)
  res.status(200).json(resultado);
});

// [FLUXO] Entrada GET para buscar chamado por parâmetro de rota :id
app.get(`${BASE}/chamados/:id`, (req, res) => {
  // [TRANSF] Converte req.params.id para número e localiza chamado
  const chamado = chamados.find((c) => c.id === Number(req.params.id));
  // [ERRO] Retorna 404 se o chamado não existir
  if (!chamado) return res.status(404).json({ erro: 'Chamado não encontrado' });
  // [FLUXO] Saída do chamado encontrado (HTTP 200)
  res.status(200).json(chamado);
});

// [FLUXO] Entrada POST com req.body para abrir novo chamado
app.post(`${BASE}/chamados`, (req, res) => {
  // [ERRO] Valida presença dos campos obrigatórios (HTTP 400)
  const faltando = camposFaltando(req.body, OBRIGATORIOS_CHAMADO);
  if (faltando.length) {
    return res.status(400).json({ erro: 'Campos obrigatórios ausentes', campos: faltando });
  }

  // [ERRO] Valida regras de domínio (prioridade, status e tecnicoId)
  const erro = validarChamado(req.body);
  if (erro) return res.status(400).json({ erro });

  // [TRANSF] Normaliza tipos (tecnicoId numérico) e define status padrão 'ABERTO'
  const novo = {
    id: proximoChamadoId++,
    titulo: req.body.titulo,
    descricao: req.body.descricao,
    prioridade: req.body.prioridade,
    status: req.body.status || 'ABERTO',
    tecnicoId: req.body.tecnicoId !== undefined ? Number(req.body.tecnicoId) : null,
  };
  chamados.push(novo);
  // [FLUXO] Saída confirmando abertura do chamado (HTTP 201)
  res.status(201).json(novo);
});

// [FLUXO] Entrada PUT com req.body para atualização completa de chamado
app.put(`${BASE}/chamados/:id`, (req, res) => {
  // [TRANSF] Converte :id para número e localiza chamado
  const chamado = chamados.find((c) => c.id === Number(req.params.id));
  // [ERRO] Retorna 404 se o chamado não existir
  if (!chamado) return res.status(404).json({ erro: 'Chamado não encontrado' });

  // [ERRO] Valida presença de todos os campos obrigatórios incluindo status (HTTP 400)
  const faltando = camposFaltando(req.body, [...OBRIGATORIOS_CHAMADO, 'status']);
  if (faltando.length) {
    return res.status(400).json({ erro: 'Campos obrigatórios ausentes', campos: faltando });
  }

  // [ERRO] Valida regras de domínio do payload (HTTP 400)
  const erro = validarChamado(req.body);
  if (erro) return res.status(400).json({ erro });

  // [TRANSF] Atualiza e normaliza todos os atributos do chamado
  chamado.titulo = req.body.titulo;
  chamado.descricao = req.body.descricao;
  chamado.prioridade = req.body.prioridade;
  chamado.status = req.body.status;
  chamado.tecnicoId = req.body.tecnicoId !== undefined ? Number(req.body.tecnicoId) : null;
  // [FLUXO] Saída do chamado atualizado (HTTP 200)
  res.status(200).json(chamado);
});

// [FLUXO] Entrada PATCH com req.body para atualização parcial de chamado
app.patch(`${BASE}/chamados/:id`, (req, res) => {
  // [TRANSF] Converte :id para número e localiza chamado
  const chamado = chamados.find((c) => c.id === Number(req.params.id));
  // [ERRO] Retorna 404 se o chamado não existir
  if (!chamado) return res.status(404).json({ erro: 'Chamado não encontrado' });

  // [TRANSF] Extrai apenas os campos válidos enviados no payload
  const dados = pegarCampos(req.body, CAMPOS_CHAMADO);
  // [ERRO] Rejeita requisição sem campos válidos para alteração (HTTP 400)
  if (Object.keys(dados).length === 0) {
    return res.status(400).json({ erro: `Envie ao menos um campo: ${CAMPOS_CHAMADO.join(', ')}` });
  }

  // [ERRO] Valida regras de negócio apenas para os campos enviados (HTTP 400)
  const erro = validarChamado(dados);
  if (erro) return res.status(400).json({ erro });

  // [TRANSF] Normaliza tecnicoId para número e aplica alterações parciais
  if (dados.tecnicoId !== undefined && dados.tecnicoId !== null) {
    dados.tecnicoId = Number(dados.tecnicoId);
  }

  Object.assign(chamado, dados);
  // [FLUXO] Saída do chamado atualizado (HTTP 200)
  res.status(200).json(chamado);
});

// [FLUXO] Entrada DELETE para remover chamado por :id
app.delete(`${BASE}/chamados/:id`, (req, res) => {
  // [TRANSF] Converte :id e localiza índice no array
  const indice = chamados.findIndex((c) => c.id === Number(req.params.id));
  // [ERRO] Retorna 404 se o chamado não existir
  if (indice === -1) return res.status(404).json({ erro: 'Chamado não encontrado' });

  // [TRANSF] Remove chamado da lista em memória
  const [removido] = chamados.splice(indice, 1);
  // [FLUXO] Saída confirmando exclusão do chamado (HTTP 200)
  res.status(200).json({ mensagem: 'Chamado removido com sucesso', chamado: removido });
});

// =====================================================
//               3. DASHBOARD ANALÍTICO (BÔNUS)
// =====================================================

// [FLUXO] Entrada GET para retornar indicadores consolidados da operação
app.get(`${BASE}/dashboard`, (req, res) => {
  // [TRANSF] Agrega chamados por status, por prioridade e calcula taxa de resolução
  const totalChamados = chamados.length;
  const porStatus = chamados.reduce((acc, c) => {
    acc[c.status] = (acc[c.status] || 0) + 1;
    return acc;
  }, {});

  const porPrioridade = chamados.reduce((acc, c) => {
    acc[c.prioridade] = (acc[c.prioridade] || 0) + 1;
    return acc;
  }, {});

  const fechados = porStatus.FECHADO || 0;
  const taxaResolucao = totalChamados > 0
    ? `${((fechados / totalChamados) * 100).toFixed(1)}%`
    : '0.0%';

  // [FLUXO] Saída do resumo executivo em JSON (HTTP 200)
  res.status(200).json({
    resumo: {
      totalTecnicos: tecnicos.length,
      totalChamados,
      chamadosSemTecnico: chamados.filter((c) => c.tecnicoId === null).length,
      taxaResolucao,
    },
    porStatus,
    porPrioridade,
  });
});

// =====================================================
//        4. PÁGINAS WEB (acesso pelo Chrome via IP)
// =====================================================

// [FLUXO] Stream SSE: o painel dos técnicos fica conectado e recebe um aviso a cada mudança
app.get(`${BASE}/stream`, (req, res) => {
  res.set({
    'Content-Type': 'text/event-stream',
    'Cache-Control': 'no-cache',
    Connection: 'keep-alive',
  });
  res.flushHeaders();
  res.write('retry: 3000\n\n');
  clientesSSE.add(res);
  // [ERRO] Remove o cliente da lista quando o navegador fecha a aba ou perde a conexão
  req.on('close', () => clientesSSE.delete(res));
});

// [FLUXO] URL 1: formulário simples para abrir chamados -> http://10.85.198.243:3009/abrir
app.get('/abrir', (req, res) => {
  res.sendFile(path.join(__dirname, 'public', 'abrir.html'));
});

// [FLUXO] URL 2: painel dos técnicos com os 3 gráficos -> http://10.85.198.243:3009/painel
app.get('/painel', (req, res) => {
  res.sendFile(path.join(__dirname, 'public', 'painel.html'));
});

// [FLUXO] Raiz redireciona para o formulário de abertura
app.get('/', (req, res) => res.redirect('/abrir'));

// ---------- Tratamento de Erros Inexistentes / Payload ----------
// [ERRO] Fallback para rotas inexistentes (HTTP 404)
app.use((req, res) => {
  res.status(404).json({ erro: 'Rota não encontrada' });
});

// [ERRO] Middleware global de captura de exceções e JSON malformado (HTTP 400 / 500)
app.use((err, req, res, next) => {
  if (err.type === 'entity.parse.failed') {
    return res.status(400).json({ erro: 'JSON inválido no corpo da requisição' });
  }
  res.status(500).json({ erro: 'Erro interno do servidor' });
});

// [FLUXO] Inicializa o servidor HTTP na porta configurada
app.listen(PORT, () => {
  console.log(`API de Chamados de T.I. rodando em http://localhost:${PORT}${BASE}`);
  console.log(`Abrir chamado:   http://10.85.198.243:${PORT}/abrir`);
  console.log(`Painel técnicos: http://10.85.198.243:${PORT}/painel`);
});

// [FLUXO] (Azul): Entradas de dados, requisições (req.body, req.query), leitura de arquivos/APIs.
// [TRANSF] (Verde): Regras de negócio, filtros (.filter(), .map()), normalização (toUpperCase()), parsing.
// [ERRO] (Vermelho): Validações críticas, exceções (400, 404, 500), pontos de falha ou try/catch.
