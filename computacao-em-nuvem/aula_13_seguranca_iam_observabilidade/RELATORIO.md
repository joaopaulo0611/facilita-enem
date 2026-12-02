# Relatório — Operação Blindagem & War Room (Aula 13 + Aula 15)

**Projeto:** Radar ENEM — Computação em Nuvem (4ª fase CDIA)
**Bloco 1 do Checklist Unificado:** Itens 1 a 7 (EaD 4 e EaD 5)
**Grupo:** Matheus Silva da Cruz, Nicolas André Krause de Mello e João Paulo Araujo Cappeletti
**Período da entrega (AVA):** aberto em 27/11/2026 · vencimento em 04/12/2026
**Repositórios:** projeto oficial https://github.com/joaopaulo0611/facilita-enem · Computação em Nuvem https://github.com/Matheus-S-Cruz/python_docker_radar_enem
**URL pública:** frontend https://facilita-enem-eta.vercel.app/ · backend https://radar-enem-api.onrender.com/docs

> Todos os desafios foram executados no Codespace (Docker) e os resultados reais estão
> preenchidos abaixo. A Tabela de Contribuição Individual exigida pelo roteiro está no
> documento consolidado `ENTREGA_BLOCO1.md`.

---

## Fase 1 — Operação Blindagem (Itens 1 a 4)

### Item 3 — Caça às Chaves e Shift-Left

- **Varredura do histórico (gitleaks):** **limpo (`leaks found: 0`)** após o ajuste da allowlist. 25 commits / ~7,71 MB varridos; nenhuma credencial real no histórico. O único achado anterior era a chave de **exemplo** da AWS dentro do `scripts/03_prova_de_fogo.sh` (falso positivo, hoje na allowlist). Print `print1.png`.
- **Pre-commit instalado:** sim — `scripts/02_instalar_hook.sh` grava o gancho em `.git/hooks/pre-commit` com `gitleaks protect --staged` (cai para o gitleaks via Docker quando não há binário local).
- **Prova de Fogo (commit falso):** **commit BLOQUEADO** — ao adicionar `teste_vazamento.txt` com `AWS_SECRET=AKIAIOSFODNN7EXAMPLE`, o hook detectou (`RuleID: radar-aws-access-key`, `leaks found: 1`) e **abortou o commit** (`>>> COMMIT BLOQUEADO`). Print `print2.png`.
- **`.env` protegido:** sim — `git check-ignore -v` aponta a regra `*.env` do `.gitignore` da `war-room` casando com `war-room/.env`, confirmando que o arquivo de segredos fica fora do versionamento.

**Plano de Correção (se houver segredo real no histórico):**

| Credencial encontrada | Onde (commit/arquivo) | Revogada? | Ação de limpeza (filter-repo/BFG) |
|-----------------------|-----------------------|-----------|-----------------------------------|
| Nenhuma (varredura limpa) | — | — | Não aplicável. Caso a varredura acuse algo, revogar a chave no provedor e reescrever o histórico com `git-filter-repo` (ou BFG) seguido de `git gc --prune=now --aggressive`. |

### Itens 1 e 2 — Portas, Redes e Camadas Docker

- **Teste negativo (host → banco/cache):** 5432 → **BLOQUEADO (OK)** · 6379 → **BLOQUEADO (OK)**. No `docker ps`, só o `radar-enem` publica porta (`0.0.0.0:5000->5000`); `radar-db` e `radar-cache` expõem a porta apenas internamente (`5432/tcp`, `6379/tcp`), sem publicação no host.
- **Rede interna:** `radar-back` com `Internal=true`? **sim** — confirmado por `docker network inspect` (`radar-back -> Internal=true`); só a app (`radar`) fica também na `radar-front` e publica a única porta (5000).
- **Camadas da imagem (`docker history`):** **nenhum segredo encontrado**. O `Dockerfile` não usa `ENV`/`ARG` com credenciais; os segredos entram só em runtime via `env_file`. (A imagem base do Python traz `ENV GPG_KEY=` público e `libssl-dev` no apt — não são segredos.)
- Prints: `print3_4.png` (portas/isolamento e camadas da imagem).

