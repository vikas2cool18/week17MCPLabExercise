package com.example.week17MCPLabExercise;

import org.springaicommunity.mcp.annotation.McpTool;
import org.springframework.stereotype.Component;

import java.nio.file.Files;
import java.nio.file.Path;

@Component
public class McpTools {

    @McpTool(description = "A function that adds two numbers.")
    public double calculatorTool(double a, double b) {
        return a + b;
    }

    @McpTool(description = "A function that takes a file path as input and returns the text content of that file.")
    public String fileReaderTool(String filePath) {
        try {
            return Files.readString(Path.of(filePath));
        } catch (Exception e) {
            return "Error reading file: " + e.getMessage();
        }
    }
}
