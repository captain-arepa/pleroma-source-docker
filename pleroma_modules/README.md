# Custom Modules

Put custom Elixir modules here so they are available through `PLEROMA_MODULES_DIR`.

For a custom MRF policy, add the module file in this directory and then include it in your Pleroma config, for example:

```elixir
config :pleroma, :mrf,
  policies: [
    Pleroma.Custom.MRF.NoopPolicy,
    Pleroma.Web.ActivityPub.MRF.ObjectAgePolicy,
    Pleroma.Web.ActivityPub.MRF.TagPolicy
  ]
```

The sample policy below is intentionally harmless. Replace it with your own policy logic once you are ready.
