# UniqCore Discord setup

Builds the community server (English) in one run: roles, categories, channels, forums, rules / welcome / FAQ
messages, and two webhooks that mirror GitHub into Discord.

| Channel | Content |
|---|---|
| `#releases` | GitHub releases of this repository |
| `#github-feed` | pushes, pull requests and issues |
| `#bug-reports`, `#suggestions` | forums with tags |
| `#installation-help`, `#framework-support`, `#script-support` | support |
| `#welcome`, `#rules`, `#faq`, `#announcements` | information (read-only) |
| `dev-chat`, `staff-chat`, `mod-log` | private (Developer / staff) |

Everything is defined in [`server-template.js`](server-template.js). Edit it and run the script again; it only creates
what is missing, so it is safe to re-run.

## Steps

1. **Create the server.** In Discord click **+ Add a Server -> Create My Own**. Discord does not let bots create servers.
2. **Create the bot.** At <https://discord.com/developers/applications> create an application, open **Bot**, click
   **Reset Token** and copy it. No privileged intents are needed.
3. **Invite the bot.** Application -> **OAuth2 -> URL Generator**: scope `bot`, permission **Administrator**
   (simplest; you can remove it afterwards). Open the generated URL and add the bot to your server.
4. **Copy the server ID.** Discord Settings -> Advanced -> enable **Developer Mode**, then right click the server ->
   **Copy Server ID**.
5. **Configure.**
   ```sh
   cd tools/discord-setup
   cp .env.example .env      # fill DISCORD_TOKEN and GUILD_ID
   npm install
   ```
   Optional: add `GITHUB_TOKEN` (scope `admin:repo_hook`, or a fine-grained token with *Webhooks: read and write* on the
   repository) so the script registers the GitHub webhooks for you. Without it the script prints the webhook URLs and the
   settings to enter at `github.com/<repo>/settings/hooks/new`.
6. **Run.**
   ```sh
   npm run plan     # prints what would be built, touches nothing
   npm run setup    # builds the server (needs Node 20.6+)
   ```
7. **Finish by hand.**
   - Put yourself in the **Owner** role.
   - The script tries to enable Discord's Community mode (needed for forums and announcement channels). If Discord
     refuses, enable it under Server Settings -> Enable Community, delete `#announcements`, `#bug-reports` and
     `#suggestions`, and run the script again.
   - Optional: set the server icon and a vanity invite, and create the permanent invite link for the README.

## Releases

Pushing a tag creates a GitHub release ([`.github/workflows/release.yml`](../../.github/workflows/release.yml)) and the
webhook posts it to `#releases`:

```sh
git tag v0.1.0
git push origin v0.1.0
```

Tags that start with `v0.` or contain a `-` are marked as pre-releases.

## Security

- `.env` is git-ignored. Never commit the bot token or the GitHub token.
- The webhook URLs the script prints are secrets. Anyone with one can post to your channel.
- If a token leaks, reset it (Discord Developer Portal / GitHub settings) and run the script again.
