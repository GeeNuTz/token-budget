# Credits & Acknowledgments

| Project | Author | Used for | Link |
|---|---|---|---|
| **KDE Plasma 6 / Qt** | KDE Community | widget runtime, panel and popup APIs, configuration UI | [kde.org](https://kde.org/plasma-desktop/) |
| **DeepSeek Harness (DSH)** | DeepSeek | the session logs this widget reads (zstd JSONL) | [deepseek.com](https://www.deepseek.com/) |
| **DeepSeek platform pricing** | DeepSeek | reference for per-model prices and the balance endpoint | [pricing](https://platform.deepseek.com/pricing) |
| **zstd** | Meta / zstd contributors | decompression of session logs | [facebook/zstd](https://github.com/facebook/zstd) |

Thanks to the Plasma developers for an API that survives version bumps, and to DSH for keeping sessions as plain
(zstd-compressed) files instead of an opaque database.
