# Lab Handout: Building MCP Servers with Spring AI

## Overview

In this lab you will build **two MCP (Model Context Protocol) servers** using Spring Boot and Spring AI, each using a different transport:

| Project | Transport | How clients connect |
|---------|-----------|---------------------|
| **week17MCPLabExercise** | STDIO | Claude Desktop launches the server process directly |
| **week18MCPStreamableHTTP** | Streamable HTTP | Any MCP client connects via `http://localhost:8080/mcp` |

### Tech Stack
- **Spring Boot** 4.0.3
- **Spring AI** 2.0.0-M2
- **Java** 25
- **MCP SDK** — `spring-ai-starter-mcp-server-webmvc`

---

## Part 1 — STDIO MCP Server (week17MCPLabExercise)

### What it does
Exposes two simple tools to Claude Desktop via the STDIO protocol:
- **calculatorTool** — Adds two numbers
- **fileReaderTool** — Reads a file and returns its content

### Key Files

| File | Purpose |
|------|---------|
| `McpTools.java` | Tool methods annotated with `@McpTool` |
| `application.properties` | STDIO config, logging, annotation scanner |
| `build.gradle` | Dependencies (no `devtools`!) |

### The `@McpTool` Annotation

Spring AI 2.0.0-M2 uses the **Spring AI Community SDK** annotation:

```java
import org.springaicommunity.mcp.annotation.McpTool;

@Component
public class McpTools {

    @McpTool(description = "A function that adds two numbers.")
    public double calculatorTool(double a, double b) {
        return a + b;
    }

    @McpTool(description = "Reads a file and returns its text content.")
    public String fileReaderTool(String filePath) {
        return Files.readString(Path.of(filePath));
    }
}
```

> **⚠️ Important:** Use `@McpTool` from `org.springaicommunity.mcp.annotation`, **not** `@Tool` from `org.springframework.ai.tool.annotation`.

### STDIO Configuration (`application.properties`)

```properties
spring.ai.mcp.server.stdio=true
spring.main.banner-mode=off
server.port=0
logging.threshold.console=off
logging.file.name=/tmp/mcp-spring-server.log
spring.ai.mcp.server.annotation-scanner.packages=com.example.week17MCPLabExercise
```

Key points:
- `spring.ai.mcp.server.stdio=true` — enables STDIO transport
- `server.port=0` — random port (avoids conflicts, Tomcat keeps JVM alive)
- `logging.threshold.console=off` — **critical!** stdout must be clean JSON-RPC only
- Logs go to `/tmp/mcp-spring-server.log` for debugging

### Build the JAR

```bash
cd week17MCPLabExercise
./gradlew bootJar
```

This creates: `build/libs/week17MCPLabExercise-0.0.1-SNAPSHOT.jar`

### Configure Claude Desktop

Edit `~/Library/Application Support/Claude/claude_desktop_config.json`:

```json
{
  "mcpServers": {
    "week17-spring-mcp": {
      "command": "/Library/Java/JavaVirtualMachines/temurin-25.jdk/Contents/Home/bin/java",
      "args": [
        "-jar",
        "/Users/<your-username>/Documents/ai-engineering-workspace/week17MCPLabExercise/build/libs/week17MCPLabExercise-0.0.1-SNAPSHOT.jar"
      ],
      "cwd": "/Users/<your-username>/Documents/ai-engineering-workspace/week17MCPLabExercise"
    }
  }
}
```

> **⚠️ Important:** Use `java -jar` directly. Do NOT use `gradlew bootRun` — the Gradle daemon doesn't pipe stdin/stdout correctly. Also do NOT use a shell script wrapper — macOS Gatekeeper blocks scripts launched by sandboxed apps.

### Testing week17 with MCP Inspector

