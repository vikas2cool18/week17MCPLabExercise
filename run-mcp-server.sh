#!/bin/bash
# MCP Server launcher for Claude Desktop
# Runs Spring Boot directly via java -jar (bypasses Gradle daemon stdin issue)

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
JAR_FILE="$SCRIPT_DIR/build/libs/week17MCPLabExercise-0.0.1-SNAPSHOT.jar"
JAVA_BIN="/Library/Java/JavaVirtualMachines/temurin-25.jdk/Contents/Home/bin/java"

# Debug output goes to stderr (visible in Claude Desktop MCP logs)
echo "MCP Server starting..." >&2
echo "SCRIPT_DIR=$SCRIPT_DIR" >&2
echo "JAR_FILE=$JAR_FILE" >&2
echo "JAVA_BIN=$JAVA_BIN" >&2

# Verify java exists
if [ ! -f "$JAVA_BIN" ]; then
  echo "ERROR: Java not found at $JAVA_BIN" >&2
  # Fallback to system java
  JAVA_BIN="$(which java 2>/dev/null || echo /usr/bin/java)"
  echo "Falling back to: $JAVA_BIN" >&2
fi

# Build JAR if missing
if [ ! -f "$JAR_FILE" ]; then
  echo "JAR not found, building..." >&2
  cd "$SCRIPT_DIR" && ./gradlew bootJar -q 2>&2
fi

# Verify JAR exists
if [ ! -f "$JAR_FILE" ]; then
  echo "ERROR: JAR still not found at $JAR_FILE" >&2
  exit 1
fi

echo "Launching: $JAVA_BIN -jar $JAR_FILE" >&2

# exec replaces this shell process with java, keeping stdin/stdout connected
exec "$JAVA_BIN" -jar "$JAR_FILE"
