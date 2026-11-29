# Dev Container / Codespaces — Radar ENEM War Room

Este Dev Container deixa o laboratório da **Aula 13 (Operação Blindagem & War Room)**
pronto para rodar no GitHub Codespaces sem instalar nada localmente.

## O que vem configurado

- **Docker-in-Docker** (`docker` + `docker compose`): necessário para subir a stack
  (`radar-enem`, `db`, `cache`) e para os desafios de portas, observabilidade e Chaos.
- **Python 3.12**: usado pelo `teste_carga_obs.py` e pelos testes negativos de porta.
- **Porta 5000** encaminhada: é onde a app `radar-enem` responde (`/`, `/health`, `/status`).
- **`post-create.sh`** roda automaticamente ao criar o ambiente e:
  - dá permissão de execução aos scripts da aula;
  - cria um `.env` de **laboratório** a partir do `.env.example` (fora do Git).

## Como usar

1. No repositório, clique em **Code → Codespaces → Create codespace on main**.
2. Aguarde o `post-create.sh` terminar (ele imprime os próximos passos no terminal).
3. Rode o laboratório:

   ```bash
   cd aula_13_seguranca_iam_observabilidade/war-room
   docker compose up -d --build
   docker compose ps
   bash scripts/01_auditar_segredos.sh
   # ... demais scripts da aula (02 a 06)
   ```

> ⚠️ O `.env` criado automaticamente contém apenas credenciais de **laboratório** e
> **não** é versionado (protegido pelo `.gitignore` da `war-room`). Em produção, use
> um cofre de segredos.
