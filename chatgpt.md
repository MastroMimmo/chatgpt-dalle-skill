---
name: chatgpt
description: Use ChatGPT desktop to generate images via DALL-E without API. Automates the ChatGPT desktop app via UI automation and cache extraction. Use when the user asks to generate images, create DALL-E art, or needs capabilities only ChatGPT has. Triggers on "generate image", "create image", "make a picture", "DALL-E", "use ChatGPT", "ask ChatGPT", "crea immagine", "genera immagine".
---

# ChatGPT Desktop Bridge

Generate images via DALL-E using ChatGPT desktop — no API key needed.

## How It Works

1. Closes any running ChatGPT instance
2. Relaunches via `chatgpt://` protocol (fresh chat with auto-focused input)
3. Pastes the prompt via clipboard + SendInput
4. Monitors Chromium cache for new PNG/JPEG files (>100KB)
5. Copies the DALL-E image to the output path
6. Closes ChatGPT

## Usage

```bash
powershell.exe -ExecutionPolicy Bypass -File "C:\Users\YOUR_USER\.claude\scripts\chatgpt-generate-image.ps1" \
  -Prompt "YOUR DALL-E PROMPT HERE" \
  -OutputPath "C:\Users\YOUR_USER\Desktop\output.png" \
  -WaitSeconds 70
```

### Parameters

| Parameter | Required | Default | Description |
|-----------|----------|---------|-------------|
| `-Prompt` | Yes | - | The DALL-E image generation prompt |
| `-OutputPath` | Yes | - | Windows path for the saved image |
| `-WaitSeconds` | No | 60 | Max seconds to wait for image in cache |

### Output

- `SUCCESS:C:\path\to\image.png` — image saved successfully
- `FAILED:reason` — generation or extraction failed

## Example Workflow

```bash
# Generate an image
RESULT=$(powershell.exe -ExecutionPolicy Bypass \
  -File "C:\Users\YOUR_USER\.claude\scripts\chatgpt-generate-image.ps1" \
  -Prompt "A futuristic city at sunset, cyberpunk style, neon lights" \
  -OutputPath "C:\Users\YOUR_USER\Desktop\city.png" \
  -WaitSeconds 70 2>&1)

# Check result
if echo "$RESULT" | grep -q "SUCCESS:"; then
    echo "Image generated!"
fi
```

## Prompt Tips

- Be specific about style: "photorealistic", "watercolor", "pixel art", "3D render", "cartoon"
- Include composition: "centered", "close-up", "wide angle", "white background"
- Specify mood/lighting: "golden hour", "dramatic lighting", "soft pastel colors"

## Requirements

- ChatGPT desktop installed (Microsoft Store: OpenAI ChatGPT)
- ChatGPT logged in with active account
- Windows (WSL2 compatible — script runs via powershell.exe)

## Limitations

- One image at a time (sequential)
- ~15-30 second generation time per image
- Closes and reopens ChatGPT for each generation (ensures clean state)
- Extracts from Chromium cache (clean PNG, no UI artifacts)
