#!/usr/bin/env bash
# PASSO 3 - Prova de Fogo (Red Team interno): o pre-commit DEVE abortar um commit com segredo.
# Desafio 1.1 / Item 3. EVIDENCIA EaD 4: print do commit BLOQUEADO.
#
# Cria um arquivo com chave AWS ficticia, tenta commitar (deve falhar) e limpa tudo no final.
set -uo pipefail

RAIZ="$(git rev-parse --show-toplevel)"
cd "$RAIZ" || exit 1
ALVO="teste_vazamento.txt"

echo "===== Criando arquivo de isca com segredo FICTICIO ($ALVO) ====="
# Chave de exemplo oficial da AWS (nao e um segredo real).
printf 'AWS_SECRET=AKIAIOSFODNN7EXAMPLE\n' > "$ALVO"
git add "$ALVO"

echo
echo "===== Tentando commitar (o pre-commit DEVE bloquear) ====="
if git commit -m "teste segredo" ; then
  echo
  echo ">>> FALHA: o commit NAO foi bloqueado! Rode scripts/02_instalar_hook.sh e tente de novo."
  RESULTADO=1
else
  echo
  echo ">>> OK: commit ABORTADO pelo hook. Tire o print desta tela (EaD 4)."
  RESULTADO=0
fi

echo
echo "===== Limpeza do teste ====="
git reset HEAD "$ALVO" >/dev/null 2>&1 || true
rm -f "$ALVO"
echo ">>> $ALVO removido do stage e do disco."
exit "$RESULTADO"
