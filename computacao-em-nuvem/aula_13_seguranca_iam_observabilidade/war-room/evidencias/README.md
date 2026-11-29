# Evidências — Aula 13 (Operação Blindagem & War Room)

Salve aqui os prints (`.png`) e saídas (`.txt`) gerados durante a aula. Eles alimentam
diretamente o **Bloco 1 (Itens 1 a 7)** do PDF final e as entregas **EaD 4** e **EaD 5**.

## EaD 4 — Fase 1 (Itens 1 a 4)

| # | Evidência | Como gerar | Salvar como |
|---|-----------|------------|-------------|
| 1 | Varredura limpa do gitleaks (histórico Git) | `bash scripts/01_auditar_segredos.sh` | `01_gitleaks_limpo.png` |
| 2 | Commit falso BLOQUEADO pelo pre-commit | `bash scripts/03_prova_de_fogo.sh` | `02_commit_bloqueado.png` |
| 3 | Portas/redes + teste negativo BLOQUEADO | `bash scripts/04_auditar_portas_camadas.sh` | `03_portas_isolamento.png` |
| 4 | Camadas da imagem sem segredos | saída do mesmo script (`docker history`) | `04_camadas_limpa.png` |
| 5 | Matriz IAM preenchida + Deny explícito | `RELATORIO.md` + `iam/policy_deny_explicito.json` | `05_iam_matriz.png` |

## EaD 5 — Fase 2 (Itens 5 a 7)

| # | Evidência | Como gerar | Salvar como |
|---|-----------|------------|-------------|
| 6 | docker stats repouso × carga + distribuição 2xx/4xx/5xx e p95 | `bash scripts/05_observabilidade.sh` | `06_observabilidade.png` |
| 7 | Logs reais de sucesso e erro sob carga | `docker logs --tail 50 radar-enem` | `07_logs_erro.png` |
| 8 | Incidente de Chaos + causa raiz + MTTR | `bash scripts/06_chaos.sh diagnosticar` / `recuperar` | `08_chaos_mttr.png` |
| 9 | Alerta operacional + tabela FinOps | `RELATORIO.md` | `09_alerta_finops.png` |

> Dica: para gerar `.txt` em vez de print, redirecione a saída, ex.:
> `bash scripts/04_auditar_portas_camadas.sh > evidencias/03_portas_isolamento.txt 2>&1`
