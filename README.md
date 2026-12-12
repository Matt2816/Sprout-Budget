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

<p align="center">
  <img src="docs/images/readme-connect.png" alt="Self-host connect" width="260" />
  <img src="docs/images/readme-dashboard.png" alt="Dashboard" width="260" />
</p>
<p align="center">
  <em>Connect</em>&nbsp;&nbsp;&nbsp;&nbsp;<em>Dashboard</em>
</p>
<p align="center">
  <img src="docs/images/readme-transactions.png" alt="Transactions" width="260" />
  <img src="docs/images/readme-review.png" alt="Need review" width="260" />
</p>
<p align="center">
  <em>Transactions</em>&nbsp;&nbsp;&nbsp;&nbsp;<em>Review</em>
</p>

## License

This repository does not include an open-source license. Use of the code is not granted by publishing it here.
