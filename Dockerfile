# Build stage: compile mysqlclient, which needs a compiler and the MySQL headers.
FROM python:3.11-slim AS build
RUN apt-get update \
    && apt-get install -y --no-install-recommends gcc pkg-config default-libmysqlclient-dev \
    && rm -rf /var/lib/apt/lists/*
COPY webapp/requirements.txt .
RUN pip wheel --no-cache-dir --wheel-dir /wheels -r requirements.txt gunicorn==23.0.0

# Final stage: only the app, its packages and the MySQL client library.
FROM python:3.11-slim
RUN apt-get update \
    && apt-get install -y --no-install-recommends libmariadb3 \
    && rm -rf /var/lib/apt/lists/*
COPY --from=build /wheels /wheels
RUN pip install --no-cache-dir /wheels/* && rm -rf /wheels

ENV PYTHONUNBUFFERED=1
RUN useradd --create-home app
WORKDIR /app
COPY webapp/ .
USER app

EXPOSE 8000
CMD ["sh", "-c", "python manage.py migrate --noinput && exec gunicorn webapp.wsgi:application --bind 0.0.0.0:8000"]
