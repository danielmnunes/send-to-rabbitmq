# send-to-rabbitmq

Envia todos os arquivos `.json` da pasta `input/` para uma fila do RabbitMQ ou para um tópico do GCP Pub/Sub.

## Pré-requisitos

- [uv](https://docs.astral.sh/uv/) — gerenciador de pacotes Python
- [Docker](https://www.docker.com/) — para a infraestrutura local e execução em container

## Configuração

### 1. Variáveis de ambiente

Copie `.env.example` para `local.env` para desenvolvimento local:

```sh
cp .env.example local.env
```

Edite o `local.env` com os seus valores:

| Variável                         | Padrão                               | Descrição                                        |
|----------------------------------|--------------------------------------|--------------------------------------------------|
| `RABBITMQ_HOST`                  | `localhost`                          | Hostname do servidor RabbitMQ                    |
| `RABBITMQ_PORT`                  | `5672`                               | Porta AMQP                                       |
| `RABBITMQ_USER`                  | `guest`                              | Usuário                                          |
| `RABBITMQ_PASSWORD`              | `guest`                              | Senha                                            |
| `RABBITMQ_VHOST`                 | `/`                                  | Virtual host                                     |
| `RABBITMQ_QUEUE`                 | `json_files`                         | Nome da fila de destino                          |
| `GCP_PROJECT_ID`                 | `meu-projeto-gcp`                    | ID do projeto GCP                                |
| `GCP_TOPIC_ID`                   | `meu-topico`                         | ID do tópico Pub/Sub                             |
| `GOOGLE_APPLICATION_CREDENTIALS` | `/caminho/para/service-account.json` | Caminho para a chave de serviço GCP (GCP real)   |
| `PUBSUB_EMULATOR_HOST`           | —                                    | Defina como `localhost:8085` ao usar o emulador  |

### 2. Adicionar arquivos JSON

Coloque os arquivos `.json` que deseja enviar dentro da pasta `input/`:

```
input/
  pedido-001.json
  pedido-002.json
```

---

## Infraestrutura local com Docker

### RabbitMQ

```sh
docker run -d \
  --name rabbitmq \
  -p 5672:5672 \
  -p 15672:15672 \
  rabbitmq:management
```

Acesse o painel em [http://localhost:15672](http://localhost:15672) — credenciais: `guest` / `guest`.

### Emulador do GCP Pub/Sub

**Iniciar o emulador:**

```sh
docker run -d \
  --name pubsub-emulator \
  -p 8085:8085 \
  gcr.io/google.com/cloudsdktool/cloud-sdk \
  gcloud beta emulators pubsub start \
    --project=meu-projeto-gcp \
    --host-port=0.0.0.0:8085
```

**Criar o tópico** (obrigatório antes de publicar):

```sh
curl -X PUT http://localhost:8085/v1/projects/meu-projeto-gcp/topics/meu-topico
```

**Adicionar ao `local.env`:**

```env
PUBSUB_EMULATOR_HOST=localhost:8085
```

O SDK do Google detecta essa variável automaticamente e redireciona todas as chamadas para o emulador — sem alterações no código.

---

## Execução

### Com uv (local)

**RabbitMQ:**
```sh
uv run --env-file local.env main.py
```

**GCP Pub/Sub:**
```sh
uv run --env-file local.env pubsub.py
```

### Com Docker

Construa a imagem uma vez:

```sh
docker build -t send-to-rabbitmq .
```

**RabbitMQ:**
```sh
docker run --env-file local.env --network host send-to-rabbitmq uv run main.py
```

**GCP Pub/Sub com emulador:**
```sh
docker run --env-file local.env --network host send-to-rabbitmq uv run pubsub.py
```

**GCP Pub/Sub com credenciais reais** (monta o arquivo de serviço):
```sh
docker run --env-file local.env \
  -v /caminho/para/service-account.json:/app/service-account.json \
  -e GOOGLE_APPLICATION_CREDENTIALS=/app/service-account.json \
  send-to-rabbitmq uv run pubsub.py
```

> `--network host` permite que o container alcance serviços rodando em `localhost` (RabbitMQ, emulador Pub/Sub). No macOS/Windows substitua `localhost` por `host.docker.internal` no `local.env`.

---

## Verificação

**RabbitMQ:** acesse [http://localhost:15672](http://localhost:15672), vá em **Queues** e verifique a fila `json_files`.

**Emulador Pub/Sub:** consuma as mensagens via subscription (crie uma primeiro, se necessário):

```sh
# Criar uma subscription
curl -X PUT http://localhost:8085/v1/projects/meu-projeto-gcp/subscriptions/minha-sub \
  -H "Content-Type: application/json" \
  -d '{"topic":"projects/meu-projeto-gcp/topics/meu-topico"}'

# Consumir as mensagens
curl -X POST http://localhost:8085/v1/projects/meu-projeto-gcp/subscriptions/minha-sub:pull \
  -H "Content-Type: application/json" \
  -d '{"maxMessages":10}'
```
