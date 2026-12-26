# MeetingAI

Assistant that turns a meeting (audio file or transcript) into a **summary**, the **decisions**, the
**tasks with their owners (responsables)** and formal **minutes**.
ENSI · Développement Mobile · project 4 "MeetingAI" (Flutter, Whisper, LLM, FastAPI).

```
meetingai-repo/
├── app/       Flutter app (Android)
└── backend/   FastAPI server (transcription + LLM analysis)
```

## 1. Run it

**Backend** (mock mode works with no key and no model):
```bash
cd backend
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
uvicorn main:app --host 0.0.0.0 --port 8000
# check: http://127.0.0.1:8000/health
```

Real AI (free, Groq is OpenAI-compatible). **Put the key only in the terminal, never in a file:**
```bash
export LLM_PROVIDER=openai
export LLM_BASE_URL=https://api.groq.com/openai/v1
export LLM_API_KEY=<your key>
export LLM_MODEL=openai/gpt-oss-20b
export WHISPER_MODE=openai
export WHISPER_MODEL=whisper-large-v3-turbo
uvicorn main:app --host 0.0.0.0 --port 8000
```

**App** (phone in USB debugging):
```bash
cd app
flutter pub get          # new package: path_provider
adb reverse tcp:8000 tcp:8000   # again each time the USB cable is reconnected
flutter run
```
In *Settings* use `http://127.0.0.1:8000` (USB phone), `http://10.0.2.2:8000` (emulator) or
`http://<PC IP>:8000` (Wi-Fi). The **Test connection** button checks it.
Release APK: `flutter build apk --release` -> `build/app/outputs/flutter-apk/app-release.apk`.

Tests: `cd app && flutter test` (model tests: grouping by owner, SQLite mapping).

## 2.Functional and non-functional requirements

### Functional requirements

| # | Requirement |
|---|---|
| F1 | The user can import an audio file (mp3, wav, m4a, ogg) or a `.txt` file, paste a transcript, or share text from another app into MeetingAI. |
| F2 | The app transcribes an audio file into text (Whisper), and the user can edit the text before analysing it. |
| F3 | The app generates a summary of the meeting. |
| F4 | The app extracts the decisions that were made. |
| F5 | The app identifies the tasks, the person responsible for each one (owner) and the due date when it is mentioned. |
| F6 | The app shows the tasks grouped by owner, with the progress of each person. |
| F7 | The app generates the minutes of the meeting. |
| F8 | The user can mark a task as done. |
| F9 | The user can share a meeting, share one person's tasks, copy the minutes, or save them as a file. |
| F10 | Every analysed meeting is saved on the phone. The user can list, search, rename, pin and delete meetings (with undo). |
| F11 | The user can choose the server address, the language (English, French, Arabic) and the theme (light, dark, system), and test the connection to the server. |

### Non-functional requirements

| Category | Requirement |
|---|---|
| Usability | Simple flow in three steps (add, analyse, read). Progress indicator while analysing. Clear error messages when the server cannot be reached or the file cannot be read. |
| Internationalisation | The interface and the AI answers are available in English, French and Arabic (right-to-left layout). |
| Performance | Local data (history, search, task checkboxes) is read from SQLite and is instant. Analysis time depends on the network and the AI provider; requests time out after 2 minutes (analysis) and 5 minutes (audio). |
| Availability | The history can be read without a connection. Transcription and analysis need the backend to be reachable. |
| Reliability | An unfinished draft is kept when the app goes to the background. Database upgrades keep existing meetings (SQLite `onUpgrade`). |
| Security and privacy | API keys are never stored in the app or in the repository; they are environment variables of the backend only. Meetings are stored locally on the phone. The transcript is sent to the backend and to the AI provider chosen by the user. The server connection uses plain HTTP in development; HTTPS is recommended for a real deployment. |
| Portability | The backend is provider-independent (mock, any OpenAI-compatible API such as Groq, or Anthropic; Whisper through the API or locally). The app is built with Flutter for Android. |
| Maintainability | Code split by role (`api`, `db`, `settings`, `models`, `screens`), a model test suite, and a README with the run instructions. |
