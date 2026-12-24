# lifeos

The LifeOS hub from code.olsen.cloud/morten-olsen/lifeos: one process serving the surface protocol over gRPC (port `grpc`) and MCP over Streamable HTTP at `/mcp` (port `http`), on the private gateway at `https://lifeos.<domain>`.

- **Data:** SQLite and module state on the `data` claim, backed up by VolSync.
- **Secret key:** `lifeos-key` is generated once by External Secrets and orphaned. It encrypts module setup at rest; losing it makes stored module secrets unreadable, so it is never rotated by the chart.
- **Actors:** each entry in `config.actors` gets a token in its own orphaned secret, `lifeos-token-<name>`. Adding an actor never rotates the others. Read a token with `kubectl -n prod get secret lifeos-token-me -o jsonpath='{.data.LIFEOS_TOKEN_ME}' | base64 -d`.
- **Policies:** `config.policies` is the Cedar policy file. The actor marked `self` needs none.
- **Modules:** the image ships without modules. Install them at runtime with `lifeos modules install`; they live in the database, not in this chart.
- **Releases:** publishing a LifeOS release pins `image.tag` here through its `deploy-release` pipeline.
