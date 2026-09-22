FROM python:3.12-slim
WORKDIR /app
RUN useradd --create-home --uid 10001 appuser
COPY packages/pycore /app/packages/pycore
COPY services/ai-orchestrator /app/services/ai-orchestrator
ENV PYTHONPATH=/app/packages/pycore
USER appuser
EXPOSE 8081
CMD ["python", "/app/services/ai-orchestrator/main.py"]