The [MCP Inspector](https://github.com/modelcontextprotocol/inspector) is an official web-based debugging tool that connects to any MCP server.

#### Step 1: Build the JAR

```bash
cd week17MCPLabExercise
./gradlew bootJar
```

#### Step 2: Launch MCP Inspector

```bash
npx -y @modelcontextprotocol/inspector
```

This opens a web UI in your browser (typically at `http://localhost:6274`).

#### Step 3: Connect to the STDIO Server

In the MCP Inspector UI:
- **Transport Type**: select `STDIO`
- **Command**: `/Library/Java/JavaVirtualMachines/temurin-25.jdk/Contents/Home/bin/java`
- **Arguments**: `-jar /Users/<your-username>/Documents/ai-engineering-workspace/week17MCPLabExercise/build/libs/week17MCPLabExercise-0.0.1-SNAPSHOT.jar`
- Click **Connect**

You should see: `Connected` and `Server: mcp-server v1.0.0`

#### Step 4: Explore the Tools

- Click the **Tools** tab
- You should see **2 tools** listed:
  - `calculatorTool` — "A function that adds two numbers."
  - `fileReaderTool` — "A function that takes a file path as input..."

#### Step 5: Call the Calculator Tool

- Click on `calculatorTool`
- Fill in the arguments: `a` = `42`, `b` = `58`
- Click **Run**
- **Expected result**: `100.0`

#### Step 6: Call the File Reader Tool

- Click on `fileReaderTool`
- Fill in: `filePath` = `/Users/<your-username>/Documents/ai-engineering-workspace/week17MCPLabExercise/build.gradle`
- Click **Run**
- **Expected result**: The contents of `build.gradle`

### Troubleshooting STDIO

| Problem | Solution |
|---------|----------|
| No hammer icon in Claude | Check `~/Library/Logs/Claude/mcp-server-week17-spring-mcp.log` |
| "Operation not permitted" | Use `java -jar` directly, not a shell script |
| Server disconnects immediately | Remove `spring-boot-devtools` from `build.gradle` |
| "No tool methods found" | Use `@McpTool` annotation, not `@Tool` |
| Port conflict | Set `server.port=0` for random port |

---

## Part 2 — Streamable HTTP MCP Server (week18MCPStreamableHTTP)

### What it does
Exposes two real-world API tools via HTTP so any MCP client can connect:
- **weatherFunction** — Gets current weather from OpenWeatherMap API
- **flightFunction** — Gets flight status from AviationStack API

### Key Files

| File | Purpose |
|------|---------|
| `McpTools.java` | Tool methods with `@McpTool` + service injection |
| `ExternalApiService.java` | Calls OpenWeatherMap and AviationStack APIs |
| `WebClientConfig.java` | Provides `WebClient.Builder` bean |
| `application.properties` | Streamable HTTP config on port 8080 |
| `.env` | API keys (OpenAI, OpenWeatherMap, AviationStack) |
| `domain/` | Request/Response records |

### Streamable HTTP Configuration (`application.properties`)

```properties
spring.ai.mcp.server.protocol=STREAMABLE
server.port=8080
spring.ai.mcp.server.annotation-scanner.packages=com.example.week18MCPStreamableHTTP

# External API keys
weather.api.key=${OPENWEATHER_API_KEY:demo}
weather.api.url=https://api.openweathermap.org/data/2.5/weather
flight.api.key=${AVIATIONSTACK_API_KEY:demo}
flight.api.url=https://api.aviationstack.com/v1/flights
```

Key difference from week17:
- `spring.ai.mcp.server.protocol=STREAMABLE` instead of `spring.ai.mcp.server.stdio=true`
- `server.port=8080` — fixed port for HTTP clients
- No need to suppress console logging

### Testing week18 with MCP Inspector

#### Step 1: Start the Server

```bash
cd week18MCPStreamableHTTP
./gradlew bootRun
```

You should see in the console:
```
Registered tools: 2
Tomcat started on port 8080 (http)
Started Week18McpStreamableHttpApplication in 1.07 seconds
```

#### Step 2: Launch MCP Inspector

Open a **new terminal** and run:

```bash
npx -y @modelcontextprotocol/inspector
```

This opens a web UI in your browser (typically at `http://localhost:6274`).

#### Step 3: Connect to the Streamable HTTP Server

In the MCP Inspector UI:
- **Transport Type**: select `Streamable HTTP`
- **URL**: `http://localhost:8080/mcp`
- Click **Connect**

You should see: `Connected` and `Server: mcp-server v1.0.0`

> The Inspector handles all session management (session ID, initialization) automatically.

#### Step 4: Explore the Tools

- Click the **Tools** tab
- You should see **2 tools** listed:
  - `weatherFunction` — "Get current weather information for a city..."
  - `flightFunction` — "Get flight status and destination information..."

#### Step 5: Call the Weather Tool

- Click on `weatherFunction`
- Fill in the argument: `city` = `London`
- Click **Run**
- **Expected result**:
  ```json
  {"city": "London", "temperature": 22.0, "description": "partly cloudy", "humidity": 65}
  ```

#### Step 6: Call the Flight Tool

- Click on `flightFunction`
- Fill in the argument: `flightNumber` = `AI123`
- Click **Run**
- **Expected result**:
  ```json
  {"flightNumber": "AI123", "status": "scheduled", "departure": "JFK", "arrival": "LHR", "destination": "London"}
  ```

---

## Architecture Comparison

```
┌─────────────────────────────────────────────────────────┐
│                     week17 (STDIO)                      │
│                                                         │
│  Claude Desktop ──stdin/stdout──► java -jar server.jar  │
│                                                         │
│  • Claude launches the process                          │
│  • Communication via stdin/stdout pipes                 │
│  • Only ONE client at a time                            │
│  • Must suppress ALL console logging                    │
└─────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────┐
│               week18 (Streamable HTTP)                  │
│                                                         │
│  Any MCP Client ──HTTP POST──► localhost:8080/mcp       │
│                                                         │
│  • Server runs independently on port 8080               │
│  • Communication via HTTP + Server-Sent Events          │
│  • MULTIPLE clients can connect simultaneously          │
│  • Console logging is fine                              │
└─────────────────────────────────────────────────────────┘
```

---

## Common Pitfalls & Tips

| # | Pitfall | Tip |
|---|---------|-----|
| 1 | Using `@Tool` instead of `@McpTool` | Spring AI 2.0.0-M2 uses the community `@McpTool` annotation |
| 2 | Using `gradlew bootRun` for STDIO | Gradle daemon doesn't pipe stdin — use `java -jar` |
| 3 | Including `spring-boot-devtools` | Devtools forks the JVM, breaking STDIO pipe |
| 4 | Log output on stdout | Use `logging.threshold.console=off` for STDIO servers |
| 5 | Shell script wrappers on macOS | macOS Gatekeeper blocks scripts from sandboxed apps |
| 6 | Missing `WebClient.Builder` bean | WebMVC apps need an explicit `@Bean WebClient.Builder` |
| 7 | Forgetting annotation scanner | Set `spring.ai.mcp.server.annotation-scanner.packages` |
