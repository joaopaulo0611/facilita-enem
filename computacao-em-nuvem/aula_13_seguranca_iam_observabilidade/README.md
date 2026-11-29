# Aula 13 (+ Aula 15) — Operação Blindagem & War Room

**Disciplina:** Computação em Nuvem (4ª fase CDIA) — Projeto Integrador Radar ENEM
**Temas integrados:** Segurança, IAM e Gestão de Segredos (Aula 13) + Monitoramento, Logs, Alertas e Custos (Aula 15)
**Duração prática:** 90 min (Fase 1: 50 min • Intervalo: 15 min • Fase 2: 40 min)
**Entregas vinculadas:** Bloco 1 do Checklist Unificado (Itens 1 a 7 — Incrementos/EaD 4 e 5)
**Entrega final (AVA):** PDF único + link do GitHub + URL pública até **11/12 às 23:59**

---

## 1. Cenário (War Room)

O lançamento público do **Radar ENEM** é em 24 horas. Uma pré-auditoria apontou:

- suspeita de **credenciais no histórico Git**;
- **exposição excessiva** de portas e permissões;
- **ausência de logs de erro sob carga**;
- **risco de estouro de custos** na nuvem.

Hoje a equipe atua como **DevSecOps / SRE**: 90 minutos para blindar, atacar, quebrar,
diagnosticar e provar que o ambiente está pronto para produção.

---

## 2. Estrutura da pasta

```
aula_13_seguranca_iam_observabilidade/
├── README.md                 <- este guia + ROTEIRO DE EXECUÇÃO (seção 5)
├── RELATORIO.md              <- entregável: tabelas (IAM, métricas, alerta, FinOps) para preencher
└── war-room/                 <- laboratório prático (app + stack + scripts dos 7 itens)
    ├── docker-compose.yml        <- stack segura: só a app publica porta; banco/cache isolados
    ├── .env.example              <- apenas NOMES de chaves (segredos ficam no .env local)
    ├── .gitignore
    ├── .gitleaks.toml            <- regras do gitleaks (inclui a chave da Prova de Fogo)
    ├── app/                      <- Radar ENEM (Flask): /, /health, /status, /nota, /erro
    │   ├── app.py
    │   ├── Dockerfile            <- não-root, HEALTHCHECK, sem segredos nas camadas
    │   ├── .dockerignore
    │   └── requirements.txt
    ├── iam/
    │   └── policy_deny_explicito.json   <- Desafio 1.3: Deny explícito (Item 4)
    ├── scripts/
    │   ├── 01_auditar_segredos.sh       <- Item 3: gitleaks no histórico (local ou Docker)
    │   ├── 02_instalar_hook.sh          <- Item 3: instala o pre-commit (barreira automática)
    │   ├── 03_prova_de_fogo.sh          <- Item 3: Red Team — commit falso deve ser BLOQUEADO
    │   ├── 04_auditar_portas_camadas.sh <- Itens 1 e 2: portas/redes + camadas + teste negativo
    │   ├── 05_observabilidade.sh        <- Item 5: docker stats repouso×carga + rajada mista
    │   ├── teste_carga_obs.py           <- Item 5: 200 reqs/10 threads (2xx/4xx/5xx + p95)
    │   ├── 06_chaos.sh                  <- Itens 5 e 6: injeção de falha, diagnóstico e MTTR
    │   └── 99_limpar.sh                 <- derruba a stack e limpa artefatos
    └── evidencias/
        └── README.md                    <- mapa das 9 evidências (EaD 4 e EaD 5)
```

---

## 3. Pré-requisitos

- Git, Docker em execução e Python 3.
- Acesso ao repositório único do Radar ENEM do grupo.
- `gitleaks` é **opcional**: os scripts caem automaticamente para o gitleaks via Docker
  (`zricethezav/gitleaks:latest`) quando o binário local não existe — útil no Windows.

---

## 4. Preparação (uma vez)

```bash
cd aula_13_seguranca_iam_observabilidade/war-room
cp .env.example .env            # crie o .env local e preencha POSTGRES_PASSWORD / SECRET_KEY
chmod +x scripts/*.sh
docker compose up -d --build    # sobe Radar ENEM (:5000), banco e cache (isolados)
docker compose ps               # confirme que só a app publica porta
curl -s http://localhost:5000/health   # deve responder {"status":"healthy", ...}
```

> O `.env` **não** é versionado. Preencha nele a senha do banco e o `DATABASE_URL`
> (ex.: `postgresql://radar:SUA_SENHA@db:5432/radar`). Nunca escreva segredos no código.

---

## 5. Roteiro de execução (90 min)

Cada passo gera uma evidência do Bloco 1. Rode a partir de `war-room/`.
A tabela completa de evidências está em [`war-room/evidencias/README.md`](war-room/evidencias/README.md).

### Fase 1 — Operação Blindagem (50 min · Itens 1 a 4)

#### Desafio 1.1 — Caça às Chaves + Prova de Fogo (15 min · Item 3)

