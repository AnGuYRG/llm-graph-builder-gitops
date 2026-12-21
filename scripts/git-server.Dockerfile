FROM python:3.12-slim
RUN apt-get update && apt-get install -y --no-install-recommends git && rm -rf /var/lib/apt/lists/*
COPY git-http.py /git-http.py
RUN git config --system --add safe.directory '*'
USER 65534:65534
ENTRYPOINT ["python","/git-http.py"]
