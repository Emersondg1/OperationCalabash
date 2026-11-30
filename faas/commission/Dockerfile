FROM python:3.12-slim

WORKDIR /app
RUN useradd -m -u 10001 faasuser

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY main.py .
USER faasuser

EXPOSE 8081

HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=3 \
  CMD python -c "import urllib.request; req=urllib.request.Request('http://127.0.0.1:8081/', data=b'{\"montant_xof\":10000}', headers={'Content-Type':'application/json'}); urllib.request.urlopen(req, timeout=2)" || exit 1

CMD ["functions-framework", "--target=commission", "--port=8081", "--host=0.0.0.0"]
