# Octobox API

Copy your API token from [settings](/settings) and send it in the `Authorization` header over HTTPS. The token grants write access, including permission to delete your account.

Set `OCTOBOX_URL` to your instance URL without a trailing slash and `OCTOBOX_TOKEN` to your token. This request lists unread review requests in your inbox.

```sh
curl --get "$OCTOBOX_URL/api/notifications.json" \
  --header "Authorization: Bearer $OCTOBOX_TOKEN" \
  --data-urlencode 'q=inbox:true unread:true reason:review_requested'
```

## Search and pagination

Without filters, the list shows your inbox. A search with `q` includes archived notifications unless you add `inbox:true`. Add title words to search subject titles, as in `repo:octobox/octobox -author:dependabot pagination`.

| Filter | Example |
| --- | --- |
| Repository or owner | `repo:octobox/octobox`, `owner:octobox` (also `org:` or `user:`) |
| Subject | `type:issue,pull_request number:42` |
| People | `author:andrew assignee:andrew` |
| Labels | `label:"help wanted"`, `unlabelled:true` |
| Reason, state and checks | `reason:mention,assign state:open status:success` |
| Inbox and read state | `inbox:true`, `archived:true`, `unread:false`, `starred:true`, `muted:false` |
| Subject and repository flags | `draft:false`, `bot:false`, `locked:true`, `private:true` |
| Sorting | `sort:updated order:desc`, `sort:read order:asc`, `sort:subject order:asc` |

Separate alternative values with commas and quote values that contain spaces. Prefix a filter with `-` to exclude matches, except for `unlabelled`, `sort` and `order`. The separate query parameters `starred=false` and `archive=false` leave those views off. To exclude starred notifications, use `q=inbox:true starred:false`.

Pages start at 1 and default to 20 records. Set `per_page` up to 100 and follow `pagination.total_pages`. Counts by type and reason cover all matching pages. The `unread_repositories` counts include only unread matches.

For bulk actions, repeat `id[]` for each notification, as in `id[]=42&id[]=43`. With `id[]=all`, the action applies to every match across pages. Use the same `q` as the list request to limit the selection. Include `inbox:true` in `q` to limit it to the inbox; other queries also match archived notifications. Explicit IDs take precedence over filters.

See the [OpenAPI document](https://github.com/octobox/octobox/blob/main/openapi.yaml) for paths, request bodies and response fields. Read the `error` field on failed requests and `errors` for existing validation responses with status `422`.
