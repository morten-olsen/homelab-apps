# plans

Things-inspired to-dos shared by people and their agents
([repository](https://code.olsen.cloud/morten-olsen/plans)), at `https://plans.olsen.cloud` on the
private gateway.

- **Server:** the Deployment `plans`: the API, the MCP (`/mcp`) and the web app from one image, its
  SQLite database on the `plans-data` claim (backed up). Recreate strategy: never two writers.
- **Sign-in:** `AuthentikClient` `plans`, a public client with the authorization code and refresh
  grants: the web app at `/auth/callback`, the native apps at `plans://auth/callback`, and Metro's dev
  server at `localhost:8081`. The Plans server checks no group itself; Authentik admits the group
  `gitops/prod/plans` (add people as `oidc.members`) and `shared/admin`.
- **Agents** use API tokens people create in the app, not Authentik.
- **Route:** no timeout and no retries, so the app's sync WebSockets stay open.
- **Deploys:** a published release commits `image.tag` here (the plans repo's `deploy-release`).
