# Octobox API

Copy your API token from [settings](/settings) and send it in the `Authorization` header over HTTPS. The token grants write access, including permission to delete your account.

Set `OCTOBOX_URL` to your instance URL without a trailing slash and `OCTOBOX_TOKEN` to your token. This request lists unread review requests in your inbox.

```sh
curl --get "$OCTOBOX_URL/api/notifications.json" \
  --header "Authorization: Bearer $OCTOBOX_TOKEN" \
  --data-urlencode 'q=inbox:true unread:true reason:review_requested'
```

For bulk actions, repeat `id[]` for each notification, as in `id[]=42&id[]=43`. With `id[]=all`, the action applies to every match across pages. Use the same `q` as the list request to limit the selection. Include `inbox:true` in `q` to limit it to the inbox; other queries also match archived notifications. Explicit IDs take precedence over filters.

See the [OpenAPI document](https://github.com/octobox/octobox/blob/main/openapi.yaml) for paths, request bodies and response fields. Read the `error` field on failed requests and `errors` for existing validation responses with status `422`.
