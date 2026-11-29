#!/usr/bin/env bash
# PASSO 2 - Barreira automatica (pre-commit hook) que bloqueia segredos ANTES do commit.
# Desafio 1.1 / Item 3. Instala o hook na pasta .git/hooks do repositorio do grupo.
#
# O hook gerado usa o binario local do gitleaks se existir; senao, usa o Docker
# com "protect --staged" (equivalente para Windows sem binario local).
set -euo pipefail

RAIZ="$(git rev-parse --show-toplevel)"
CONFIG_REL="$(cd "$(dirname "$0")/.." && pwd)/.gitleaks.toml"
HOOK="$RAIZ/.git/hooks/pre-commit"

echo "===== Instalando pre-commit hook em $HOOK ====="

cat > "$HOOK" <<'HOOK_EOF'
#!/usr/bin/env bash
# pre-commit gerado pela Aula 13 - bloqueia segredos nos arquivos em stage (gitleaks protect --staged).
set -uo pipefail
RAIZ="$(git rev-parse --show-toplevel)"
CONFIG="$RAIZ/aula_13_seguranca_iam_observabilidade/war-room/.gitleaks.toml"
# Usa a config da Aula 13 se existir; senao, deixa o gitleaks usar o default.
ARG_CONFIG=""
[ -f "$CONFIG" ] && ARG_CONFIG="--config=$CONFIG"

if command -v gitleaks >/dev/null 2>&1; then
  gitleaks protect --staged --verbose $ARG_CONFIG
else
  docker run --rm -v "$RAIZ:/repo" zricethezav/gitleaks:latest \
    protect --staged --verbose --source="/repo" $( [ -f "$CONFIG" ] && echo "--config=/repo/aula_13_seguranca_iam_observabilidade/war-room/.gitleaks.toml" )
fi
CODIGO=$?
if [ "$CODIGO" -ne 0 ]; then
  echo ""
  echo ">>> COMMIT BLOQUEADO: segredo detectado nos arquivos preparados. Remova-o e tente de novo."
fi
exit "$CODIGO"
HOOK_EOF

chmod +x "$HOOK"
echo ">>> Hook instalado e com permissao de execucao."
echo ">>> Config usada pelo hook: $CONFIG_REL"
echo ">>> Teste agora com: bash scripts/03_prova_de_fogo.sh"