### Item 4 — Matriz de Permissões IAM (menor privilégio)

| Identidade / Papel | Responsável | Recursos Autorizados | Acesso Mínimo | Negado Explicitamente (Deny) |
|--------------------|-------------|----------------------|---------------|------------------------------|
| Admin / Ops | Matheus Silva da Cruz | Provedor nuvem, segredos e deploy | Gerenciar deploy e variáveis | Alterar/apagar dados brutos do ENEM |
| Dev Backend | Nicolas André Krause de Mello | Repositório GitHub e logs | Push em branch e leitura de logs | Acesso direto ao banco de produção e segredos |
| Eng. de Dados | João Paulo Araujo Cappeletti | Camadas `raw` e `processed` | Leitura e escrita de datasets | Alterar firewall, políticas IAM ou billing |
| App Service Account (`radar-backend`) | Serviço automatizado | Banco / camada `analytics` | Somente leitura (`SELECT`) | `DROP`, `DELETE`, `UPDATE` e escrita em disco |

**Regra de Deny explícito (6–10 linhas):** ver `war-room/iam/policy_deny_explicito.json`.
Resumo: mesmo com permissão ampla, nenhum desenvolvedor pode `DeleteDBInstance`/`DeleteDBCluster`
do `radar-enem-*` nem `DeleteBucket`/`DeleteObject` do bucket `radar-enem-processed` — o `Deny`
sempre vence o `Allow`.

**Auditoria anti-BOLA (OWASP API1) — até 3 linhas:**
Rotas revisadas: `/`, `/health`, `/status`, `/nota/<n>`, `/erro`. Não há rota de debug, administração
ou exportação bruta acessível sem autenticação; `/status` e `/health` expõem apenas configuração não
sensível (ambiente, versão, região e *flags* de "configurado?"), nunca os valores de segredos.
**Ação tomada:** nenhuma correção necessária — o `/health` já foi revisado para não devolver o valor
de `DATABASE_URL`/`SECRET_KEY`, apenas se foram injetados (`true/false`).

---

## Fase 2 — War Room (Itens 5 a 7)

### Item 5 — Telemetria sob carga (repouso × rajada de 200 reqs)

> Medições reais coletadas com `scripts/05_observabilidade.sh` (container `radar-enem`,
> rajada de 200 reqs / 10 threads). Limite de RAM do host no Codespace: ~7,76 GiB.

| Métrica Coletada | Repouso (sem carga) | Durante Rajada (200 reqs) | Diagnóstico Técnico |
|------------------|---------------------|---------------------------|---------------------|
| CPU (%) | 0,01% | 0,01% | App extremamente leve; a rajada não gera pressão de CPU mensurável. |
| Memória RAM (Usada / Limite) | 26,52 MiB / 7,76 GiB (0,33%) | 27,17 MiB / 7,76 GiB (0,34%) | RAM praticamente estável entre repouso e carga (+0,65 MiB) = sem *leak* de memória. |
| NET I/O | 3,19 kB / 252 B | 122 kB / 127 kB | Cresce proporcional às 200 requisições; coerente com o volume do teste. |
| Latência Média / p95 (ms) | — | Média 16,7 ms · p95 29,7 ms · Máx 42,3 ms | Latência baixa e cauda curta (p95 ≈ 30 ms); p95 usado como base do limiar de alerta (Item 6). |
| HTTP (2xx / 4xx / 5xx) | — | 2xx: 100 · 4xx: 50 · 5xx: 50 | 50% em 2xx (`/` e `/health`) e 50% em 4xx/5xx (rota 404 + `/erro`), comprovando observabilidade sob erro. |

- Saída do `teste_carga_obs.py`: `Status HTTP (famílias): {'2xx': 100, '4xx': 50, '5xx': 50, 'falha(0)': 0}` · `Média: 16.7 ms | p95: 29.7 ms | Máx: 42.3 ms`.
- Logs reais (sucesso + erro `/erro`): aparecem linhas `GET / -> 200`, `GET /rota-inexistente-404 -> 404` e `ERROR | GET /erro -> 500 (falha proposital...)`. Print `print7.png`.

### Itens 5 e 6 — Chaos Engineering + Alerta

