#!/usr/bin/env bash
# Executado automaticamente pelo Codespaces/Dev Container apos criar o ambiente.
# Deixa o laboratorio da Aula 13 (Operacao Blindagem & War Room) pronto para rodar.
set -euo pipefail

echo "===== Verificando Docker e Python ====="
docker --version || true
docker compose version || true
python3 --version || true

LAB="aula_13_seguranca_iam_observabilidade/war-room"

if [ -d "$LAB" ]; then
  echo
  echo "===== Preparando o laboratorio da Aula 13 em $LAB ====="

  # Scripts executaveis.
  if [ -d "$LAB/scripts" ]; then
    chmod +x "$LAB"/scripts/*.sh
    echo "Scripts prontos em $LAB/scripts/"
  fi

  # Cria o .env local a partir do exemplo (NAO versionado). Valores de laboratorio
  # apenas; em producao use um cofre de segredos.
  if [ -f "$LAB/.env.example" ] && [ ! -f "$LAB/.env" ]; then
    cp "$LAB/.env.example" "$LAB/.env"
    # Preenche valores de laboratorio para a stack subir sem edicao manual.
    {
      echo ""
      echo "# Valores de laboratorio preenchidos automaticamente pelo post-create."
      echo "POSTGRES_PASSWORD=senha_lab_123"
      echo "SECRET_KEY=chave_lab_$(date +%s)"
      echo "DATABASE_URL=postgresql://radar:senha_lab_123@db:5432/radar"
    } >> "$LAB/.env"
    echo ".env de laboratorio criado em $LAB/.env (fora do Git)."
  fi
fi

echo
echo "Ambiente pronto! Para rodar o laboratorio da Aula 13:"
echo "  cd $LAB"
echo "  docker compose up -d --build"
echo "  docker compose ps"
echo "  bash scripts/01_auditar_segredos.sh   # e os demais scripts da aula"
