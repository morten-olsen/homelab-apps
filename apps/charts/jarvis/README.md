# Jarvis

Jarvis starts with a single SQLite writer and the `gemma-4-26b-a4b` llama-swap
model. Open `https://jarvis.olsen.cloud` from the private network. The Istio
route supports WebSockets and the NetworkPolicy permits ingress from the private
gateway pods. For local troubleshooting, use `kubectl -n prod port-forward
svc/jarvis 8000:8000` and open `http://localhost:8000`.

Apply [MCP configuration](https://code.olsen.cloud/ai/jarvis/src/branch/main/docs/mcp.md) by supplying the private JSON on stdin to
`kubectl -n prod exec -i deploy/jarvis -- jarvis-mcp-config`. Jarvis saves it on
its data volume.

For speech, set the existing read-only `container.modelsClaim` and set
`JARVIS_ASR_MODEL_DIR` and `JARVIS_TTS_MODEL_DIR` in `container.env` to model
paths under `/models`.

The first deployment pins a CI build by digest. When the first stable release
is available, set `image.tag` to `<version>@sha256:<digest>` so the existing
[Renovate flow](../../../docs/renovate.md) can propose stable image updates.
Use `jarvis-backup` to create consistent SQLite backups, and copy them off the
pod's volume.
