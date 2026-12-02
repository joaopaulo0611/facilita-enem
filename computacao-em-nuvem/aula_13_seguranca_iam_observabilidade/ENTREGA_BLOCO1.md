# Operação Blindagem & War Room — Entrega do Bloco 1 (Itens 1 a 7)

**Projeto:** Radar ENEM — Computação em Nuvem (4ª fase CDIA)

**Unidade Curricular:** Computação em Nuvem — Projeto Integrador Radar ENEM

**Temas:** Segurança, IAM e Gestão de Segredos (Aula 13) + Monitoramento, Logs, Alertas e Custos (Aula 15)

**Entregas vinculadas:** EaD 4 (Itens 1 a 4) + EaD 5 (Itens 5 a 7)

**Grupo:** Matheus Silva da Cruz · Nicolas André Krause de Mello · João Paulo Araujo Cappeletti

**Período da entrega (AVA):** aberto em 27/11/2026 · vencimento em 04/12/2026

**Repositórios no GitHub:**

- Projeto oficial Facilita ENEM: https://github.com/joaopaulo0611/facilita-enem
- Computação em Nuvem (Radar ENEM): https://github.com/Matheus-S-Cruz/python_docker_radar_enem

**URL pública do Radar ENEM:**

- Frontend: https://facilita-enem-eta.vercel.app/
- Backend (API/docs): https://radar-enem-api.onrender.com/docs

---

> **Sobre este documento**
> Este é o documento consolidado do Bloco 1 (Itens 1 a 7). A versão em PDF
> (`ENTREGA_BLOCO1_Radar_ENEM.pdf`) é gerada a partir deste Markdown e das
> evidências em `war-room/evidencias/`.

---

## Sumário

