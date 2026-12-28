import os, getpass, uvicorn
if __name__ == "__main__":
    if not os.getenv("GEMINI_API_KEY"):
        key = getpass.getpass("Gemini API key (hidden, Enter for local mode): ").strip()
        if key:
            os.environ["GEMINI_API_KEY"] = key
    uvicorn.run("main:app",host="127.0.0.1",port=8000)
