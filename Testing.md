# Testing the MCP Server

1. Open your Claude Desktop configuration file. You can find it at:
   - Mac: `~/Library/Application Support/Claude/claude_desktop_config.json`
   - Windows: `%APPDATA%\Claude\claude_desktop_config.json`

2. Copy and paste the contents of `CLAUDE_CONFIG.json` into your Claude configuration file. Restart the Claude Desktop app.

3. To verify the tools are working, open Claude Desktop and give the AI the following prompt:

> Please test these two tools that my MCP server provides:
> 1. Use the calculatorTool to add 1349 and 882.
> 2. Use the fileReaderTool to read the contents of `/Users/vikasbharti/Documents/ai-engineering-workspace/week17MCPLabExercise/Testing.md` (this file).
> 
> Let me know the results of both operations!
