# Jarvis

Jarvis starts with a single SQLite writer and the `gemma-4-26b-a4b` llama-swap
model. The ClusterIP service is available through Kubernetes port forwarding.

```sh
kubectl -n prod port-forward svc/jarvis 8000:8000
```

Open `http://localhost:8000` and check `/ready` before trying a text conversation.

For Hindsight Personal, create a Secret containing the Jarvis MCP configuration
as `mcp.json`, then set `container.mcpConfigSecret` to its name. Put credentials
in a dedicated Secret named in `container.envSecret`. For speech, set the
existing read-only `container.modelsClaim` and set `JARVIS_ASR_MODEL_DIR`
and `JARVIS_TTS_MODEL_DIR` in `container.env` to model paths under `/models`.

The first deployment pins a CI build by digest. When the first stable release
is available, set `image.tag` to `<version>@sha256:<digest>` so the existing
[Renovate flow](../../../docs/renovate.md) can propose stable image updates.
Use `jarvis-backup` to create consistent SQLite backups, and copy them off the
pod's volume.
