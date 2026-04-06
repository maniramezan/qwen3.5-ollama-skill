---
name: qwen35-ollama
description: "Use Qwen 3.5 models via local Ollama for structured generation, batch processing, and content tasks. Covers: API quirks (system message bug), recommended sampling params, thinking mode handling, JSON extraction, and performance expectations. Use when: (1) calling Ollama with Qwen 3.5, (2) writing scripts that use local LLMs for batch content generation, (3) debugging Ollama hanging or returning empty responses, (4) structured JSON output from Qwen models."
license: MIT
metadata:
  version: "0.1.0"
---

# Qwen 3.5 on Ollama

## Quick Reference Checklist

| Problem | Mitigation | Value |
|---------|-----------|-------|
| Semantic Loops | Presence Penalty | 1.5 |
| Drift / Anxiety | Lower Temperature | 0.7 (no-think) or 1.0 (think) |
| Timeout Variance | Disable Thinking | `think: false` |
| Infinite Hangs | API Endpoint | Use `/api/generate` |
| Repeat token loops | Repeat Penalty | 1.0 (disabled) |

## Overview

Qwen 3.5 is Alibaba's hybrid architecture model (Gated Delta Networks + Mixture of Experts). It is **not** the same as Qwen 3 - it uses a different chat template, different default parameters, and has a distinct set of Ollama quirks.

This skill captures hard-won operational knowledge for using Qwen 3.5 via local Ollama (`/api/chat` and `/api/generate` endpoints).

## Critical: System Message Bug

**The `/api/chat` endpoint hangs indefinitely when a `system` role message is included.**

Qwen 3.5 on Ollama uses built-in `RENDERER qwen3.5` and `PARSER qwen3.5` instead of a traditional Jinja2 chat template. When you send a `system` role message, the model streams empty tokens forever and never produces output.

### What Fails

```python
# DO NOT DO THIS - causes infinite hang
payload = {
    "model": "qwen3.5:35b",
    "messages": [
        {"role": "system", "content": "You are a helpful assistant."},
        {"role": "user", "content": "Hello"},
    ],
    "stream": False,
}
requests.post("http://localhost:11434/api/chat", json=payload, timeout=600)
# ^ This will hang until timeout
```

### What Works

**Option A: Use `/api/generate` with the `system` field (recommended)**

The `/api/generate` endpoint supports a top-level `system` field that works correctly with Qwen 3.5 - no hang, clean separation of system and user content.

```python
payload = {
    "model": "qwen3.5:35b",
    "system": "You are a helpful assistant.",
    "prompt": "Hello",
    "stream": False,
}
requests.post("http://localhost:11434/api/generate", json=payload, timeout=600)
# Response: resp.json()["response"]
```

**Option B: Embed system instructions in the user message (`/api/chat`)**

If you need multi-turn conversation structure, prepend system instructions to the first user message. Never use a `system` role message.

```python
system_instructions = "You are a helpful assistant.\n\n"
user_content = "Hello"

payload = {
    "model": "qwen3.5:35b",
    "messages": [
        {"role": "user", "content": system_instructions + user_content},
    ],
    "stream": False,
}
```

Prefer Option A for single-turn batch scripts. Use Option B only when multi-turn context is required.

## Recommended Sampling Parameters (Unsloth)

Source: https://unsloth.ai/docs/models/qwen3.5

| Parameter | Thinking, General | Thinking, Precise Coding | Non-Thinking, General | Non-Thinking, Reasoning |
|-----------|------------------|-------------------------|----------------------|------------------------|
| temperature | **1.0** | 0.6 | **0.7** | 1.0 |
| top_p | 0.95 | 0.95 | 0.8 | 0.95 |
| top_k | 20 | 20 | 20 | 20 |
| presence_penalty | **1.5** | 0.0 | **1.5** | 1.5 |
| repeat_penalty | **1.0** (disabled) | **1.0** (disabled) | **1.0** (disabled) | **1.0** (disabled) |

**Critical corrections from Unsloth docs:**
- `presence_penalty` should be **1.5**, NOT 2.0. Higher values decrease performance.
- `repeat_penalty` should be **1.0** (disabled). Setting it above 1.0 is NOT recommended.
- Temperature varies by mode: 0.7 for non-thinking general, 1.0 for thinking general.

### Thinking Mode: When to Use

**Use `think: true` for:**
- Complex multi-step reasoning
- Exercise/content generation requiring pedagogical judgment
- Tasks where output quality matters more than speed

**Use `think: false` for:**
- Straightforward extraction or classification
- Simple rewriting or vocabulary substitution
- Batch processing where speed matters and the task is mechanical

