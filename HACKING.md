# Development

- [Building and publishing Docker images](developer/docker-image.md)
- [Person view customizations and core upgrades](developer/core-overrides.md)

## Read-only PostgreSQL access through Docker

On the production Docker host, PostgreSQL can be accessed without exposing a
port by running `psql` inside the database container. Check the container name
with `docker ps` and confirm the database name before running a query. For
example, with container `web-postgres-1` and database `aolv_production`:

```bash
docker exec -i web-postgres-1 psql -X -v ON_ERROR_STOP=1 \
  -U hitobito -d aolv_production -P pager=off <<'SQL'
BEGIN READ ONLY;

SELECT current_database(), current_user;
-- Replace or extend the SELECT above with the intended read-only query.

COMMIT;
SQL
```

This uses the container's existing PostgreSQL authentication; a password file
is not needed when that authentication permits the connection. Do not print or
copy passwords into commands. If authentication fails, check the deployment's
authentication configuration rather than assuming it is the same everywhere.
Use read-only queries on production; obtain separate approval for changes.
