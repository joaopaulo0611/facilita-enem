# Aula 13 - Imagem do Radar ENEM para a "Operacao Blindagem & War Room".
#
# Boas praticas aplicadas (Desafio 1.2 - Item 2, auditoria de camadas):
#   - NENHUM segredo em instrucao ENV ou ARG: credenciais entram so em runtime (env_file/-e).
#   - Usuario NAO-root (menor privilegio tambem no container).
#   - HEALTHCHECK nativo para alimentar o /health do Chaos Engineering.

FROM python:3.12-slim

WORKDIR /app

# Instala dependencias primeiro (melhor cache de camadas).
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY app.py .

# Menor privilegio: cria e usa um usuario sem privilegios de root.
RUN useradd --create-home --uid 10001 radar
USER radar

EXPOSE 5000

# HEALTHCHECK: o proprio Docker passa a reportar o estado da app (healthy/unhealthy).
HEALTHCHECK --interval=15s --timeout=3s --start-period=5s --retries=3 \
  CMD python -c "import urllib.request,sys; sys.exit(0) if urllib.request.urlopen('http://127.0.0.1:5000/health', timeout=2).status==200 else sys.exit(1)"

CMD ["python", "app.py"]
