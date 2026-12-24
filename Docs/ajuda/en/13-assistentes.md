# Assistants: LaLa and Claude

Keywords: assistant, AI, artificial intelligence, Jarvis, LaLa, OpenJarvis, Claude, API key, library, RAG, ask, generate code, MCP, agents, local API, Ollama, local model, form from description, generate form, design with AI.

The assistant panel is on the right (View ▸ Show the assistant, or **Ctrl+Shift+A**), with two engines in
tabs. Options in Tools ▸ **Assistant…**

## LaLa (the default: local and free)

LaLa (a modified OpenJarvis) runs **on your PC**, with a local model (Ollama). Nothing leaves the computer.

- **Install**: in the DartRAD setup, choose "Everything" (LaLa component). It goes to `C:\VBC SoftSuite\LaLa`, next
  to DartRAD, with the libraries and the indexes already built. At the end, **Set up LaLa** creates the Python
  environment and downloads the models, asking before each step. For the models, Ollama must be installed and open;
  if it is not, open it and run "Configurar o LaLa" (set up LaLa) again from the Start menu.
- **Ollama**: the panel and New form from description talk directly to Ollama on this PC
  (`127.0.0.1:11434`), with no window to keep open. The panel shows the Ollama status and models; if Ollama does
  not answer, it says so: open Ollama and press "Try again".
- **How it answers**: before each question it searches the **library** (DartRAD manual, component
  reference, Flutter and Dart documentation) and sends the local model the DartRAD instructions, the project
  summary, the code of the open form, the selected component and the excerpts it found. The answer comes with
  code and the "copy" and "insert into code" buttons.
- LaLa **does not change the project by itself**: it suggests, and you insert. (For automatic changes, use Claude.)
- **Forms**: in the panel, LaLa only chats. If you ask it for a form, "Create a form from this description"
  appears, which opens File ▸ New form from description with your text already filled in.

LaLa in the IDE is only the chat in the panel, the libraries and the forms. The full LaLa, with voice, installs separately. See
the [LaLa page](https://lala.vbcsoftsuite.com/). The same link is in Tools ▸ Assistant… ▸ LaLa.

### The library

Libraries active by default:

- **DartRAD IDE**: this manual, the reference of every component and the commented runtime.
- **Flutter and Dart**: the official Flutter and Dart documentation, the official samples (`flutter/samples`) and
  the READMEs of the official packages.

**Update the indexes…** reindexes only what changed. Keyword search works right away; search by
meaning (vectors) uses Ollama's embeddings model.

### Questions that work well

- "How do I make a login screen with email validation?"
- "Write the OnClick of btnGuardar to save edit1 into a list."
- "Why does this error appear? (paste the message)"
- "What is the difference between TFlowPanel and TGridPanel?"
- "How do I pass data to another form?"

Tip: select the component you are talking about before asking; LaLa uses it to search better.

## Claude (Anthropic API, with your credits)

Claude sees the open project and **can change it**: design forms, write event handlers,
fix build errors (it runs `flutter analyze` by itself) and explain code.

- **Key**: Tools ▸ Assistant… ▸ Claude ▸ paste the key from console.anthropic.com. It is stored encrypted with
  Windows data protection in `%APPDATA%\DartRAD\assistente.json`. If the `ANTHROPIC_API_KEY` variable
  exists, it uses that one.
- **Model**: Claude Opus 5.5 by default; Sonnet 5.5 and Haiku 5.5 are cheaper. The panel shows the estimated
  cost of the last answer and of the session.
- **Undo**: each change made by Claude can be undone with Ctrl+Z, or all at once with "Revert the changes of
  this answer". In the options you can leave it to only read and suggest.
- Claude can also search LaLa's library (`pesquisar_biblioteca`) to confirm an API.

## Other providers (ChatGPT, DeepSeek, Gemini, Mistral, Groq, OpenRouter, Ollama…)

In **Tools ▸ Assistant… ▸ Provider** you choose who answers: LaLa, Claude or a service compatible with the
OpenAI API. Only one is active at a time.

- **Add provider**: choose the service (Gemini is marked "(beta)"), the model and the key. The base URL comes
  from the service's documentation; only in "Other" do you type it (for example `http://localhost:11434/v1`
  for Ollama or LM Studio on this PC). Only https is accepted, or http on this PC.
- **The key** is write-only: it is encrypted for this Windows account and is never shown again. To change it,
  type another; left empty, the current one stays.
- **Test the connection** tells you whether the service answered and whether tools work, and brings the list
  of models, from which you can pick the model. In the editor, the test uses the key you typed without saving
  it: only **Save** stores it. If the service is outside this PC, DartRAD asks before testing, and the "Yes"
  also counts for Save, as long as the base URL does not change.
- **Use tools**: off, the assistant only answers in text (like LaLa) and does not change the project. The
  screen and the panel say so when the active provider has no tools.
- **The code leaves the PC**: with any provider other than LaLa (or a server on this PC), the code and the
  descriptions you send go to that service. The warning is always visible, and the first time you activate a
  provider (and again if you change the base URL) DartRAD asks first.
- In the assistant panel, the tab of the active provider shows its name.

## New form from description

**File ▸ New form from description…** designs a whole form from what you
write, for example: *event sign-up screen with name, email, phone, number of people, a
"I need transport" switch and a Sign up button that checks the email*.

1. Choose the form name and write the description. It uses the provider chosen in the assistant:
   LaLa (on your computer, free) or Claude.
2. **Generate**: the model answers with the design in JSON (you see the text arriving). DartRAD reads it with
   the same rules as the inspector: types, properties and values that do not exist are left out, repeated
   or invalid names are replaced, and the code of an event that does not compile is left empty (with the
   suggested code in Messages, for you to fix).
3. You see the summary (the components, the events and the warnings). **Generate again** if you do not like
   it; **Create form** adds it to the project, open in the designer, unsaved.

Without a container that fills the screen, the components go into a TScrollBox (in a column), which adapts to
the phone and to the computer. Short, concrete descriptions give better results with LaLa: say the
fields, the buttons and what each button does.

With a local model (Ollama), the form request turns the model's "thinking" off and, before generating, DartRAD asks
the server which context it uses. If the request plus the answer do not fit (for example, with 4096 tokens), a yellow
warning appears and it generates anyway: the server may drop the start of the request and the answer may come out
without the catalog. To fix it, raise `num_ctx` in Ollama (for example, 32768) or use a model with a larger context.

## Connecting other agents

- **Outward**: Tools ▸ Assistant… ▸ External agents (another Claude, or a JSON webhook that receives
  `{"pergunta": "..."}` and answers `{"resposta": "..."}`).
- **Inward**: **Local API** tab: a server on `127.0.0.1` only, protected by a token, with **MCP** at
  `/mcp` (Claude Code, Claude Desktop…) and **REST** (`GET /api/estado`, `POST /api/assistente`,
  `POST /api/ferramentas/<nome>`). For Claude Code:
  `claude mcp add --transport http dartrad http://127.0.0.1:47800/mcp --header "Authorization: Bearer <token>"`
  (the dialog copies the command with the token).

## The assistant in the Store version

The Microsoft Store version does not include LaLa or its scripts (voice, e-mail, PC control, browser, web search… are
features of the full LaLa, installed separately). The assistant panel works with the providers you choose and with the
IDE's own tools (forms, code, run). With an outside provider, the code leaves your PC, as described in "Other
providers".
