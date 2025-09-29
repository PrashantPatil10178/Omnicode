# How the OmniCode Router Works

This document explains the request lifecycle and routing logic of the OmniCode router.

## 1. Server Initialization

- The application is started via the command line (`omnicode start`). The entry point for this is `src/cli.ts`.
- The `start` command executes the `run()` function from `src/index.ts`.
- The `run()` function initializes a [Fastify](https://www.fastify.io/) web server.

## 2. Request Interception

- A `preHandler` hook is registered on the Fastify server for all incoming requests to the `/v1/messages` endpoint. This hook is the `router` function located in `src/utils/router.ts`.
- This means that before any request to the Anthropic-compatible `/v1/messages` endpoint is processed, it is first intercepted by our routing logic.

## 3. The Routing Logic

The core routing logic resides in `src/utils/router.ts`. Here's how it determines which model to use for a given request:

1.  **Token Calculation**: It first calculates the total token count of the request payload, including messages, system prompts, and tools.

2.  **Custom Router**: It checks if a `CUSTOM_ROUTER_PATH` is defined in the `~/.omnicode/config.json` file. If it is, the router will load and execute this custom JavaScript file, passing the request object and configuration to it. The custom router is then responsible for returning the final model name.

3.  **Built-in Router (`getUseModel`)**: If a custom router is not specified or does not return a model, the built-in routing logic (`getUseModel` function) is triggered. It applies the following rules in order:
    - **Explicit Model**: If the requested model is specified in the format `"Provider,ModelName"` (e.g., via the `/model` command in Claude Code), it uses that specific model from the configured provider.
    - **Long Context**: If the calculated token count exceeds the `longContextThreshold` (defaults to 60,000 tokens), it routes the request to the model specified under `Router.longContext` in the config.
    - **Sub-agent Model**: It checks for a special `<CCR-SUBAGENT-MODEL>` tag in the system prompt to route internal sub-agent tasks to a specific model.
    - **Background Model**: If the original request was for a fast model like `claude-3-5-haiku`, it routes it to the model specified under `Router.background`. This is useful for low-priority background tasks.
    - **Think Model**: If the request body contains a `thinking: true` flag, it's routed to the model specified under `Router.think`.
    - **Web Search Model**: If the request includes a `web_search` tool, it's routed to the model specified under `Router.webSearch`.
    - **Default Model**: If none of the above rules match, the request is sent to the `Router.default` model.

## 4. Request Modification and Forwarding

- Once the target model is determined, the `router` function modifies the `req.body.model` property of the incoming request object.
- After the `preHandler` hook completes, Fastify passes the modified request to the final handler, which then forwards it to the selected LLM provider and model.
