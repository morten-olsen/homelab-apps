# Jarvis

The chart is disabled pending a published Jarvis release and deployment settings.
The deployment uses a single SQLite writer and a ClusterIP service for private
access through Kubernetes port forwarding. A NetworkPolicy blocks ingress from
other workloads.

1. Pin a published `code.olsen.cloud/ai/jarvis` version and digest in `image.tag`,
   using `<version>@sha256:<digest>`. Verify registry access from the cluster and
   set `imagePullSecrets` for a private package.
2. The default llama-swap model is `qwen3-8b-fast`. For
   Hindsight Personal, create a Secret containing the Jarvis MCP configuration
   as `mcp.json`, then set `container.mcpConfigSecret` to its name. Put credentials
   in a dedicated Secret named in `container.envSecret`. For speech, set the
   existing read-only `container.modelsClaim` and set `JARVIS_ASR_MODEL_DIR`
   and `JARVIS_TTS_MODEL_DIR` in `container.env` to model paths under `/models`.
3. Rename this directory to `jarvis` in a reviewed change and run
   `mise exec -- scripts/ci/validate-charts.sh apps/charts/jarvis`. After Argo CD
   syncs, use `kubectl -n prod port-forward svc/jarvis 8000:8000` and open
   `http://localhost:8000`. Check `/ready`, then try a conversation.

After enablement, the existing [Renovate flow](../../../docs/renovate.md) proposes
updates to the pinned release image. Use `jarvis-backup` to create consistent
SQLite backups, and copy them off the pod's volume.
