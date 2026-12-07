# Jarvis

The voice agent from [ai/jarvis](https://code.olsen.cloud/ai/jarvis), as a single
instance on the private network: `https://jarvis.olsen.cloud`. The root address
is the app: sign in, then talk to the agent. The API reference is at `/api/docs`.
The Istio route is private and the NetworkPolicy admits the private gateway pods
only.

## Sign-in

People sign in through Authentik, as the public client `jarvis` (`oidc` in the
values). Who may sign in is Authentik's decision: the group
`gitops/<namespace>/jarvis` (`oidc.members`) and the groups in
`oidc.allowedGroups`. Jarvis checks no group itself. The Authentik operator
writes the issuer and client ID to the `jarvis-oidc-credentials` Secret.

The operator's tools use a token instead, generated once into the
`jarvis-operator` Secret:

```sh
export JARVIS_TOKEN=$(kubectl -n prod get secret jarvis-operator -o jsonpath='{.data.JARVIS_OPERATOR_TOKEN}' | base64 -d)
```

With `oidc.enabled: false` there is no sign-in and the API answers anyone who
can reach it.

## Two volumes

- `data` holds the database and is backed up.
- `models` holds the speech models, about 740 MB, and is not: the pod downloads
  whatever is missing when it starts. When that fails the agent starts without
  voice; the `models` init container's log says why.

The key that encrypts the agent's stored secrets is generated once into the
`jarvis-key` Secret. A restored `data` volume is only complete with that key:
with another one the stored secrets have to be set again.

## Configure the agent

MCP servers, secrets and skills are set through the API and kept in the
database. Use the `jarvis` CLI from the source repository against the deployment:

```sh
export JARVIS_URL=https://jarvis.olsen.cloud   # and JARVIS_TOKEN, see above
jarvis secret set mcphub-auth --from-env MCPHUB_AUTHORIZATION_HEADER
jarvis mcp add mcphub https://mcphub.olsen.cloud/mcp/jarvis -s 'Authorization: mcphub-auth'
jarvis skill add memory -d "Look up what is known about the user."
jarvis skill tool add memory mcphub hindsight-personal-recall --slow
jarvis chat "What do you remember about me?"
```

For local troubleshooting, `kubectl -n prod port-forward svc/jarvis 8000:8000`
and use `JARVIS_URL=http://localhost:8000`, with the same token.

## Settings and image

`container.env` carries the model server and model; the
[operations guide](https://code.olsen.cloud/ai/jarvis/src/branch/main/docs/operations.md#configuration)
lists every setting. Put anything confidential in a Secret and name it in
`container.envSecret`.

The image is pinned by digest. Until a stable release exists it is a CI build
from `main` (`sha-<commit>`); once one does, set `image.tag` to
`<version>@sha256:<digest>` so the [Renovate flow](../../../docs/renovate.md)
can propose updates.

## Left over from the Python implementation

The `data` volume still holds `jarvis.sqlite3` from the earlier implementation.
The agent does not read it. Delete it once nothing in it is wanted.
