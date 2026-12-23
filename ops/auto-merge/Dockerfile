FROM python:3.12-slim

ENV PYTHONUNBUFFERED=1
WORKDIR /app

COPY poller.py /app/poller.py

USER nobody
CMD ["python3", "/app/poller.py"]