- [1. Cenário (War Room)](#1-cenário-war-room)
- [2. Fase 1 — Operação Blindagem (Itens 1 a 4 · EaD 4)](#2-fase-1--operação-blindagem-itens-1-a-4--ead-4)
  - [Item 3 — Caça às Chaves e Shift-Left](#item-3--caça-às-chaves-e-shift-left)
  - [Itens 1 e 2 — Portas, Redes e Camadas Docker](#itens-1-e-2--portas-redes-e-camadas-docker)
  - [Item 4 — Menor Privilégio (IAM) e Blindagem de API](#item-4--menor-privilégio-iam-e-blindagem-de-api)
- [3. Fase 2 — War Room (Itens 5 a 7 · EaD 5)](#3-fase-2--war-room-itens-5-a-7--ead-5)
  - [Item 5 — Telemetria sob carga](#item-5--telemetria-sob-carga)
  - [Itens 5 e 6 — Chaos Engineering e Alerta](#itens-5-e-6--chaos-engineering-e-alerta)
  - [Item 7 — Auditoria FinOps](#item-7--auditoria-finops)
- [4. Mapa de Evidências](#4-mapa-de-evidências)
- [5. Tabela de Contribuição Individual](#5-tabela-de-contribuição-individual)

---

## 1. Cenário (War Room)

O lançamento público do **Radar ENEM** acontece em 24 horas. Uma pré-auditoria apontou:
suspeita de credenciais no histórico Git, exposição excessiva de portas e permissões,
ausência de logs de erro sob carga e risco de estouro de custos na nuvem. A equipe atuou
como **DevSecOps / SRE** para blindar, atacar, quebrar, diagnosticar e provar que o
ambiente está pronto para produção.

O laboratório (pasta `war-room/`) sobe o Radar ENEM em contêiner (app Flask na porta
5000) com banco e cache isolados em rede interna, e sete scripts conduzem os desafios.

---

## 2. Fase 1 — Operação Blindagem (Itens 1 a 4 · EaD 4)

### Item 3 — Caça às Chaves e Shift-Left

- **Varredura do histórico (gitleaks):** **limpo (`leaks found: 0`)** — 25 commits / ~7,71 MB varridos; nenhuma credencial real no histórico.
- **Pre-commit instalado:** sim — gancho `.git/hooks/pre-commit` com `gitleaks protect --staged`.
- **Prova de Fogo (commit falso):** **commit BLOQUEADO** — a chave fictícia `AWS_SECRET=AKIAIOSFODNN7EXAMPLE` em `teste_vazamento.txt` foi detectada (`RuleID: radar-aws-access-key`) e o commit abortado.
- **`.env` protegido:** sim — a regra `*.env` do `.gitignore` cobre `war-room/.env`; o `.env.example` traz apenas os **nomes** das chaves, sem valores.

**Plano de Correção:** nenhuma credencial real no histórico; nada a remover. Caso uma
varredura futura acuse algo, revogar a chave no provedor e reescrever o histórico com
`git-filter-repo`/BFG + `git gc --prune=now --aggressive`.

**Evidência 1 — gitleaks: histórico limpo**

![gitleaks — varredura do histórico limpa](war-room/evidencias/print1.png)

**Evidência 2 — Prova de Fogo: commit bloqueado**

![Prova de Fogo — commit falso BLOQUEADO](war-room/evidencias/print2.png)

### Itens 1 e 2 — Portas, Redes e Camadas Docker

- **Teste negativo (host → banco/cache):** 5432 → **BLOQUEADO (OK)** · 6379 → **BLOQUEADO (OK)**. Só o `radar-enem` publica porta no host (`0.0.0.0:5000`); `radar-db` e `radar-cache` não publicam porta.
- **Rede interna:** `radar-back` com `Internal=true` (confirmado por `docker network inspect`).
- **Camadas da imagem (`docker history`):** nenhum segredo. O `Dockerfile` não grava credencial em `ENV`/`ARG`; os segredos entram só em runtime via `env_file`.

**Evidência 3 e 4 — portas/isolamento e camadas da imagem**

![Portas/isolamento e camadas da imagem](war-room/evidencias/print3_4.png)

### Item 4 — Menor Privilégio (IAM) e Blindagem de API

**Matriz de Permissões IAM (menor privilégio):**

| Identidade / Papel | Responsável | Recursos Autorizados | Acesso Mínimo | Negado Explicitamente (Deny) |
|--------------------|-------------|----------------------|---------------|------------------------------|
| Admin / Ops | Matheus Silva da Cruz | Provedor nuvem, segredos e deploy | Gerenciar deploy e variáveis | Alterar/apagar dados brutos do ENEM |
| Dev Backend | Nicolas André Krause de Mello | Repositório GitHub e logs | Push em branch e leitura de logs | Acesso direto ao banco de produção e segredos |
| Eng. de Dados | João Paulo Araujo Cappeletti | Camadas `raw` e `processed` | Leitura e escrita de datasets | Alterar firewall, políticas IAM ou billing |
| App Service Account (`radar-backend`) | Serviço automatizado | Banco / camada `analytics` | Somente leitura (`SELECT`) | `DROP`, `DELETE`, `UPDATE` e escrita em disco |

**Regra de Deny explícito** (arquivo `war-room/iam/policy_deny_explicito.json`): mesmo com
permissão ampla, nenhum desenvolvedor pode `DeleteDBInstance`/`DeleteDBCluster` do
`radar-enem-*` nem `DeleteBucket`/`DeleteObject` do bucket `radar-enem-processed` — o
`Deny` sempre vence o `Allow`.

```json
{
  "Version": "2012-10-17",
  "Statement": [
    { "Sid": "NegarDestruicaoBancoRadarEnem", "Effect": "Deny",
      "Action": ["rds:DeleteDBInstance","rds:DeleteDBCluster","rds:ModifyDBInstance","dynamodb:DeleteTable"],
      "Resource": ["arn:aws:rds:*:*:db:radar-enem-*","arn:aws:rds:*:*:cluster:radar-enem-*"] },
    { "Sid": "NegarDestruicaoCamadaProcessed", "Effect": "Deny",
      "Action": ["s3:DeleteBucket","s3:DeleteObject"],
      "Resource": ["arn:aws:s3:::radar-enem-processed","arn:aws:s3:::radar-enem-processed/*"] }
  ]
}
```

**Auditoria anti-BOLA (OWASP API1):** rotas revisadas — `/`, `/health`, `/status`,
`/nota/<n>`, `/erro`. Não há rota de debug, administração ou exportação bruta sem
autenticação; `/status` e `/health` expõem apenas configuração não sensível (ambiente,
versão, região e *flags* de "configurado?"), nunca os valores de segredos.

**Evidência 5 — Matriz IAM + regra de Deny explícito**

![Matriz IAM e Deny explícito](war-room/evidencias/print5.png)

---

## 3. Fase 2 — War Room (Itens 5 a 7 · EaD 5)

### Item 5 — Telemetria sob carga

Medições reais (`scripts/05_observabilidade.sh`, container `radar-enem`, rajada de
200 reqs / 10 threads):

| Métrica Coletada | Repouso (sem carga) | Durante Rajada (200 reqs) | Diagnóstico Técnico |
|------------------|---------------------|---------------------------|---------------------|
| CPU (%) | 0,01% | 0,01% | App extremamente leve; a rajada não gera pressão de CPU mensurável. |
| Memória RAM (Usada / Limite) | 26,52 MiB / 7,76 GiB | 27,17 MiB / 7,76 GiB | RAM estável (+0,65 MiB) = sem *leak* de memória. |
| NET I/O | 3,19 kB / 252 B | 122 kB / 127 kB | Cresce proporcional às 200 requisições. |
| Latência Média / p95 (ms) | — | Média 16,7 · p95 29,7 · Máx 42,3 | Cauda curta (p95 ≈ 30 ms); base do limiar de alerta. |
| HTTP (2xx / 4xx / 5xx) | — | 2xx: 100 · 4xx: 50 · 5xx: 50 | 50% sucesso e 50% erro (404 + `/erro`): observabilidade sob erro. |

**Evidência 6 — docker stats (repouso × carga) + distribuição 2xx/4xx/5xx e p95**

![docker stats e distribuição de carga](war-room/evidencias/print6.png)

**Evidência 7 — logs reais de sucesso e erro sob carga**

![Logs reais 200/404/500](war-room/evidencias/print7.png)

### Itens 5 e 6 — Chaos Engineering e Alerta

**Relatório do incidente** (`scripts/06_chaos.sh`, Regra de Ouro respeitada — diagnóstico antes de recuperar):

| Campo | Registro |
|-------|----------|
| Falha injetada | **C** — crash (`docker stop radar-enem`) |
| Sintoma | `curl /health` sem resposta; `radar-enem` ausente do `docker ps` |
| Causa raiz | `docker inspect` → `Status=exited \| OOMKilled=false \| ExitCode=137`. SIGKILL com OOM falso = parada externa, não falta de memória |
| Recuperação | `docker start radar-enem` → `GET /health = 200` |
| **MTTR** | **2 segundos** |

**Especificação do Alerta Operacional:**

| Campo do Alerta | Especificação (Radar ENEM) |
|-----------------|-----------------------------|
| Métrica monitorada | Disponibilidade via `/health` (HTTP != 200) e taxa de erro HTTP 5xx |
| Limiar / gatilho e janela | `/health` falhando por **> 1 min**, **ou** 5xx **> 5%** numa janela de **5 min** |
| Impacto no usuário | Site indisponível ou com erro: o participante não calcula percentil/Z-Score |
| Ação de resposta | `docker ps` + `docker logs --tail 50` + `docker inspect`; subir o serviço e confirmar `/health = 200`; registrar MTTR |

**Evidência 8 — Chaos: diagnóstico (causa raiz) e recuperação (MTTR)**

![Chaos — diagnóstico e causa raiz](war-room/evidencias/print8a.png)

![Chaos — recuperação e MTTR](war-room/evidencias/print8b.png)

### Item 7 — Auditoria FinOps

**Diagnóstico de dimensionamento:** no laboratório a app é muito leve (CPU ~0% e RAM
~27 MiB mesmo sob carga, p95 ~30 ms) — por esse perfil estaria **superdimensionada**.
Porém a API real de produção carrega a **Gold em memória** (~400 MB) contra o limite de
**512 MB do Render Free**: a folga fica apertada e o fator crítico passa a ser a
**memória**, não a CPU. Conclusão: **CPU superdimensionada, memória levemente
subdimensionada** — o ajuste de custo deve olhar RAM e cold start.

| Serviço / Recurso | Camada | Tier / Config. | Custo/Mês | Risco de Ociosidade | Medida de Contenção |
|-------------------|--------|----------------|-----------|---------------------|---------------------|
| Render Web Service (API FastAPI) | Backend | Free (512 MB, hiberna) | US$ 0 | Instância 24/7 ao subir de tier; cold start ao dormir | Manter Free enquanto couber em 512 MB; monitorar RAM |
| Vercel (front React) | Frontend | Hobby/Free (CDN + build) | US$ 0 | Builds e egress em excesso se o tráfego crescer | Acompanhar banda; assets estáticos leves |

- **Gatilho de alerta de orçamento:** 70% do teto mensal (ex.: teto de US$ 25 → alerta em ~US$ 17,50). Enquanto tudo é Free, o "teto" é o limite de RAM/banda do plano gratuito.
- **≥ 2 riscos de cobrança invisível:** (1) instância ociosa 24/7 ao migrar para tier pago sem necessidade; (2) tráfego de saída/egress e builds no Vercel no pico do lançamento.

**Evidência 9 — Alerta operacional e tabela FinOps**

![Alerta operacional](war-room/evidencias/print9a.png)

![Tabela FinOps](war-room/evidencias/print9b.png)

---

## 4. Mapa de Evidências

| # | Evidência | Item | Arquivo |
|---|-----------|------|---------|
| 1 | gitleaks — histórico limpo | 3 (EaD 4) | `print1.png` |
| 2 | Prova de Fogo — commit bloqueado | 3 (EaD 4) | `print2.png` |
| 3 e 4 | Portas/isolamento + camadas da imagem | 1 e 2 (EaD 4) | `print3_4.png` |
| 5 | Matriz IAM + Deny explícito | 4 (EaD 4) | `print5.png` |
| 6 | docker stats repouso × carga + 2xx/4xx/5xx e p95 | 5 (EaD 5) | `print6.png` |
| 7 | Logs reais de sucesso e erro | 5 (EaD 5) | `print7.png` |
| 8 | Chaos — causa raiz e MTTR | 5 e 6 (EaD 5) | `print8a.png`, `print8b.png` |
| 9 | Alerta operacional + FinOps | 6 e 7 (EaD 5) | `print9a.png`, `print9b.png` |

---

## 5. Tabela de Contribuição Individual

Cada integrante registrou ao menos **um commit próprio** no repositório único do Radar
ENEM, atendendo à rastreabilidade individual exigida pelo roteiro.

| Integrante | Contribuição (commit/arquivo) | Evidência (commit/branch) |
|-----------|-------------------------------|---------------------------|
| Matheus Silva da Cruz | Estrutura do laboratório da Aula 13 (`war-room/`): `docker-compose.yml` com rede interna, app Flask + `Dockerfile`, scripts `01`–`06`, política IAM e o README com o roteiro de execução | `532e72a` (branch `aula-13-seguranca-iam-observabilidade`, PR #9) |
| Nicolas André Krause de Mello | Execução no Codespace e documentação: preenchimento do `RELATORIO.md` (telemetria, Chaos/MTTR, IAM, FinOps), `fix` do gitleaks e da auditoria de camadas, devcontainer, as 9 evidências (prints) e o esqueleto do `ENTREGA_BLOCO1.md` | `6eb7737`, `3c76af1`, `c2af8f2`, `576086b`, `93c4c4f`, `ac174b8`, `991c396`, `265b4be` (PRs #10–#18) |
| João Paulo Araujo Cappeletti | Contribuição no código-base do projeto Radar ENEM (app e scripts de carga) | `efac095` |
