from pathlib import Path
from pydantic import field_validator
from pydantic_settings import BaseSettings

_PROJECT_ROOT = Path(__file__).resolve().parents[1]


class Settings(BaseSettings):
    LLM_MODE: str = "ollama"
    OLLAMA_BASE_URL: str = "http://localhost:11434"
    OLLAMA_URL: str | None = None
    OLLAMA_MODEL: str = "gemma4:e2b"
    OLLAMA_EMBED_MODEL: str = "nomic-embed-text"
    OLLAMA_NUM_CTX: int = 8192
    OLLAMA_KEEP_ALIVE: str = "30m"
    LLM_FALLBACK_TO_MOCK: bool = True

    @field_validator("OLLAMA_NUM_CTX")
    @classmethod
    def _validate_num_ctx(cls, value: int) -> int:
        if not 2048 <= value <= 65536:
            raise ValueError("OLLAMA_NUM_CTX must be between 2048 and 65536")
        return value

    @field_validator("OLLAMA_BASE_URL")
    @classmethod
    def _normalize_base_url(cls, value: str) -> str:
        cleaned = value.strip().rstrip("/")
        if not cleaned:
            raise ValueError("OLLAMA_BASE_URL must not be empty")
        return cleaned

    @property
    def ollama_base_url(self) -> str:
        return (self.OLLAMA_URL or self.OLLAMA_BASE_URL).rstrip("/")
    GEMINI_API_KEY: str | None = None
    GEMINI_MODEL: str = "gemini-2.5-flash"
    CONTYER_DLL_PATH: str = "./engines/contyer_3d/Contyer.CLI.dll"
    MAX_CONCURRENT_RENDERS: int = 2
    MANIMATER_PYTHON: str = "./engines/math_2d/manimater/.venv/Scripts/python.exe"
    MANIMATER_DIR: str = "./engines/math_2d/manimater"
    RENDER_TIMEOUT_SEC: int = 180
    MAX_JOBS: int = 200

    model_config = {"env_file": ".env", "env_file_encoding": "utf-8"}

    @property
    def contyer_dll_resolved(self) -> str:
        p = Path(self.CONTYER_DLL_PATH)
        if not p.is_absolute():
            p = _PROJECT_ROOT / p
        return str(p)

    @property
    def manimater_python_resolved(self) -> str:
        p = Path(self.MANIMATER_PYTHON)
        if not p.is_absolute():
            p = _PROJECT_ROOT / p
        return str(p)

    @property
    def manimater_dir_resolved(self) -> str:
        p = Path(self.MANIMATER_DIR)
        if not p.is_absolute():
            p = _PROJECT_ROOT / p
        return str(p)


settings = Settings()
