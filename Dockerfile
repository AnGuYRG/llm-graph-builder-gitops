FROM python:3.12-slim
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PORT=8080
WORKDIR /code
COPY app/requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir -r /tmp/requirements.txt && groupadd --gid 10001 graph && useradd --uid 10001 --gid 10001 graph
COPY app/managed.py app/iap_auth.py /code/
COPY app/index.html /code/ui/index.html
COPY site/managed5/assets /code/ui/assets
USER 10001:10001
EXPOSE 8080
ENTRYPOINT ["uvicorn","managed:app","--host","0.0.0.0","--port","8080","--no-access-log"]
