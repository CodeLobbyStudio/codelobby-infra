# CodeLobby Infrastructure

Local database and server deployment of [CodeLobby](https://codelobby.dev).

| Path             | What is there                                                                                                                        |
| ---------------- | ------------------------------------------------------------------------------------------------------------------------------------ |
| `local/`         | PostgreSQL for local development (Docker Compose)                                                                                    |
| `deployment/`    | Scripts that build CodeLobby and run it on one server behind Caddy with HTTPS. Steps are in [deployment/README.md](deployment/README.md), in Polish |
| `.env.example`   | Settings of the local database, without secrets                                                                                      |
| `docs/`          | Notes on the layout of this repository                                                                                               |

## Local PostgreSQL

You need Docker with Compose. The database runs in its own container and volume, apart from other projects.

```sh
cp .env.example .env        # then set your own POSTGRES_PASSWORD in .env
docker compose --env-file .env -f local/compose.yaml up -d
docker compose --env-file .env -f local/compose.yaml ps
```

On Windows PowerShell use `Copy-Item .env.example .env`. The container is ready when its status is `healthy`.

| Setting  | Value                        |
| -------- | ---------------------------- |
| Host     | `127.0.0.1`                  |
| Port     | `55433`                      |
| Database | `codelobby`                  |
| User     | `codelobby`                  |
| Password | the one in your local `.env` |

Useful commands:

```sh
docker compose --env-file .env -f local/compose.yaml exec postgres psql -U codelobby -d codelobby
docker compose --env-file .env -f local/compose.yaml stop
docker compose --env-file .env -f local/compose.yaml start
```

The data stays in a Docker volume. Do not run `docker compose down -v` if you want to keep it.

## Deployment

One server runs the site, the backend, the runner and the database. `deployment/wdroz.sh` builds a release and puts it on the server; `deployment/serwer/` holds what runs there.

Passwords and keys live only on the server. This repository has templates with placeholders (`deployment/serwer/env.wzor`, `deployment/serwer.conf.wzor`) and must never contain real values.