**Observed tradeoffs (Qwen 3.5 35B):**

| | Think OFF | Think ON |
|---|---|---|
| Speed | ~30s/file | ~120s/file (4x slower) |
| Instruction following | May ignore formatting rules (e.g. blank markers) | Follows complex instructions reliably |
| Distractor quality | Mechanical/formulaic, sometimes fake words | More pedagogically sound |
| Timeout risk | Near zero | Low with correct params |

### Thinking Loop Mitigation

The 35B model can enter **semantic re-evaluation loops** in `<think>` blocks - writing "Wait... let me check that again" repeatedly. With the correct Unsloth parameters (`presence_penalty: 1.5`, `repeat_penalty: 1.0`, `temperature: 1.0`), this is significantly reduced compared to the old wrong params (`presence_penalty: 2.0`, `repeat_penalty: 1.1`, `temperature: 0.4`).

Additional mitigation via system prompt:
> "Limit your reasoning to a maximum of 3 steps. If you find yourself re-evaluating the same point, stop immediately and provide the final answer based on your first conclusion."

### Thinking Mode Toggle

Use the `think` parameter in the API payload:

```python
# Disable thinking - faster, use for straightforward tasks
payload = {
    "model": "qwen3.5:35b",
    "prompt": "...",
    "stream": False,
    "think": False,
    "options": {
        "temperature": 0.7,
        "top_p": 0.8,
        "top_k": 20,
        "presence_penalty": 1.5,
        "repeat_penalty": 1.0,
    },
}

# Enable thinking - slower, use for complex reasoning / generation
payload = {
    "model": "qwen3.5:35b",
    "prompt": "...",
    "stream": False,
    "think": True,
    "options": {
        "temperature": 1.0,
        "top_p": 0.95,
        "top_k": 20,
        "presence_penalty": 1.5,
        "repeat_penalty": 1.0,
    },
}
```

## Structured JSON Output

Qwen 3.5 is generally good at producing JSON when asked, but has these tendencies:

1. **Think tags contain markdown fences** - when `think: true`, the `<think>...</think>` block often contains its own `` ```json `` fences as the model reasons about the output format. If you strip fences before stripping think tags, you will corrupt the actual JSON. **Always strip `<think>` blocks first, then strip fences.**
2. **Wraps JSON in markdown fences** - the actual output (after think block) may still be wrapped in `` ```json `` / `` ``` `` fences
3. **Adds commentary before/after the JSON** - extract the JSON array/object from surrounding text
4. **Uses variant blank markers** - when asked for `[___]` in cloze exercises, may produce `[____]` (4+ underscores) or `__` (no brackets). Post-process to normalize. Reinforce the exact format in both system and user prompts.

### Robust JSON Extraction Pattern

```python
import json
import re

def strip_think_tags(text: str) -> str:
    """Remove <think>...</think> blocks - MUST run before fence stripping."""
    return re.sub(r"<think>.*?</think>", "", text, flags=re.DOTALL).strip()

def extract_json_array(text: str) -> list | None:
    """Extract a JSON array from LLM output with think tags, fences, and stray text."""
    # Step 1: Strip thinking blocks FIRST (they contain markdown fences)
    text = strip_think_tags(text)

    # Step 2: Strip markdown fences from the actual output
    text = re.sub(r"```(?:json)?\s*", "", text)
    text = re.sub(r"```", "", text)
    text = text.strip()

    # Step 3: Find outermost [ ... ]
    start = text.find("[")
    end = text.rfind("]")
    if start != -1 and end != -1 and end > start:
        try:
            return json.loads(text[start : end + 1])
        except json.JSONDecodeError:
            pass

    # Fallback
    try:
        return json.loads(text)
    except json.JSONDecodeError:
        return None
```

## Performance Expectations

Benchmarks from `qwen3.5:35b` (23GB, loaded in VRAM, context length 32768):

| Task | Thinking | Approx Time | Eval Tokens |
|------|----------|-------------|-------------|
| CEFR vocabulary audit (1 file ~500 tokens) | Off | 10-30s | ~500 |
| Generate 10 cloze exercises | Off | 20-40s | ~1100 |
| Generate 10 cloze exercises | On | 90-150s | ~5500 |
| Simple classification prompt | Off | 10-20s | ~500 |

For batch processing of 128 files: ~70 min with thinking off, ~270 min with thinking on.

### Timeout Recommendations

| Model | Timeout |
|-------|---------|
| `qwen3.5:35b` | `timeout=600` (10 min) |
| `qwen3.5:9b` | `timeout=120` (2 min) |

### Retry Strategy

The model occasionally produces malformed JSON or wrong schema. Implement retries (3 attempts typical) with the same prompt - subsequent attempts usually succeed.

## Model Identification

```bash
# Check available Qwen models
ollama list | grep qwen

