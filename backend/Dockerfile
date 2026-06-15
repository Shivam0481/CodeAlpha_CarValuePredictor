FROM python:3.11-slim

WORKDIR /code

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY ./app /code/app
COPY ./trained_model /code/trained_model

CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
