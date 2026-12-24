# plans

Things-inspired to-dos shared by people and their agents
([repository](https://code.olsen.cloud/morten-olsen/plans)), at `https://plans.olsen.cloud` on the
private gateway.

- **Server:** the Deployment `plans`: the API, the MCP (`/mcp`) and the web app from one image. Since
  0.6.0 its data lives in Annexia (plans ADR 0012), under the system `plans`, with a token that may
  only read and write that system (the SealedSecret `plans-annexia`). Plans runs outside the mesh, so
  it reaches Annexia through the private gateway. The `plans-data` claim still holds the SQLite
  database from before 0.6.0, kept until the move is settled. Recreate strategy: one server at a time.
- **Sign-in:** `AuthentikClient` `plans`, a public client with the authorization code and refresh
  grants: the web app at `/auth/callback`, the native apps at `plans://auth/callback`, and Metro's dev
  server at `localhost:8081`. The Plans server checks no group itself; Authentik admits the group
  `gitops/prod/plans` (add people as `oidc.members`) and `shared/admin`.
- **Agents** use API tokens people create in the app, not Authentik.
- **Route:** no timeout and no retries, so the app's sync WebSockets stay open.
- **Deploys:** a published release commits `image.tag` here (the plans repo's `deploy-release`).
