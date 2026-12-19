# A local stocking for your agent

The application includes an MCP server in the same signed executable as the CLI. It speaks newline-delimited JSON-RPC over standard input and output. It has no listening socket, shell command tool, API key, installer, telemetry or launch agent. Your chosen client may still send tool results and images to its model provider. Use an isolated profile if you prefer to keep your own appearance local.

## Start with a preview

Install the release and use the actual executable path. Run this in Terminal to print a path you can paste into an app whose configuration does not expand shell expressions.

```sh
lights="$HOME/Applications/Christmas Lights.app/Contents/MacOS/lights"
"$lights" --version
"$lights" mcp config
printf '%s\n' "$lights"
```

`lights mcp config` prints ready-to-merge JSON. Leave its absolute path on your Mac. It never opens or writes the client configuration. For a client with separate settings fields, set the client’s command to that absolute path, including its spaces. Set its argument list to `["mcp"]`. The client starts and stops the process. Running it directly from Terminal will wait for protocol messages.

Try asking “Show me a picture of Fir Run with red and cream lights. Leave my desktop alone.” The server renders just the scene. It never captures your desktop.

### Claude

[Claude Code supports local stdio servers](https://code.claude.com/docs/en/mcp). Set up the command in the project where you want to use it.

```sh
claude mcp add --transport stdio christmas-lights -- "$lights" mcp
```

[Claude Desktop also supports local MCP servers](https://support.claude.com/en/articles/10949351-getting-started-with-local-mcp-servers-on-claude-desktop). For a client that supports direct JSON configuration, merge the example below into the existing configuration, filling in the printed absolute path. Keep other servers intact. There is no packaged Desktop Extension in this release.

### ChatGPT desktop and Codex

[The local Codex host supports stdio](https://developers.openai.com/codex/mcp/). If your desktop offers **Settings → MCP servers**, choose **Add server → STDIO** and use the printed command path with the single argument `mcp`. Restart as requested. The Codex CLI equivalent uses the same host configuration.

```sh
codex mcp add christmas-lights -- "$lights" mcp
```

[ChatGPT web custom connections require a remote deployment](https://help.openai.com/en/articles/12584461-connecting-custom-mcp-servers-in-chatgpt). Workspace and plan restrictions apply. The local command does not set that up. [Directory distribution for plugins that require local execution has separate eligibility and review](https://developers.openai.com/plugins/deploy/desktop-only). No directory submission or remote gateway is included.

### Grok

[Grok Build Terminal UI](https://docs.grok.com/build/features/mcp-servers) can launch a local command.

```sh
grok mcp add christmas-lights -- "$lights" mcp
```

[The Grok Build Agents Window](https://docs.grok.com/build/agents-window/mcp) supports local commands in `mcp.json`. Its configuration is separate from the terminal client. [The hosted Grok API’s remote MCP tool](https://docs.grok.com/developers/tools/remote-mcp) uses HTTP streaming or SSE and cannot directly launch this command. No claim of a consumer chat integration is made.

### Clients with mcpServers JSON

```json
{
  "mcpServers": {
    "christmas-lights": {
      "command": "REPLACE_WITH_THE_PRINTED_ABSOLUTE_PATH",
      "args": ["mcp"]
    }
  }
}
```

Keep this machine-specific configuration outside the source tree. To remove the integration, remove just this server entry in your client and restart it.

## Tools and limits

The default server exposes seven read-only tools.

| Tool | What it returns |
| --- | --- |
| `lights_inspect` | Current appearance, groups and revision with no settings filename |
| `lights_schema` | Types, options, defaults and limits, optionally narrowed by group |
| `lights_packs` | Up to 100 installed or bundled pack IDs, display names, setting keys, [mixer layers](Mixer.md) and layer definitions |
| `lights_compatibility` | Compare appearance controls for a target version with the current look or a pack plus overrides. Both photos use the current app. Lists omissions, clears the last ticket, and cannot prepare or restore a profile. |
| `lights_filmstrip` | A [three-frame strip](Film.md) of the current look, installed pack or settings patch. Start at 0–20 seconds. Choose 1–8 whole seconds of motion. Clears previous tickets. |
| `lights_preview` | A native 800 × 400 PNG and the exact changed settings. Optional installed pack, overrides and 0–20 seconds of simulation |
| `lights_album` | Dated notes, a card by version or a numbered [index sheet](Album.md) as a PNG |

For [a railway above the village](Railway.md), send `{"layers":{"railway":"holly-line","village":"bell-street"},"seconds":6}` to `lights_preview`. Its JSON lists changed values. For exact positions at any canvas size, use the local CLI’s `railway sample` command.

For a [northern sky](Sky.md), try `{"layers":{"celestial":"borealis","village":"bell-street"},"seconds":1.8}`. Desktop sky opacity stays out of agent edits.

For a mix, pass one `layers` object instead of `pack` to `lights_preview` or `lights_filmstrip`. Use `lights_packs` for compatible sources. For example, `{"layers":{"glass":"carillon","village":"bell-street","weather":"winter-gale"},"settings":{"snowWind":18},"seconds":5}` puts bells over blustery cottages. The response includes the revisions of the contributing sources. Removing or changing a source after preview invalidates the ticket, including single-pack previews.

For deliberate writes, change the client’s arguments to `["mcp", "--allow-edits"]` and reconnect. Enable per-call confirmation in the client. A preview ticket binds the proposed edit to its settings revision and server process. The client remains responsible for confirming the user’s intent.

1. Run `lights_inspect` and review relevant schema groups.
2. Call `lights_preview` with a patch such as `{"pack":"fir-run","settings":{"riders":3}}`.
3. Review its picture and changed fields. Get permission from the person using the Mac.
4. Call `lights_apply` with the single-use `ticket` from that preview within five minutes. A fresh preview invalidates the previous ticket. A settings conflict requires a fresh inspection and preview.
5. To reverse the most recent write by this server, call `lights_undo` with the revision returned by apply. An intervening edit prevents undo. After a restart use the app’s Undo or the CLI’s guarded history flow.

The bridge accepts the appearance subset allowed in local packs. It cannot turn on sound, alter the Shift requirement, toggle desktop power, load a path supplied by a model, install code or packs, or select or start a screen saver. The server handles both [the 2026 discovery and per-request protocol](https://modelcontextprotocol.io/specification/2026-07-28/basic/versioning) and [legacy initialization](https://modelcontextprotocol.io/specification/2025-11-25/basic/lifecycle). It processes one request at a time and discards input frames over 128 KiB. Malformed requests receive JSON-RPC errors. Tool failures return a structured error as JSON text with `isError` set.

## Test clients without a model account

The CLI already includes the native server. No package manager, runtime install or cloud credentials are needed for normal use. The optional test scripts below exercise additional clients from the source tree. Run these from the project root.

- `./Tests/clients.sh "$lights"` registers the local command in disposable configuration homes for installed Claude Code and Codex clients. It checks the Claude Code connection and the Codex transport command and arguments, then removes those fixture entries. It does not submit any text to a model.
- `./Tests/sdk.sh "$lights"` uses Node.js 20+ and npm to fetch two pinned versions of the [official TypeScript SDK](https://github.com/modelcontextprotocol/typescript-sdk) in a temporary directory. Installation scripts are disabled. The test drives the read, preview, guarded write, undo and image tools through four actual client configurations.

## Verification boundary

Run `python3 Tests/mcp.py "$lights"` in the source tree. It uses a disposable profile and real bidirectional pipes, including real rendering, edit conflicts and rollback. Client setup instructions above are based on the product documentation reviewed on 19 December 2026. They do not assert that anyone’s personal clients have been configured, that those clients are installed, or that a directory has approved this project. See [the test log](Tests.md) for precisely which entry points ran.
