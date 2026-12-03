<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>API de Chamados de Suporte T.I.</title>
<style>
:root{--bg:#fff;--ink:#1f2328;--mute:#59636e;--link:#0969da;--rule:#d1d9e0;--soft:#f6f8fa}
@media (prefers-color-scheme:dark){:root{--bg:#0d1117;--ink:#f0f6fc;--mute:#9198a1;--link:#4493f8;--rule:#3d444d;--soft:#151b23}}
*{box-sizing:border-box}
html{scroll-behavior:smooth}
body{margin:0;background:var(--bg);color:var(--ink);font:16px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI","Noto Sans",Helvetica,Arial,sans-serif}
main{max-width:1012px;margin:0 auto;padding:2rem 1.5rem 4rem}
header{text-align:center;margin-bottom:1.5rem}
h1{font-size:2rem;margin:0 0 1rem;padding-bottom:.3em;border-bottom:1px solid var(--rule)}
h2{font-size:1.75rem;margin:2.2rem 0 1rem;padding-bottom:.3em;border-bottom:1px solid var(--rule)}
h3{font-size:1.4rem;margin:2rem 0 1rem;padding-bottom:.3em;border-bottom:1px solid var(--rule)}
p,ul,ol,table,pre{margin:0 0 1rem}
a{color:var(--link)}
li+li{margin-top:.25rem}
.bd img{height:20px;margin:0 2px;vertical-align:middle}
code{font:85% ui-monospace,SFMono-Regular,Consolas,"Liberation Mono",Menlo,monospace;background:var(--soft);padding:.2em .4em;border-radius:6px}
pre{background:var(--soft);padding:1rem;border-radius:6px;overflow:auto;line-height:1.45}
pre code{background:none;padding:0;font-size:85%}
table{border-collapse:collapse;display:block;overflow:auto;max-width:100%}
th,td{padding:6px 13px;border:1px solid var(--rule);text-align:left;vertical-align:top}
tr:nth-child(2n) td{background:var(--soft)}
th{font-weight:600}
hr{border:0;border-top:1px solid var(--rule);margin:1.5rem 0}
.m{display:inline-block;min-width:3.9rem;text-align:center;font:600 .72rem ui-monospace,Menlo,Consolas,monospace;padding:.15rem .4rem;border-radius:4px;color:#fff}
.get{background:#1d6fb8}.post{background:#1a7f4b}.put{background:#9a5800}.patch{background:#7a4bb5}.del{background:#b3302b}
.eq{color:var(--mute);text-align:center}
</style>
</head>
<body>

<main>
<header>
<h1>🛠️ API de Chamados de Suporte T.I.</h1>
<p><b>Projeto Final Integrador — Back-End 1 (PBE1)</b> SENAI / Binário Tech · Mauá · 2026</p>
<p class="bd"><img src="https://img.shields.io/badge/Node.js-18%2B-339933?logo=nodedotjs&amp;logoColor=white" alt="Node.js 18+">
<img src="https://img.shields.io/badge/Express-4.x-000000?logo=express&amp;logoColor=white" alt="Express 4.x">
<img src="https://img.shields.io/badge/Bash-Automa%C3%A7%C3%A3o-4EAA25?logo=gnubash&amp;logoColor=white" alt="Bash Automação">
<img src="https://img.shields.io/badge/Linux-Debian-A81D33?logo=debian&amp;logoColor=white" alt="Linux Debian">
<img src="https://img.shields.io/badge/status-conclu%C3%ADdo-brightgreen" alt="status concluído"></p>
</header>
<h2 id="sumario">📑 Sumário</h2>
<ol>
<li><a href="#introducao">Introdução</a></li>
<li><a href="#desenvolvimento">Desenvolvimento</a>
<ol>
<li><a href="#equipe">Equipe</a></li>
<li><a href="#tecnologias">Tecnologias</a></li>
<li><a href="#dados">Modelo de dados</a></li>
<li><a href="#estrutura">Estrutura do repositório</a></li>
<li><a href="#execucao">Como executar</a></li>
<li><a href="#endpoints">Endpoints</a></li>
<li><a href="#exemplos">Exemplos com cURL</a></li>
<li><a href="#http">Códigos HTTP</a></li>
<li><a href="#regras">Regras de negócio</a></li>
<li><a href="#scripts">Scripts Bash</a></li>
</ol></li>
<li><a href="#conclusao">Conclusão</a></li>
</ol>

<h2 id="introducao">📌 Introdução</h2>
<p>Esta API REST controla dois recursos de um setor de suporte: técnicos e chamados. Foi escrita em Node.js com Express 4 e guarda tudo em arrays dentro do <code>server.js</code>, sem banco de dados. Um chamado aponta para um técnico pelo campo <code>tecnicoId</code>, e a API confere se esse técnico existe antes de aceitar o vínculo.</p>
<p>Além das rotas de CRUD, há um endpoint de indicadores (<code>/dashboard</code>) e quatro scripts Bash que usam <code>curl</code> e <code>jq</code>: um roda a bateria de testes e gera o log de auditoria, outros dois exportam os chamados para CSV, e o último conduz uma demonstração no terminal. O desenvolvimento e a execução foram feitos em Linux Debian, com o código versionado no GitHub.</p>

<h2 id="desenvolvimento">🧩 Desenvolvimento</h2>

<h3 id="equipe">👥 Equipe</h3>
<table>
<tr><th>Integrante</th><th>Papel</th></tr>
<tr><td>Arthur Walcafre Oliveira</td><td>Desenvolvimento, testes e documentação</td></tr>
<tr><td>Erick Simionato Santos</td><td>Desenvolvimento, testes e documentação</td></tr>
</table>
<p>Orientador: Prof. Irineu Moura Caldeira</p>
<h3 id="tecnologias">🧰 Tecnologias</h3>
<table>
<tr><th>Tecnologia</th><th>Uso</th></tr>
<tr><td>Node.js</td><td>Ambiente de execução</td></tr>
<tr><td>Express 4</td><td>Framework web e roteamento</td></tr>
<tr><td>Bash + cURL + jq</td><td>Automação de testes e leitura de JSON</td></tr>
<tr><td>Linux Debian</td><td>Ambiente de execução e gestão de processos</td></tr>
<tr><td>Git / GitHub</td><td>Versionamento e colaboração</td></tr>
</table>
<h3 id="dados">🧱 Modelo de dados</h3>
<p>Os dados ficam em memória. Ao subir, o servidor já traz dois técnicos (Carlos Silva, <code>REDES</code>, e Ana Souza, <code>HARDWARE</code>) e dois chamados. Um técnico pode ter vários chamados (1:N), ligados por <code>tecnicoId</code>.</p>
<p><b>Técnico</b>, em <code>/api/v1/tecnicos</code></p>
<table>
<tr><th>Campo</th><th>Tipo</th><th>Observação</th></tr>
<tr><td><code>id</code></td><td>número</td><td>Gerado automaticamente</td></tr>
<tr><td><code>nome</code></td><td>texto</td><td>Obrigatório</td></tr>
<tr><td><code>email</code></td><td>texto</td><td>Obrigatório</td></tr>
<tr><td><code>especialidade</code></td><td>texto</td><td>Obrigatório. Ex.: <code>REDES</code>, <code>HARDWARE</code>, <code>SOFTWARE</code></td></tr>
</table>
<p><b>Chamado</b>, em <code>/api/v1/chamados</code></p>
<table>
<tr><th>Campo</th><th>Tipo</th><th>Observação</th></tr>
<tr><td><code>id</code></td><td>número</td><td>Gerado automaticamente</td></tr>
<tr><td><code>titulo</code></td><td>texto</td><td>Obrigatório</td></tr>
<tr><td><code>descricao</code></td><td>texto</td><td>Obrigatório</td></tr>
<tr><td><code>prioridade</code></td><td>texto</td><td>Obrigatório: <code>BAIXA</code>, <code>MEDIA</code> ou <code>ALTA</code></td></tr>
<tr><td><code>status</code></td><td>texto</td><td><code>ABERTO</code> (padrão), <code>EM_ANDAMENTO</code> ou <code>FECHADO</code></td></tr>
<tr><td><code>tecnicoId</code></td><td>número</td><td>Opcional. Deve apontar para um técnico existente</td></tr>
</table>

<h3 id="estrutura">📁 Estrutura do repositório</h3>
<pre><code>projeto-chamados-ti/
├── server.js               # API Express (rotas, validações, dados em memória)
├── testes_automacao.sh     # Script Bash de testes (curl + jq)
├── resultado_execucao.log  # Log de auditoria gerado pelo script
├── gerar_dataset.sh        # Exporta os chamados para dataset_chamados.csv
├── exportar_dataset.sh     # Exporta dataset_analitico.csv, dados_termgraph.dat e mostra painel no terminal
├── demo_apresentacao.sh    # Demonstração passo a passo da API
├── package.json            # Dependências e scripts (start, test)
└── README.md               # Documentação</code></pre>

<h3 id="execucao">🚀 Como executar</h3>
<p>Você precisa de Node.js, npm, Git, curl e jq. No Debian, instale os dois últimos com:</p>
<pre><code>sudo apt update &amp;&amp; sudo apt install -y curl jq</code></pre>
<p>Clone o repositório:</p>
<pre><code>git clone https://github.com/erickssantos-creator/projeto-chamados-ti.git
cd projeto-chamados-ti</code></pre>
<p>Instale as dependências e inicie o servidor:</p>
<pre><code>npm install</code></pre>
<pre><code>npm start</code></pre>
<p>Saída esperada: <code>API de Chamados de T.I. rodando em http://localhost:3009/api/v1</code></p>
<p>A porta 3009 está fixa no <code>server.js</code>. Se o <code>npm start</code> falhar com a porta em uso, há outra instância rodando.</p>
<p><b>Gerenciamento de processos.</b> Para manter a API em background, localizar o processo e encerrá-lo:</p>
<pre><code>npm start &amp;                # sobe a API em background
ps aux | grep node         # localiza o PID do processo
kill -9 &lt;PID&gt;              # encerra o processo</code></pre>

<h3 id="endpoints">📚 Endpoints</h3>
<p>URL base: <code>http://localhost:3009/api/v1</code></p>
<p><b>Técnicos</b></p>
<table>
<tr><th>Método</th><th>Rota</th><th>Entrada</th><th>Comportamento</th></tr>
<tr><td><span class="m get">GET</span></td><td><code>/tecnicos</code></td><td>Query opcional: <code>especialidade</code></td><td>Lista os técnicos, com filtro por especialidade</td></tr>
<tr><td><span class="m get">GET</span></td><td><code>/tecnicos/:id</code></td><td>Path: <code>id</code></td><td>Retorna um técnico</td></tr>
<tr><td><span class="m post">POST</span></td><td><code>/tecnicos</code></td><td>Body: <code>nome</code>, <code>email</code>, <code>especialidade</code></td><td>Cadastra e responde 201</td></tr>
<tr><td><span class="m put">PUT</span></td><td><code>/tecnicos/:id</code></td><td>Body: os três campos</td><td>Substitui o registro. Falta de campo retorna 400</td></tr>
<tr><td><span class="m patch">PATCH</span></td><td><code>/tecnicos/:id</code></td><td>Body: ao menos um dos três campos</td><td>Atualiza parcialmente. Corpo sem campos válidos ou com valor vazio retorna 400</td></tr>
<tr><td><span class="m del">DELETE</span></td><td><code>/tecnicos/:id</code></td><td>Path: <code>id</code></td><td>Remove o técnico e coloca <code>tecnicoId: null</code> nos chamados dele</td></tr>
</table>
<p><b>Chamados</b></p>
<table>
<tr><th>Método</th><th>Rota</th><th>Entrada</th><th>Comportamento</th></tr>
<tr><td><span class="m get">GET</span></td><td><code>/chamados</code></td><td>Query opcionais: <code>status</code>, <code>prioridade</code></td><td>Lista os chamados. Os filtros podem ser combinados</td></tr>
<tr><td><span class="m get">GET</span></td><td><code>/chamados/:id</code></td><td>Path: <code>id</code></td><td>Retorna um chamado</td></tr>
<tr><td><span class="m post">POST</span></td><td><code>/chamados</code></td><td>Body obrigatório: <code>titulo</code>, <code>descricao</code>, <code>prioridade</code>. Opcionais: <code>status</code>, <code>tecnicoId</code></td><td>Cria o chamado (<code>status</code> padrão <code>ABERTO</code>) e responde 201</td></tr>
<tr><td><span class="m put">PUT</span></td><td><code>/chamados/:id</code></td><td>Body obrigatório: <code>titulo</code>, <code>descricao</code>, <code>prioridade</code>, <code>status</code></td><td>Substitui o chamado. Sem <code>tecnicoId</code>, o campo vira <code>null</code></td></tr>
<tr><td><span class="m patch">PATCH</span></td><td><code>/chamados/:id</code></td><td>Body: ao menos um entre <code>titulo</code>, <code>descricao</code>, <code>prioridade</code>, <code>status</code>, <code>tecnicoId</code></td><td>Atualiza só o que foi enviado, validando esses campos. Ex.: fechar um chamado</td></tr>
<tr><td><span class="m del">DELETE</span></td><td><code>/chamados/:id</code></td><td>Path: <code>id</code></td><td>Exclui o chamado</td></tr>
</table>
<p><b>Indicadores</b></p>
<table>
<tr><th>Método</th><th>Rota</th><th>Comportamento</th></tr>
<tr><td><span class="m get">GET</span></td><td><code>/dashboard</code></td><td>Retorna <code>resumo</code> (<code>totalTecnicos</code>, <code>totalChamados</code>, <code>chamadosSemTecnico</code>, <code>taxaResolucao</code>), além de <code>porStatus</code> e <code>porPrioridade</code>. A taxa de resolução é a fração de chamados <code>FECHADO</code>, em texto com uma casa decimal (ex.: <code>"50.0%"</code>)</td></tr>
</table>
<p>Os erros seguem o formato <code>{ "erro": "..." }</code>. Quando faltam campos obrigatórios, a resposta também lista quais: <code>{ "erro": "Campos obrigatórios ausentes", "campos": ["descricao", "prioridade"] }</code>.</p>

<h3 id="exemplos">💻 Exemplos com cURL</h3>
<p>Esta é a mesma sequência de <code>demo_apresentacao.sh</code>. Os exemplos usam o id 5; num servidor recém-iniciado, o primeiro chamado criado recebe id 3, então troque pelo id devolvido no POST.</p>
<p>Criar um chamado:</p>
<pre><code>curl -s -i -X POST http://localhost:3009/api/v1/chamados -H 'Content-Type: application/json' -d '{"titulo":"Teclado com defeito","descricao":"Tecla Enter falhando","prioridade":"ALTA","tecnicoId":1}'</code></pre>
<p>Buscar o chamado criado, por id:</p>
<pre><code>curl -s -i -X GET http://localhost:3009/api/v1/chamados/5</code></pre>
<p>Filtrar por query params (<code>status=ABERTO</code> e <code>prioridade=ALTA</code>):</p>
<pre><code>curl -s -i -X GET 'http://localhost:3009/api/v1/chamados?status=ABERTO&amp;prioridade=ALTA'</code></pre>
<p>Fechar um chamado existente (PATCH):</p>
<pre><code>curl -i -X PATCH http://localhost:3009/api/v1/chamados/1 \
  -H "Content-Type: application/json" \
  -d '{"status":"FECHADO"}'</code></pre>
<p>Fechar o chamado criado, com atualização parcial:</p>
<pre><code>curl -s -i -X PATCH http://localhost:3009/api/v1/chamados/5 -H 'Content-Type: application/json' -d '{"status":"FECHADO"}'</code></pre>
<p>Substituir os dados completos (PUT):</p>
<pre><code>curl -s -i -X PUT http://localhost:3009/api/v1/chamados/5 -H 'Content-Type: application/json' -d '{"titulo":"Teclado substituido","descricao":"Troca realizada no setor","prioridade":"BAIXA","status":"FECHADO","tecnicoId":1}'</code></pre>
<p>Excluir pelo id:</p>
<pre><code>curl -s -i -X DELETE http://localhost:3009/api/v1/chamados/5</code></pre>
<p>Buscar um chamado inexistente (retorna 404):</p>
<pre><code>curl -s -i -X GET http://localhost:3009/api/v1/chamados/999</code></pre>
<p>Criar chamado sem os campos obrigatórios (retorna 400):</p>
<pre><code>curl -s -i -X POST http://localhost:3009/api/v1/chamados -H 'Content-Type: application/json' -d '{"titulo":"Chamado incompleto"}'</code></pre>

<h3 id="http">📋 Códigos HTTP</h3>
<table>
<tr><th>Código</th><th>Significado</th><th>Quando ocorre</th></tr>
<tr><td>200</td><td>OK</td><td>GET, PUT, PATCH e DELETE bem-sucedidos</td></tr>
<tr><td>201</td><td>Created</td><td>POST que cadastrou o registro</td></tr>
<tr><td>400</td><td>Bad Request</td><td>Campos obrigatórios ausentes, JSON malformado, <code>status</code>, <code>prioridade</code> ou técnico inválidos</td></tr>
<tr><td>404</td><td>Not Found</td><td>ID não localizado ou rota inexistente</td></tr>
<tr><td>500</td><td>Internal Server Error</td><td>Exceção não tratada. Resposta: <code>{ "erro": "Erro interno do servidor" }</code></td></tr>
</table>

<h3 id="regras">📐 Regras de negócio</h3>
<ul>
<li>Chamado criado sem <code>status</code> nasce como <code>ABERTO</code>.</li>
<li>Um chamado só pode ser vinculado a um <code>tecnicoId</code> que exista.</li>
<li>Ao remover um técnico, os chamados dele continuam no sistema com <code>tecnicoId: null</code>.</li>
<li>Os filtros por query param ignoram maiúsculas e minúsculas. Os valores enviados no body não: <code>prioridade</code> e <code>status</code> precisam vir exatamente como <code>ALTA</code>, <code>EM_ANDAMENTO</code> e assim por diante.</li>
<li>Reiniciar o servidor restaura os dados iniciais.</li>
</ul>

<h3 id="scripts">🧪 Scripts Bash</h3>
<p>Todos dependem da API rodando em <code>localhost:3009</code> e do <code>jq</code>. Dê permissão de execução antes de usar:</p>
<pre><code>chmod +x testes_automacao.sh gerar_dataset.sh exportar_dataset.sh demo_apresentacao.sh</code></pre>
<p><b>testes_automacao.sh</b> percorre as rotas de técnicos, chamados e remoções. Em cada requisição, compara o status HTTP recebido com o esperado e registra <code>PASSOU</code> ou <code>FALHOU</code>, com um resumo no final. O script redireciona toda a saída para <code>resultado_execucao.log</code>, então o terminal não mostra nada: rode e leia o log em seguida. O <code>npm test</code> executa o mesmo script.</p>
<pre><code>./testes_automacao.sh
cat resultado_execucao.log</code></pre>
<p>O log guarda data e hora, requisições, respostas e o resumo final.</p>
<p><b>gerar_dataset.sh</b> lê <code>GET /chamados</code> e grava <code>dataset_chamados.csv</code> com as colunas <code>ID</code>, <code>TITULO</code>, <code>PRIORIDADE</code>, <code>STATUS</code> e <code>TECNICO_ID</code>. Títulos, prioridades e status saem em caixa alta, e <code>tecnicoId</code> nulo vira <code>SEM_TECNICO</code>. No terminal, imprime a contagem de chamados por status. Termina com código 1 se a API não responder e com 2 se a conversão para CSV falhar.</p>
<p><b>exportar_dataset.sh</b> faz uma extração parecida e grava <code>dataset_analitico.csv</code> (títulos em caixa alta, <code>tecnicoId</code> nulo como <code>SEM_TECNICO</code>) e <code>dados_termgraph.dat</code> (uma linha <code>STATUS QUANTIDADE</code> por status). Depois mostra no terminal os totais, a tabela de chamados, gráficos de barras por status e por prioridade, o gráfico do <code>termgraph</code> (só se estiver instalado), o estado do <code>/dashboard</code> e a contagem de ocorrências <code>400</code>, <code>404</code> e <code>erro</code> em <code>resultado_execucao.log</code>. Se a API devolver lista vazia ou código diferente de 200, o script aborta.</p>
<p><b>Como rodar os gráficos.</b> Os gráficos de barras por status e por prioridade (Opção 1) usam só Bash e aparecem sem instalação extra. O gráfico da Opção 2 depende do <code>termgraph</code>, e o script só o exibe se ele estiver instalado. No Debian, o <code>pip</code> global costuma ser bloqueado, então instale em um ambiente virtual dentro do projeto:</p>
<pre><code>sudo apt update &amp;&amp; sudo apt install -y python3 python3-venv python3-pip jq curl
cd ~/curso-pbe1/projeto-chamados-ti
python3 -m venv .venv
.venv/bin/pip install termgraph</code></pre>
<p>O script já inclui <code>$PWD/.venv/bin</code> no <code>PATH</code>, então não é preciso ativar o venv, mas é preciso rodá-lo a partir da pasta do projeto. Com a API no ar, execute:</p>
<pre><code>npm start &amp;
chmod +x exportar_dataset.sh
./exportar_dataset.sh</code></pre>
<p>Para ver só o gráfico do <code>termgraph</code> a partir do arquivo gerado:</p>
<pre><code>.venv/bin/termgraph dados_termgraph.dat --color cyan --width 32 --format '{:.0f}'</code></pre>
<p>Use um terminal com UTF-8 e cores, senão os blocos <code>▇</code> e os badges saem quebrados. A linha de auditoria com a contagem de <code>400</code>, <code>404</code> e <code>erro</code> só aparece se <code>resultado_execucao.log</code> existir; para gerá-lo, rode <code>./testes_automacao.sh</code> antes.</p>
<p><b>demo_apresentacao.sh</b> executa os oito passos da seção de exemplos, na ordem, imprimindo o comando, o resultado esperado e a resposta completa de cada um. Guarda o id do chamado criado no passo 1 e o reutiliza nos passos seguintes.</p>

<h2 id="conclusao">✅ Conclusão</h2>
<p>A API cobre o ciclo completo de técnicos e chamados (listar, buscar, criar, substituir, atualizar parcialmente e excluir), com validação de payload, filtros por query param, integridade entre as duas entidades e status HTTP consistentes. Os scripts permitem verificar tudo isso sem ferramenta gráfica: os testes dão um resultado objetivo por rota, e os exportadores já entregam os chamados em CSV para análise.</p>
<p>O principal limite é a persistência. Com os dados em arrays, qualquer reinicialização apaga o que foi cadastrado, e os ids voltam ao início. Também não há autenticação. Há ainda uma assimetria nas validações: o <code>PATCH /chamados/:id</code> confere <code>prioridade</code>, <code>status</code> e <code>tecnicoId</code>, mas aceita <code>titulo</code> e <code>descricao</code> vazios, enquanto o <code>PATCH /tecnicos/:id</code> rejeita valores vazios. O passo natural para uma versão seguinte é trocar os arrays por um banco e corrigir essa validação.</p>
<p class="eq">Arthur Walcafre Oliveira e Erick Simionato Santos. Orientador: Prof. Irineu Moura Caldeira. SENAI, Mauá, 2026.</p>
</main>
</body>
</html>
