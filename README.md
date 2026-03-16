# chatgpt-dalle-skill

> **Generate DALL-E images from your terminal.** No API key. No browser. Just describe what you want.

---

Your AI coding assistant tells ChatGPT desktop what to draw. The image comes back clean, ready to use.

```
> create an image of a medieval dragon guarding a treasure
> genera un gatto blu con gli occhiali da sole, stile cartoon
> make a logo: minimalist mountain with sunrise, vector style
```

No OpenAI API key needed. No credits. No billing. Uses your existing ChatGPT desktop app.

## How It Works

```
You: "generate an image of a robot painting a sunset"

Your AI assistant:
├── Closes any running ChatGPT instance
├── Launches fresh chat via chatgpt:// protocol
├── Pastes the DALL-E prompt (SendInput API)
├── Monitors Chromium cache for new PNG files
├── Extracts the clean DALL-E image (no UI artifacts)
├── Saves to your specified path
└── Closes ChatGPT — done in ~20 seconds
```

## Install

### 1. Copy the skill file

Place `chatgpt.md` in your AI assistant's commands directory:

```bash
# Example for Claude Code
cp chatgpt.md ~/.claude/commands/chatgpt.md
```

### 2. Copy the PowerShell script

```bash
mkdir -p /mnt/c/Users/YOUR_USER/.claude/scripts/
cp scripts/chatgpt-generate-image.ps1 /mnt/c/Users/YOUR_USER/.claude/scripts/
```

### 3. Edit paths

Update `chatgpt.md` to point to your script location if different from the default.

## Requirements

- **Windows 10/11** with WSL2
- **ChatGPT desktop app** installed from Microsoft Store and logged in
- **PowerShell** (included with Windows)

No Python. No Node.js. No additional dependencies.

## Usage

### From your AI assistant

Just ask naturally:

```
> generate an image of a sunset over the ocean
> crea un'immagine di un castello medievale
> make a pixel art character, 8-bit style
```

### Direct PowerShell usage

```powershell
powershell.exe -ExecutionPolicy Bypass `
  -File "C:\Users\YOU\.claude\scripts\chatgpt-generate-image.ps1" `
  -Prompt "A cyberpunk cityscape at night, neon lights, rain" `
  -OutputPath "C:\Users\YOU\Desktop\city.png" `
  -WaitSeconds 70
```

### Parameters

| Parameter | Required | Default | Description |
|-----------|----------|---------|-------------|
| `-Prompt` | Yes | - | The DALL-E prompt |
| `-OutputPath` | Yes | - | Where to save the image (Windows path) |
| `-WaitSeconds` | No | 60 | Max wait time for generation |

### Output

```
SUCCESS:C:\path\to\image.png    # image saved
FAILED:reason                    # something went wrong
```

## Architecture

```
┌─────────────────┐     chatgpt://      ┌──────────────────┐
│  AI Assistant    │ ──── protocol ────▶ │  ChatGPT Desktop │
│  (any agent)     │                     │  (UWP/Electron)  │
│                  │     SendInput       │                  │
│  Runs PS1 script │ ─── Win32 API ───▶ │  Receives prompt │
│                  │                     │  Generates image │
│                  │     Cache read      │                  │
│  Monitors cache  │ ◀── PNG extract ── │  Chromium cache  │
└─────────────────┘                     └──────────────────┘
```

**Key technique:** Instead of fighting UI automation to click "Save image", we read the DALL-E PNG directly from Chromium's disk cache. The image files have standard PNG signatures (`89 50 4E 47`) and are >100KB.

## Prompt Tips

- **Style:** "photorealistic", "watercolor", "pixel art", "3D render", "cartoon", "oil painting"
- **Composition:** "centered", "close-up", "wide angle", "bird's eye view"
- **Background:** "white background", "transparent", "gradient", "bokeh"
- **Lighting:** "golden hour", "dramatic", "soft", "neon", "studio lighting"
- **Quality:** "highly detailed", "4K", "cinematic", "professional photography"

## Limitations

- One image at a time (sequential generation)
- ~15-30 seconds per image (DALL-E generation time)
- Restarts ChatGPT for each image (ensures clean state)
- Windows only (requires ChatGPT desktop UWP app)
- Requires active ChatGPT account (free tier works)

## Troubleshooting

| Issue | Fix |
|-------|-----|
| "Cannot find ChatGPT window" | Install ChatGPT from Microsoft Store, log in |
| "Timeout waiting for image" | Increase `-WaitSeconds`, check internet connection |
| Image not generated | ChatGPT may have content policy restrictions on the prompt |
| Wrong image extracted | Clear Chromium cache before running, or increase wait time |

## License

MIT