# Confirm model details
ollama show qwen3.5:35b
```

Key identifiers:
- Family: `qwen35moe`
- Architecture: Gated Delta Networks + MoE (hybrid)
- NOT the same as `qwen3:32b` (different architecture, different template)
- Multimodal capable (though text-only use is most common via Ollama)

## Common Pitfalls

1. **Confusing Qwen 3 and Qwen 3.5** - different models, different templates, different behavior. Qwen 3 uses a Jinja2 template and handles system messages fine. Qwen 3.5 does not.
2. **Using `system` role in `/api/chat`** - causes infinite hang. Use `/api/generate` with the `system` field instead.
3. **Setting `presence_penalty` above 1.5** - Unsloth docs explicitly warn that higher values decrease performance. Use 1.5, not 2.0.
4. **Setting `repeat_penalty` above 1.0** - should be disabled (1.0) per Unsloth recommendations.
5. **Using wrong temperature for mode** - non-thinking general wants 0.7, thinking general wants 1.0. Don't use 0.4 (too low, causes drift).
6. **Stripping markdown fences before think tags** - the `<think>` block itself contains markdown fences. Strip think blocks first, then fences, or your JSON extraction will break.
7. **Leaving thinking on for simple tasks** - use `think: false` for straightforward extraction, classification, or templated generation. Only enable thinking for complex reasoning.
8. **Using Ollama default temperature** - `temperature=1` is the Ollama default. Always set explicitly per mode.
9. **Assuming fast responses** - even simple prompts take 30s+ with thinking enabled on 35B. Plan batch scripts accordingly.
10. **Setting `stream: true` and expecting a single response** - when streaming, you must concatenate chunks. Use `stream: false` for simpler scripting.

## Ollama API Quick Reference

### `/api/generate` (recommended for Qwen 3.5)

```python
# Non-thinking mode (fast, general tasks)
requests.post("http://localhost:11434/api/generate", json={
    "model": "qwen3.5:35b",
    "system": "You are a helpful assistant.",
    "prompt": "...",
    "stream": False,
    "think": False,
    "options": {
        "temperature": 0.7,
        "top_p": 0.8,
        "top_k": 20,
        "presence_penalty": 1.5,
        "repeat_penalty": 1.0,
    },
}, timeout=600)

# Thinking mode (slower, complex reasoning)
requests.post("http://localhost:11434/api/generate", json={
    "model": "qwen3.5:35b",
    "system": "You are a helpful assistant.",
    "prompt": "...",
    "stream": False,
    "think": True,
    "options": {
        "temperature": 1.0,
        "top_p": 0.95,
        "top_k": 20,
        "presence_penalty": 1.5,
        "repeat_penalty": 1.0,
    },
}, timeout=600)

# Response: resp.json()["response"]
```

### `/api/chat` (only if multi-turn is needed)

```python
requests.post("http://localhost:11434/api/chat", json={
    "model": "qwen3.5:35b",
    "messages": [
        # NO system role - embed system instructions in user content
        {"role": "user", "content": "..."},
    ],
    "stream": False,
    "think": False,
    "options": {
        "temperature": 0.7,
        "top_p": 0.8,
        "top_k": 20,
        "presence_penalty": 1.5,
        "repeat_penalty": 1.0,
    },
}, timeout=600)

# Response: resp.json()["message"]["content"]
```

## Checklist Before Running Batch Scripts

1. **Toggle thinking**: Set `think: false` for speed on simple tasks. Use `think: true` for complex generation where quality matters.
2. **Use `/api/generate`**: Always use the `/api/generate` endpoint with the `system` field to avoid the `/api/chat` system-role infinite hang bug.
3. **Use Unsloth-recommended params**: `presence_penalty: 1.5`, `repeat_penalty: 1.0` (disabled). Match temperature and top_p to the think mode.
4. **Set timeouts by model size**: `timeout=600` for 35B, `timeout=120` for 9B.
5. **Output parsing order**: If `think: true`, strip `<think>...</think>` blocks **before** stripping markdown fences - the think block often contains its own fences that will corrupt JSON extraction.
6. **Explicit sampling params**: Set `temperature`, `top_p`, `top_k` explicitly - do not rely on Ollama defaults.
7. **Retries (3x)**: The model occasionally produces malformed JSON. Retry with the same prompt.
8. **Post-processing**: Normalize known output quirks (e.g., `[____]` -> `[___]` for cloze blanks).