**Relatório do incidente:**

> Incidente real simulado com `scripts/06_chaos.sh` (Falha C — crash). A Regra de Ouro foi
> respeitada: diagnóstico (status + logs + inspect) feito **antes** de recuperar.

| Campo | Registro da equipe |
|-------|--------------------|
| Falha injetada (A/B/C) | **C** — crash do serviço (`docker stop radar-enem`) |
| Sintoma observado (`curl /health`, `docker ps`) | `curl /health` → **sem resposta** (serviço indisponível); `radar-enem` **ausente** do `docker ps` (só `radar-db` e `radar-cache` no ar) |
| Causa raiz (linha de log / `inspect` que comprovou) | `docker inspect` → **`Status=exited \| OOMKilled=false \| ExitCode=137 \| Paused=false`**. O `ExitCode=137` (SIGKILL) com `OOMKilled=false` comprova parada externa do processo, não falta de memória |
| Ação de recuperação aplicada | `docker start radar-enem` → validação aguardando `GET /health = 200` |
| MTTR (detecção → recuperação) | **2 segundos** |

**Especificação do Alerta Operacional (Item 6):**

| Campo do Alerta | Especificação (Radar ENEM) |
|-----------------|-----------------------------|
| Métrica monitorada | Disponibilidade via `/health` (HTTP != 200) e taxa de erro HTTP 5xx |
| Limiar / gatilho e janela | `/health` falhando por **> 1 min**, **ou** taxa de 5xx **> 5%** das requisições numa janela de **5 min** |
| Impacto esperado no usuário | Site do Radar ENEM indisponível ou retornando erro: o participante não consegue calcular percentil/Z-Score |
| Ação de resposta imediata | Checar `docker ps` + `docker logs --tail 50 radar-enem` + `docker inspect` (status/OOM/exit), subir o serviço (`docker start`/`compose up -d`) e confirmar `GET /health = 200`; registrar MTTR |

### Item 7 — Auditoria FinOps

**Diagnóstico de dimensionamento (com base no Item 5):** no laboratório, a app
provou-se **muito leve** — CPU ~0,01% e RAM ~27 MiB mesmo sob a rajada de 200 reqs,
com p95 de ~30 ms. Se a arquitetura de produção fosse dimensionada só por esse perfil,
estaria **superdimensionada**. Porém, a API real de produção carrega a **Gold em memória**
(~400 MB de pico) contra o limite de **512 MB do plano Free do Render**: aí a folga fica
**apertada** e o fator crítico passa a ser a **memória**, não a CPU. O plano Free ainda
hiberna por inatividade (cold start no 1º acesso). Conclusão: **CPU superdimensionada,
memória levemente subdimensionada** — o ajuste de custo deve olhar RAM e cold start, não CPU.

| Serviço / Recurso | Camada | Tier / Config. | Custo/Mês | Risco de Ociosidade | Medida de Contenção |
|-------------------|--------|----------------|-----------|---------------------|---------------------|
| Render Web Service (API FastAPI) | Backend | Free (512 MB RAM, hiberna por inatividade) | US$ 0 | Instância "ligada" 24/7 ao subir de tier; dormindo gera cold start no 1º acesso | Manter Free enquanto o pico couber em 512 MB; subir de tier só com dado de uso real; monitorar RAM |
| Vercel (hospedagem do front React) | Frontend | Hobby/Free (CDN + build) | US$ 0 | Builds e banda de saída (egress) em excesso se o tráfego crescer | Acompanhar banda no painel; o Vite já gera assets estáticos leves |

- **Gatilho de alerta de orçamento:** alertar ao atingir **70% do teto mensal** definido (ex.: num teto hipotético de US$ 25/mês de um tier pago, alerta em ~US$ 17,50) — enquanto tudo é Free, o "teto" é o limite de RAM/banda do plano gratuito.
- **≥ 2 riscos de cobrança invisível:** (1) **instância ociosa 24/7** ao migrar o Render para tier pago sem necessidade real; (2) **tráfego de saída / egress** e builds no Vercel se o acesso disparar no lançamento. (Bônus: snapshot/volume órfão de banco caso venha a existir um Postgres gerenciado no futuro.)
