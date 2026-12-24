# Instructions for AI agents

## Lanework board

Cards for this repo live on Lanework, through the `lanework` MCP server.
Follow its instructions for finding the board, writing cards and working
them. If the server is not connected, say so and stop rather than tracking
the work another way.

## Tasks

Project tasks run through mise (`mise.toml`, `.mise/tasks/`): `mise run build`,
`mise run test`. Add new ones there, not in a `scripts/` folder.

## Reading other apps' settings

Check access before reading another app's container: without Full Disk Access,
`defaults` reports the key as "not found". Show "needs permission" then, never
"off".