```bash
bash scripts/01_auditar_segredos.sh     # (1) varre TODO o histórico Git  -> print "limpo"
bash scripts/02_instalar_hook.sh        # (2) instala o pre-commit (barreira automática)
bash scripts/03_prova_de_fogo.sh        # (3) Red Team: commit falso DEVE ser BLOQUEADO -> print
git check-ignore -v war-room/.env       # (4) confirma que o .env está protegido pelo .gitignore
```

- Se o passo (1) achar um segredo **real** no histórico, registre no **Plano de Correção**
  (`RELATORIO.md`) a revogação da chave e a limpeza com `git-filter-repo`/BFG (EaD 4).
- Confira que o `.env.example` tem só **nomes** de chaves, sem valores.

#### Desafio 1.2 — Intrusão de Portas e Camadas Docker (15 min · Itens 1 e 2)

```bash
bash scripts/04_auditar_portas_camadas.sh   # portas/redes + docker history + teste negativo
```

- Esperado: banco `5432` e cache `6379` → **BLOQUEADO (OK)** a partir do host, e a rede
  `radar-back` com `Internal=true`.
- Se algo aparecer **ABERTO (FALHA!)**, remova a publicação da porta no `docker-compose.yml`
  e deixe a comunicação só na rede interna (já é o padrão deste compose).

#### Desafio 1.3 — Menor Privilégio & Blindagem de API (20 min · Item 4)

1. Preencha a **Matriz de Permissões IAM** no `RELATORIO.md` (coluna "Responsável" = integrantes do grupo).
2. Use/adapte a **regra de Deny explícito** em [`war-room/iam/policy_deny_explicito.json`](war-room/iam/policy_deny_explicito.json).
3. Faça a **auditoria anti-BOLA** (OWASP API1): responda em até 3 linhas se há rota de debug,
   exportação bruta ou admin sem auth. No app do laboratório, `/status` expõe só dados não
   sensíveis e não há rota administrativa aberta — documente isso no relatório.

> **Checkpoint antes do intervalo:** salve os prints 1 a 5 (gitleaks limpo, commit bloqueado,
> portas/isolamento, camadas limpas, Matriz IAM).

### Fase 2 — War Room (40 min · Itens 5 a 7)

#### Desafio 2.1 — Telemetria sob carga + caça a erros (15 min · Item 5)

```bash
bash scripts/05_observabilidade.sh      # stats em repouso -> rajada mista -> stats sob carga -> logs
```

- O script já mede CPU/memória em repouso, dispara 200 reqs / 10 threads e coleta os logs.
- Preencha o **quadro comparativo** (repouso × carga) no `RELATORIO.md` com CPU %, RAM, p95 e
  a distribuição `2xx/4xx/5xx` impressa pelo `teste_carga_obs.py`.

#### Desafio 2.2 — Engenharia do Caos: "O Radar ENEM caiu!" (15 min · Itens 5 e 6)

Um integrante injeta **uma** falha sem mostrar o comando; o resto diagnostica como plantão SRE.

```bash
# Sabotador (escolha A, B ou C e não revele):
bash scripts/06_chaos.sh falha A     # A: queda de rede/502   (network disconnect)
bash scripts/06_chaos.sh falha B     # B: congelamento/timeout (pause)
bash scripts/06_chaos.sh falha C     # C: crash/OOM            (stop)

# Plantonista (REGRA DE OURO: investigar ANTES de recuperar):
bash scripts/06_chaos.sh diagnosticar   # status + logs + inspect (causa raiz)
bash scripts/06_chaos.sh recuperar       # reconecta/despausa/inicia e mede o MTTR até /health=200
```

- Registre a **causa raiz** (qual linha do log/inspect comprovou) e o **MTTR** no `RELATORIO.md`.
- Especifique **1 alerta operacional** completo no `RELATORIO.md` (métrica, limiar/janela,
  impacto e ação de resposta) — ele entra depois no `RUNBOOK.md` do projeto.

#### Desafio 2.3 — Auditoria FinOps (10 min · Item 7)

- Com os números reais de CPU/memória do Desafio 2.1, diga se a arquitetura está super ou
  subdimensionada e preencha a **tabela FinOps** no `RELATORIO.md`.
- Aponte ao menos **2 riscos de cobrança invisível** e defina um **gatilho de alerta de
  orçamento** (ex.: 70% do teto mensal).

### Encerramento

```bash
bash scripts/99_limpar.sh        # derruba a stack (use "99_limpar.sh -v" para apagar volumes)
```

---

## 6. Rastreabilidade individual

Cada integrante deve registrar **pelo menos um commit próprio** no repositório (ex.: ajuste no
`.env.example`, no `teste_carga_obs.py`, no `docker-compose.yml` ou na documentação) para
constar na **Tabela de Contribuição Individual** do PDF final.

## 7. Montar o PDF final (Bloco 1 — Itens 1 a 7)

Junte, nesta ordem: evidências 1–5 (EaD 4) + evidências 6–9 (EaD 5) + o conteúdo do
`RELATORIO.md`. O mapa completo está em `war-room/evidencias/README.md`.

> ⚠️ Todas as credenciais aqui são de **laboratório**. Em produção, use um cofre de segredos e
> nunca versione o `.env`.
