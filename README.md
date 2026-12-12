# Sprout Budget

Sprout Budget is a personal budget app you can self-host. It includes a Flutter mobile client (self-host and Sprout Cloud) and a Spring Boot API with Postgres under [`backend/`](backend/).

**Stack:** Flutter · Spring Boot · Postgres · Docker

## Quick start

1. Copy the backend environment template:

   ```bash
   cp backend/.env.example backend/.env
   ```

2. Edit `backend/.env` and set `SPROUT_DB_PASSWORD` to a password of your own. The example value (`change-me`) must be replaced before you start the stack.

3. From `backend/`:

   ```bash
   docker compose up -d --build
   ```

## Screenshots

Self-host connect (server URL → sign-in with email, password, and first-boot setup token):

![Self-host connect](docs/images/readme-connect.png)

Dashboard after signing in (budgets, recent activity, review count):

![Dashboard](docs/images/readme-dashboard.png)

Transactions after signing in:

![Transactions](docs/images/readme-transactions.png)

Review queue for items that need a category:

![Need review](docs/images/readme-review.png)

## License

This repository does not include an open-source license. Use of the code is not granted by publishing it here.
