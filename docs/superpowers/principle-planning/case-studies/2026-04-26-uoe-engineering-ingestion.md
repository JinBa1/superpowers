# UOE Engineering Ingestion Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add University of Edinburgh engineering papers as a new private collection `uoe-mece10017`, with a UOE-specific MinerU content-list parser, a parser-selection CLI flag, a metadata schema, and an Edinburgh community/email-domain Alembic seed.

**Architecture:** Fork the Cambridge content-list parser to handle UOE conventions (multi-question per file, `a)` parts, `(N)` marks, cover/header stripping). Add a parser registry to `run_pipeline` and an explicit `--parser` flag to `index_chunks_postgres.py`. Reuse loose `Chunk` columns (`tripos_part`, `topic`) instead of changing schema. Add an Alembic migration to seed the Edinburgh community + `ed.ac.uk` email-domain. Tests/fixtures are deferred per user; verification is a manual smoke run on the local UOE MinerU output.

**Tech Stack:** Python 3.12, dataclasses, argparse, SQLAlchemy + Alembic, Postgres, MinerU content-list JSON.

**Spec:** `docs/superpowers/specs/2026-04-26-uoe-engineering-ingestion-design.md`

---

## File Structure

**New files:**

- `src/chunking/uoe_content_list_parser.py` — UOE parser (forked from Cambridge), single class `UOEContentListParser` with public method `parse_with_segments`.
- `config/collections/uoe-mece10017.metadata-schema.json` — collection metadata schema.
- `src/db/alembic/versions/20260426_0010_edinburgh_community_seed.py` — seed Edinburgh community + email-domain rows.

**Modified files:**

- `src/chunking/pipeline.py` — add `PARSER_REGISTRY` and `parser` argument to `run_pipeline`.
- `scripts/index_chunks_postgres.py` — add `--parser` CLI flag, plumb through to `index_collection_postgres` and `run_pipeline`.
- `scripts/convert_papers.py` — insert repo root into `sys.path` so the script runs without `PYTHONPATH=.`.

**Untouched:** `src/api/`, `src/access/`, `frontend/`, `src/rendering/`, Cambridge parser, Cambridge fixture data.

---

## Task 1: Fix `convert_papers.py` import path

Standalone fix called out in the session handoff. Insert repo root into `sys.path` so `python scripts/convert_papers.py ...` works without `PYTHONPATH=.`.

**Files:**
- Modify: `scripts/convert_papers.py` (top of file, before any `from src...` imports)

- [ ] **Step 1: Read the current top of `scripts/convert_papers.py`**

Confirm the current import order: docstring → `from __future__ import annotations` → `import argparse, logging, subprocess, sys, tempfile` → `from pathlib import Path` → `from src.storage import (...)`.

- [ ] **Step 2: Insert the repo-root sys.path injection**

Edit `scripts/convert_papers.py`. Immediately after `from pathlib import Path` and BEFORE the first `from src...` import, add:

```python
sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
```

The block should now look like:

```python
import argparse
import logging
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from src.storage import (
    build_object_storage,
    discover_converted_paper_artifacts,
    load_object_storage_settings,
    upload_converted_paper_artifacts,
)
```

- [ ] **Step 3: Verify it runs without `PYTHONPATH=.`**

Run:
```bash
python scripts/convert_papers.py --help
```
Expected: argparse help text printed, no `ModuleNotFoundError: No module named 'src'`.

- [ ] **Step 4: Commit**

```bash
git add scripts/convert_papers.py
git commit -m "fix(scripts): inject repo root into sys.path in convert_papers"
```

---

## Task 2: Scaffold UOEContentListParser (fork of Cambridge)

Create the new parser file as a verbatim fork of `src/chunking/cambridge_content_list_parser.py`, then rename the class. This locks in the fork point so subsequent edits are isolated diffs.

**Files:**
- Create: `src/chunking/uoe_content_list_parser.py`

- [ ] **Step 1: Copy the Cambridge parser file**

Run:
```bash
cp src/chunking/cambridge_content_list_parser.py src/chunking/uoe_content_list_parser.py
```

- [ ] **Step 2: Rename the class to `UOEContentListParser`**

In `src/chunking/uoe_content_list_parser.py`, change the class declaration:

```python
class CambridgeContentListParser:
```
to:
```python
class UOEContentListParser:
```

Update any internal references to the class name (e.g. in docstrings or `__repr__`) to match. Do not touch helper functions like `_insert_label_prefix` or dataclasses like `LogicalSegment` — they are imported by the pipeline and must keep their original names.

- [ ] **Step 3: Verify the file is importable**

Run:
```bash
python -c "from src.chunking.uoe_content_list_parser import UOEContentListParser; print(UOEContentListParser)"
```
Expected: prints `<class 'src.chunking.uoe_content_list_parser.UOEContentListParser'>`. No import errors.

- [ ] **Step 4: Commit**

```bash
git add src/chunking/uoe_content_list_parser.py
git commit -m "feat(chunking): scaffold UOEContentListParser as fork of Cambridge"
```

---

## Task 3: UOE parser — cover-page metadata extraction and skip

Replace whatever cover-page handling the Cambridge parser does with UOE-specific extraction (course code, course title, year) and skip cover content blocks until the first `Question 1` marker.

**Files:**
- Modify: `src/chunking/uoe_content_list_parser.py`

- [ ] **Step 1: Read the existing parse entry point**

Open `src/chunking/uoe_content_list_parser.py`. Identify the public method `parse_with_segments` and the helper(s) that walk the content list. Note where the Cambridge parser currently expects the first text block to be a paper header (e.g. matches a Tripos paper-line regex).

- [ ] **Step 2: Add UOE cover-extraction constants near the top of the class**

Add module-level (or class-level) regex constants:

```python
import re

UOE_COURSE_CODE_RE = re.compile(r"\b([A-Z]{3,4}\d{5})\b")
UOE_YEAR_RE = re.compile(r"\b(20\d{2})\b")
UOE_QUESTION_MARKER_RE = re.compile(r"^\s*Question\s+(\d+)\s*$")
UOE_COVER_BOILERPLATE_TOKENS = (
    "Date",
    "Time",
    "Duration",
    "Instructions",
    "Special Instructions",
    "Special Items Permitted",
    "Calculator",
    "Convener",
    "External Examiner",
)
```

- [ ] **Step 3: Implement `_extract_cover_metadata`**

Inside `UOEContentListParser`, add:

```python
def _extract_cover_metadata(
    self, content_blocks: list[dict]
) -> tuple[dict[str, str | int | None], int]:
    """
    Walk content_blocks from index 0 until the first 'Question 1' marker.
    Return (metadata_dict, first_question_index) where metadata_dict has
    keys 'course_code', 'course_title', 'year' (each str|int|None) and
    first_question_index is the index of the 'Question 1' block.
    If no 'Question 1' marker is found, first_question_index = len(content_blocks).
    """
    course_code: str | None = None
    course_title: str | None = None
    year: int | None = None
    first_q_idx = len(content_blocks)

    for idx, block in enumerate(content_blocks):
        text = (block.get("text") or "").strip()
        if not text:
            continue
        if UOE_QUESTION_MARKER_RE.match(text) and text.endswith("1"):
            first_q_idx = idx
            break
        if course_code is None:
            m = UOE_COURSE_CODE_RE.search(text)
            if m:
                course_code = m.group(1)
        if year is None:
            m = UOE_YEAR_RE.search(text)
            if m:
                year = int(m.group(1))
        if (
            course_title is None
            and course_code is not None
            and text != course_code
            and not any(tok.lower() in text.lower() for tok in UOE_COVER_BOILERPLATE_TOKENS)
            and len(text) <= 160
            and text != str(year)
        ):
            course_title = text

    return (
        {"course_code": course_code, "course_title": course_title, "year": year},
        first_q_idx,
    )
```

- [ ] **Step 4: Wire `_extract_cover_metadata` into the parse entry point**

In the body of `parse_with_segments` (or the helper it delegates to), before the question-splitting loop, replace the Cambridge-style header-line parsing with:

```python
content_blocks = ...  # however the file is loaded today
cover_meta, first_q_idx = self._extract_cover_metadata(content_blocks)
post_cover_blocks = content_blocks[first_q_idx:]
```

Then pass `cover_meta` and `post_cover_blocks` to whatever splitting logic follows. Remove or short-circuit the Cambridge-specific `header_parse_failed` / `question_line_parse_failed` warnings — UOE does not have a Cambridge-style paper header line.

- [ ] **Step 5: Manually verify on one UOE content list**

Run:
```bash
PYTHONPATH=. python - <<'PY'
import json
from src.chunking.uoe_content_list_parser import UOEContentListParser
parser = UOEContentListParser()
path = "data/uoe_mineru_output/engineering/2019937_MECE10017/hybrid_auto/2019937_MECE10017_content_list.json"
with open(path) as f:
    blocks = json.load(f)
meta, idx = parser._extract_cover_metadata(blocks)
print("metadata", meta)
print("first_question_index", idx)
print("first post-cover block text:", (blocks[idx].get("text") or "").strip()[:80])
PY
```

Expected:
- `metadata` dict has `course_code='MECE10017'`, `course_title` is a non-empty string referencing surgical tools / medical devices, `year` is a 4-digit int (2019).
- `first_question_index` > 0.
- The block at `first_question_index` starts with `Question 1`.

- [ ] **Step 6: Commit**

```bash
git add src/chunking/uoe_content_list_parser.py
git commit -m "feat(chunking): extract UOE cover metadata and skip cover blocks"
```

---

## Task 4: UOE parser — header/footer stripping

Detect lines that repeat across pages (running headers/footers) and remove them before question splitting.

**Files:**
- Modify: `src/chunking/uoe_content_list_parser.py`

- [ ] **Step 1: Add `_strip_repeating_headers_footers`**

Inside `UOEContentListParser`:

```python
def _strip_repeating_headers_footers(
    self,
    content_blocks: list[dict],
    min_pages: int = 3,
    max_line_length: int = 120,
) -> list[dict]:
    """
    Remove text blocks whose normalized text repeats on >= min_pages
    distinct pages and whose length is <= max_line_length. These are
    almost always page running headers/footers (course code + title +
    month/year), not legitimate content.
    """
    pages_by_text: dict[str, set[int]] = {}
    for block in content_blocks:
        text = (block.get("text") or "").strip()
        if not text or len(text) > max_line_length:
            continue
        page = block.get("page_idx")
        if page is None:
            continue
        pages_by_text.setdefault(text, set()).add(page)

    repeating = {
        text for text, pages in pages_by_text.items() if len(pages) >= min_pages
    }

    return [
        block
        for block in content_blocks
        if (block.get("text") or "").strip() not in repeating
        or len((block.get("text") or "").strip()) > max_line_length
    ]
```

- [ ] **Step 2: Call it from the parse entry point**

In `parse_with_segments`, apply header/footer stripping AFTER loading `content_blocks` and BEFORE `_extract_cover_metadata`:

```python
content_blocks = self._strip_repeating_headers_footers(content_blocks)
cover_meta, first_q_idx = self._extract_cover_metadata(content_blocks)
```

- [ ] **Step 3: Manually verify**

Run:
```bash
PYTHONPATH=. python - <<'PY'
import json
from src.chunking.uoe_content_list_parser import UOEContentListParser
parser = UOEContentListParser()
path = "data/uoe_mineru_output/engineering/2019937_MECE10017/hybrid_auto/2019937_MECE10017_content_list.json"
with open(path) as f:
    blocks = json.load(f)
print("before:", len(blocks))
stripped = parser._strip_repeating_headers_footers(blocks)
print("after:", len(stripped))
PY
```

Expected: `after` count is strictly less than `before` (some running headers should be detected). If `after == before`, the heuristic may need tuning — note in warnings but proceed.

- [ ] **Step 4: Commit**

```bash
git add src/chunking/uoe_content_list_parser.py
git commit -m "feat(chunking): strip repeating headers/footers in UOE parser"
```

---

## Task 5: UOE parser — question splitting

Replace the Cambridge single-question-per-file logic with multi-question splitting based on the `Question N` marker.

**Files:**
- Modify: `src/chunking/uoe_content_list_parser.py`

- [ ] **Step 1: Add `_split_questions`**

Inside `UOEContentListParser`:

```python
def _split_questions(
    self, post_cover_blocks: list[dict]
) -> list[tuple[int, list[dict]]]:
    """
    Walk post-cover blocks. Each 'Question N' marker starts a new question.
    Return a list of (question_number, body_blocks) tuples.
    body_blocks excludes the marker itself.
    """
    questions: list[tuple[int, list[dict]]] = []
    current_qn: int | None = None
    current_body: list[dict] = []

    for block in post_cover_blocks:
        text = (block.get("text") or "").strip()
        m = UOE_QUESTION_MARKER_RE.match(text)
        if m:
            if current_qn is not None:
                questions.append((current_qn, current_body))
            current_qn = int(m.group(1))
            current_body = []
            continue
        if current_qn is not None:
            current_body.append(block)

    if current_qn is not None:
        questions.append((current_qn, current_body))

    return questions
```

- [ ] **Step 2: Replace the Cambridge top-level parse loop**

Wherever the Cambridge parser builds a single `ParsedQuestion` from the whole file, replace that with a loop over `_split_questions`:

```python
cover_meta, first_q_idx = self._extract_cover_metadata(content_blocks)
post_cover_blocks = content_blocks[first_q_idx:]
question_chunks = self._split_questions(post_cover_blocks)

parsed_questions: list[ParsedQuestion] = []
all_segments: list[list[LogicalSegment]] = []
for qn, body in question_chunks:
    pq, segments = self._build_parsed_question(qn, body, cover_meta)
    parsed_questions.append(pq)
    all_segments.append(segments)

return parsed_questions, all_segments
```

- [ ] **Step 3: Stub `_build_parsed_question`**

Add a stub method that takes one question's body and returns `(ParsedQuestion, list[LogicalSegment])`. For now, it should produce a single `ParsedQuestion` with `question_number=qn`, `preamble=""`, no `sub_questions`, and `warnings=[]`. Sub-question parsing (Task 6) will fill it in. Use the Cambridge parser's existing block-to-render-block plumbing for rendering — copy/keep whatever helper it uses to convert MinerU blocks into `RenderBlock` dicts and `LogicalSegment` instances.

```python
def _build_parsed_question(
    self,
    question_number: int,
    body_blocks: list[dict],
    cover_meta: dict,
) -> tuple[ParsedQuestion, list[LogicalSegment]]:
    # Reuse Cambridge block->segment helpers as-is; only top-level
    # structuring differs between Cambridge and UOE.
    segments = self._blocks_to_segments(body_blocks)  # existing helper
    preamble = ""  # filled later in sub-question task
    pq = ParsedQuestion(
        question_number=question_number,
        preamble=preamble,
        sub_questions=[],
        topic=None,
        author=None,
        tripos_part=None,
        year=None,
        paper=None,
        total_marks=None,
        has_code=False,
        has_figure=False,
        has_table=False,
        media_blocks=[],
        warnings=[],
    )
    return pq, segments
```

If `_blocks_to_segments` is named differently in the Cambridge fork, use the actual helper — do not invent one.

- [ ] **Step 4: Manually verify question count**

Run:
```bash
PYTHONPATH=. python - <<'PY'
from src.chunking.uoe_content_list_parser import UOEContentListParser
parser = UOEContentListParser()
path = "data/uoe_mineru_output/engineering/2019937_MECE10017/hybrid_auto/2019937_MECE10017_content_list.json"
parsed_questions, _ = parser.parse_with_segments(path)
print("questions found:", len(parsed_questions))
print("question numbers:", [pq.question_number for pq in parsed_questions])
PY
```

Expected: `questions found: 3`, `question numbers: [1, 2, 3]`. If a different count appears, inspect the content list for unexpected `Question N` lines.

- [ ] **Step 5: Commit**

```bash
git add src/chunking/uoe_content_list_parser.py
git commit -m "feat(chunking): split UOE content list into per-Question N parsed entries"
```

---

## Task 6: UOE parser — sub-question splitting, marks, metadata propagation

Inside each question body, split top-level parts (`a)`, `b)`, `c)`), parse marks `(N)`, and attach cover metadata + filename-derived `paper` ID to every `ParsedQuestion`.

**Files:**
- Modify: `src/chunking/uoe_content_list_parser.py`

- [ ] **Step 1: Add UOE part and marks regex constants**

Near the existing UOE regex constants:

```python
UOE_PART_RE = re.compile(r"^\s*([a-z])\)\s*(.*)", re.DOTALL)
UOE_MARKS_TRAILING_RE = re.compile(r"\((\d+)\)\s*$")
UOE_FILENAME_PAPER_RE = re.compile(r"^(\d+)_")
```

- [ ] **Step 2: Implement `_split_subparts`**

```python
def _split_subparts(
    self, body_blocks: list[dict]
) -> tuple[str, list[SubQuestion]]:
    """
    Split a question body into preamble (text before the first 'a)' marker)
    and a list of SubQuestion entries keyed by single-letter labels.
    Nested (i)/(ii) markers stay inline inside parent sub-question text.
    """
    preamble_parts: list[str] = []
    subs: list[tuple[str, list[str]]] = []  # (label, accumulated text parts)
    current_label: str | None = None

    for block in body_blocks:
        text = (block.get("text") or "").rstrip()
        if not text:
            continue
        m = UOE_PART_RE.match(text)
        if m:
            current_label = m.group(1)
            subs.append((current_label, [m.group(2).strip()]))
            continue
        if current_label is None:
            preamble_parts.append(text)
        else:
            subs[-1][1].append(text)

    sub_questions: list[SubQuestion] = []
    for label, parts in subs:
        joined = "\n\n".join(p for p in parts if p).strip()
        marks: int | None = None
        m = UOE_MARKS_TRAILING_RE.search(joined)
        if m:
            marks = int(m.group(1))
            joined = UOE_MARKS_TRAILING_RE.sub("", joined).rstrip()
        sub_questions.append(SubQuestion(label=label, text=joined, marks=marks))

    preamble = "\n\n".join(p for p in preamble_parts if p).strip()
    return preamble, sub_questions
```

`SubQuestion` is already imported via the Cambridge fork; do not redefine it.

- [ ] **Step 3: Plumb sub-question splitting and metadata into `_build_parsed_question`**

Replace the stub from Task 5 with:

```python
def _build_parsed_question(
    self,
    question_number: int,
    body_blocks: list[dict],
    cover_meta: dict,
    paper_id: int | None,
) -> tuple[ParsedQuestion, list[LogicalSegment]]:
    segments = self._blocks_to_segments(body_blocks)
    preamble, sub_questions = self._split_subparts(body_blocks)

    total_marks: int | None = None
    if sub_questions and all(sq.marks is not None for sq in sub_questions):
        total_marks = sum(sq.marks for sq in sub_questions)  # type: ignore[misc]

    warnings: list[str] = []
    if cover_meta.get("course_code") is None:
        warnings.append("uoe_course_code_missing")
    if cover_meta.get("course_title") is None:
        warnings.append("uoe_course_title_missing")
    if cover_meta.get("year") is None:
        warnings.append("uoe_year_missing")

    pq = ParsedQuestion(
        question_number=question_number,
        preamble=preamble,
        sub_questions=sub_questions,
        topic=cover_meta.get("course_title"),
        author=None,
        tripos_part=cover_meta.get("course_code"),
        year=cover_meta.get("year"),
        paper=paper_id,
        total_marks=total_marks,
        has_code=False,
        has_figure=any(s.kind == "figure" for s in segments) if hasattr(LogicalSegment, "kind") else False,
        has_table=any(s.kind == "table" for s in segments) if hasattr(LogicalSegment, "kind") else False,
        media_blocks=[],
        warnings=warnings,
    )
    return pq, segments
```

If the Cambridge parser already populates `media_blocks`, `has_figure`, `has_table`, etc. via existing helpers, reuse those helpers verbatim instead of reinventing.

- [ ] **Step 4: Pass `paper_id` from filename**

In `parse_with_segments`, derive `paper_id` from the input file path before the per-question loop:

```python
from pathlib import Path

stem = Path(content_list_path).stem.replace("_content_list", "")
paper_id_match = UOE_FILENAME_PAPER_RE.match(stem)
paper_id = int(paper_id_match.group(1)) if paper_id_match else None
```

Pass `paper_id` to each `_build_parsed_question` call.

- [ ] **Step 5: Manually verify on one UOE file**

Run:
```bash
PYTHONPATH=. python - <<'PY'
from src.chunking.uoe_content_list_parser import UOEContentListParser
parser = UOEContentListParser()
path = "data/uoe_mineru_output/engineering/2019937_MECE10017/hybrid_auto/2019937_MECE10017_content_list.json"
parsed_questions, _ = parser.parse_with_segments(path)
for pq in parsed_questions:
    print(
        "Q", pq.question_number,
        "| course_code", pq.tripos_part,
        "| title", (pq.topic or "")[:40],
        "| year", pq.year,
        "| paper", pq.paper,
        "| subs", [(sq.label, sq.marks) for sq in pq.sub_questions],
        "| warnings", pq.warnings,
    )
PY
```

Expected:
- 3 entries Q1, Q2, Q3.
- `course_code` = `MECE10017` on all.
- `year` = 2019.
- `paper` = 2019937.
- `subs` is a non-empty list of `(letter, marks_or_None)` tuples — at minimum `('a', ...), ('b', ...), ('c', ...)` for Q1.
- No `uoe_course_code_missing` warnings.

- [ ] **Step 6: Commit**

```bash
git add src/chunking/uoe_content_list_parser.py
git commit -m "feat(chunking): split UOE sub-questions, parse marks, propagate cover metadata"
```

---

## Task 7: Pipeline parser registry

Wire `UOEContentListParser` into `run_pipeline` via a registry keyed by `--parser`.

**Files:**
- Modify: `src/chunking/pipeline.py`

- [ ] **Step 1: Add the import and registry**

At the top of `src/chunking/pipeline.py`, after the existing Cambridge import block, add:

```python
from src.chunking.uoe_content_list_parser import UOEContentListParser

PARSER_REGISTRY = {
    "cambridge": CambridgeContentListParser,
    "uoe": UOEContentListParser,
}
```

- [ ] **Step 2: Add `parser` argument to `run_pipeline`**

Change the `run_pipeline` signature:

```python
def run_pipeline(
    mineru_output_dir: str,
    metadata_path: str | None = None,
    university: str = "cam",
    parser: str = "cambridge",
) -> list[Chunk]:
```

Replace the hardcoded:
```python
parser = CambridgeContentListParser()
```
with:
```python
if parser not in PARSER_REGISTRY:
    raise ValueError(
        f"Unknown parser {parser!r}; expected one of {sorted(PARSER_REGISTRY)}"
    )
parser_instance = PARSER_REGISTRY[parser]()
```

Then update the parse call site:
```python
parsed_questions, question_segments = parser_instance.parse_with_segments(
    str(cl_path)
)
```

Note: the local variable `parser` was previously used as both the argument name and the parser instance. Rename one of them to avoid shadowing — use `parser` for the string arg and `parser_instance` for the constructed instance.

- [ ] **Step 3: Verify Cambridge regression with default args**

Run:
```bash
PYTHONPATH=. python - <<'PY'
from src.chunking.pipeline import run_pipeline
chunks = run_pipeline("tests/data/cambridge_fixtures") if __import__("os").path.isdir("tests/data/cambridge_fixtures") else []
print("Cambridge default parser still callable; chunk count:", len(chunks))
PY
```

If no Cambridge fixture exists locally, skip this and rely on the explicit unit-level smoke in Task 11. The point of this step is to confirm `run_pipeline()` with no `parser` arg still constructs a `CambridgeContentListParser` without raising.

- [ ] **Step 4: Verify UOE parser dispatch**

Run:
```bash
PYTHONPATH=. python - <<'PY'
from src.chunking.pipeline import run_pipeline
chunks = run_pipeline(
    "data/uoe_mineru_output/engineering",
    None,
    university="uoe",
    parser="uoe",
)
print("UOE chunks:", len(chunks))
levels = {}
for c in chunks:
    levels[c.chunk_level] = levels.get(c.chunk_level, 0) + 1
print("by level:", levels)
PY
```

Expected: total chunks > 7 (was 7 with Cambridge parser), `levels` shows both `question` and `sub_question` entries. `question` count should be ~21 (7 papers × 3 questions on average).

- [ ] **Step 5: Commit**

```bash
git add src/chunking/pipeline.py
git commit -m "feat(chunking): add parser registry and parser arg to run_pipeline"
```

---

## Task 8: `--parser` CLI flag on `index_chunks_postgres.py`

Plumb the parser choice through the indexing CLI.

**Files:**
- Modify: `scripts/index_chunks_postgres.py`

- [ ] **Step 1: Add the argparse flag**

In `parse_args`, after the `--university` argument, add:

```python
parser.add_argument(
    "--parser",
    default="cambridge",
    choices=["cambridge", "uoe"],
    help="Content-list parser to use (default: cambridge)",
)
```

- [ ] **Step 2: Plumb through `index_collection_postgres`**

Add a `parser_name` parameter to `index_collection_postgres` (keyword-only-style, defaulting to `"cambridge"`):

```python
def index_collection_postgres(
    mineru_output_dir: str,
    collection_name: str,
    engine: Engine,
    embedding_model: Any,
    embedding_dimension: int,
    metadata_path: str | None = None,
    metadata_schema_path: str | None = None,
    university: str = "cam",
    recreate_collection: bool = False,
    parser_name: str = "cambridge",
) -> None:
    chunks = run_pipeline(
        mineru_output_dir=mineru_output_dir,
        metadata_path=metadata_path,
        university=university,
        parser=parser_name,
    )
    ...
```

Do not name the parameter `parser` — that name is already used by argparse in `parse_args`, and the script may evolve.

- [ ] **Step 3: Pass `args.parser` through `main`**

In `main`, update the `index_collection_postgres` call site:

```python
index_collection_postgres(
    mineru_output_dir=args.input,
    collection_name=args.collection,
    engine=engine,
    embedding_model=embedding_model,
    embedding_dimension=db_settings.embedding_dimension,
    metadata_path=args.metadata,
    metadata_schema_path=args.metadata_schema,
    university=args.university,
    recreate_collection=args.recreate_collection,
    parser_name=args.parser,
)
```

- [ ] **Step 4: Verify CLI**

Run:
```bash
python scripts/index_chunks_postgres.py --help
```
Expected: help text lists `--parser {cambridge,uoe}` with default `cambridge`.

- [ ] **Step 5: Commit**

```bash
git add scripts/index_chunks_postgres.py
git commit -m "feat(scripts): add --parser flag to index_chunks_postgres"
```

---

## Task 9: UOE collection metadata schema JSON

Add the schema file that drives the filter-chip UI for the new collection.

**Files:**
- Create: `config/collections/uoe-mece10017.metadata-schema.json`

- [ ] **Step 1: Create the schema file**

Write `config/collections/uoe-mece10017.metadata-schema.json` with exactly:

```json
{
  "version": 1,
  "fields": [
    {"key": "year", "label": "Year", "type": "integer",
     "operators": ["eq", "gte", "lte"], "exposed": true,
     "source": "chunk.year"},
    {"key": "tripos_part", "label": "Course Code", "type": "string",
     "operators": ["eq"], "exposed": true,
     "source": "chunk.tripos_part"},
    {"key": "topic", "label": "Course Title", "type": "string",
     "operators": ["eq"], "exposed": true,
     "source": "chunk.topic"},
    {"key": "question_number", "label": "Question", "type": "integer",
     "operators": ["eq", "gte", "lte"], "exposed": true,
     "source": "chunk.question_number"},
    {"key": "marks", "label": "Marks", "type": "integer",
     "operators": ["eq", "gte", "lte"], "exposed": true,
     "source": "chunk.marks"},
    {"key": "total_marks", "label": "Total Marks", "type": "integer",
     "operators": ["eq", "gte", "lte"], "exposed": false,
     "source": "chunk.total_marks"},
    {"key": "has_code", "label": "Has Code", "type": "boolean",
     "operators": ["eq"], "exposed": true,
     "source": "chunk.has_code"},
    {"key": "has_figure", "label": "Has Figure", "type": "boolean",
     "operators": ["eq"], "exposed": true,
     "source": "chunk.has_figure"},
    {"key": "has_table", "label": "Has Table", "type": "boolean",
     "operators": ["eq"], "exposed": true,
     "source": "chunk.has_table"}
  ]
}
```

- [ ] **Step 2: Verify it parses and is discoverable by `default_schema_path`**

Run:
```bash
PYTHONPATH=. python - <<'PY'
import json
from src.metadata_schema import default_schema_path, load_collection_schema
path = default_schema_path("uoe-mece10017")
print("schema path:", path)
schema = load_collection_schema(path)
print("fields:", [f.key for f in schema.fields])
PY
```

Expected: `path` ends with `config/collections/uoe-mece10017.metadata-schema.json`; `fields` lists the keys from the JSON.

- [ ] **Step 3: Commit**

```bash
git add config/collections/uoe-mece10017.metadata-schema.json
git commit -m "feat(config): add uoe-mece10017 collection metadata schema"
```

---

## Task 10: Edinburgh community Alembic migration

Seed the `communities` row and the `ed.ac.uk` suffix-mode email-domain. Do NOT attach a collection — that is a manual ops step after first ingest.

**Files:**
- Create: `src/db/alembic/versions/20260426_0010_edinburgh_community_seed.py`

- [ ] **Step 1: Create the migration file**

Write `src/db/alembic/versions/20260426_0010_edinburgh_community_seed.py`:

```python
"""edinburgh community seed

Revision ID: 20260426_0010
Revises: 20260426_0009
Create Date: 2026-04-26

"""

from typing import Sequence, Union

from alembic import op

revision: str = "20260426_0010"
down_revision: Union[str, None] = "20260426_0009"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.execute(
        """
        INSERT INTO communities (id, name, slug)
        VALUES ('edinburgh', 'Edinburgh', 'edinburgh')
        ON CONFLICT (id) DO NOTHING;
        """
    )
    op.execute(
        """
        INSERT INTO community_email_domains
            (id, community_id, domain, match_mode, is_active)
        VALUES
            ('edinburgh-ed-ac-uk', 'edinburgh', 'ed.ac.uk', 'suffix', true)
        ON CONFLICT (community_id, domain) DO UPDATE
            SET match_mode = EXCLUDED.match_mode,
                is_active = EXCLUDED.is_active;
        """
    )


def downgrade() -> None:
    op.execute(
        "DELETE FROM community_email_domains WHERE id = 'edinburgh-ed-ac-uk';"
    )
    op.execute(
        "DELETE FROM communities WHERE id = 'edinburgh';"
    )
```

- [ ] **Step 2: Verify Alembic recognizes the new head**

Run:
```bash
PYTHONPATH=. alembic -c src/db/alembic.ini history | head -5
```

Expected: top of the history shows `20260426_0010` pointing at `20260426_0009`. If `alembic.ini` lives elsewhere, use the project's standard invocation.

- [ ] **Step 3: Verify schema column names match the actual DB**

Run:
```bash
PYTHONPATH=. python - <<'PY'
from sqlalchemy import inspect
from src.db.engine import create_database_engine
from src.db.settings import load_database_settings
engine = create_database_engine(load_database_settings())
ins = inspect(engine)
print("communities cols:", [c["name"] for c in ins.get_columns("communities")])
print("community_email_domains cols:", [c["name"] for c in ins.get_columns("community_email_domains")])
PY
```

Expected: `communities` columns include `id`, `name`, `slug`. `community_email_domains` columns include `id`, `community_id`, `domain`, `match_mode`, `is_active`. If any column name differs (e.g. snake-case mismatch), update the migration SQL to match the real schema before continuing.

- [ ] **Step 4: Commit**

```bash
git add src/db/alembic/versions/20260426_0010_edinburgh_community_seed.py
git commit -m "feat(db): seed Edinburgh community and ed.ac.uk email domain"
```

---

## Task 11: End-to-end smoke run on UOE fixture

Run the full pipeline on the local UOE MinerU output and verify chunk counts, render blocks, and warning rates. This is the user-facing acceptance check that replaces the deferred test suite.

**Files:** none (verification only)

- [ ] **Step 1: Generate chunks via the pipeline**

Run:
```bash
PYTHONPATH=. python - <<'PY'
from src.chunking.pipeline import run_pipeline
chunks = run_pipeline(
    "data/uoe_mineru_output/engineering",
    None,
    university="uoe",
    parser="uoe",
)
print("total chunks:", len(chunks))
print("question chunks:", sum(1 for c in chunks if c.chunk_level == "question"))
print("sub_question chunks:", sum(1 for c in chunks if c.chunk_level == "sub_question"))
print("with render_blocks:", sum(1 for c in chunks if c.render_blocks))
print("warnings sample:", [c.warnings for c in chunks[:5]])
PY
```

Expected:
- `question chunks` is roughly 21 (7 papers × ~3 questions). Anything in the range 18-25 is acceptable; outside that range, investigate.
- `sub_question chunks` is greater than the question count.
- `with render_blocks` equals `total chunks` (every chunk has render blocks).
- `warnings sample` should not contain `header_parse_failed` or `question_line_parse_failed` (those are Cambridge-only). UOE-specific `uoe_*_missing` warnings are acceptable but should be rare.

- [ ] **Step 2: Spot-check one sub-question's rendered text**

Run:
```bash
PYTHONPATH=. python - <<'PY'
from src.chunking.pipeline import run_pipeline
chunks = run_pipeline(
    "data/uoe_mineru_output/engineering",
    None,
    university="uoe",
    parser="uoe",
)
sub = next(c for c in chunks if c.chunk_level == "sub_question")
print("id:", sub.id)
print("parent:", sub.parent_chunk_id)
print("course code:", sub.tripos_part)
print("course title:", sub.topic)
print("year:", sub.year, "paper:", sub.paper, "q:", sub.question_number, "label:", sub.sub_question_label)
print("text head:", sub.text[:200])
PY
```

Expected:
- `id` matches `uoe-<year>-p<paper>-q<n>-<letter>`.
- `parent` equals the corresponding question chunk id.
- `course code` is `MECE10017`.
- `text head` is recognisable question content (not cover boilerplate or running header).

- [ ] **Step 3: Update SESSION_HANDOFF.md**

Edit `docs/SESSION_HANDOFF.md`:

- Under "Current Repo State" or "UOE Conversion Status", add a note that the UOE parser, parser registry, schema, and Edinburgh seed migration have been implemented and that ingestion is the remaining manual step.
- Move "Suggested Next Steps" items 1-5 to a "Done" sub-section. Leave items 6-9 (smoke checks, indexing, attach SQL, search/study smoke) in "Next Steps".

- [ ] **Step 4: Commit**

```bash
git add docs/SESSION_HANDOFF.md
git commit -m "docs(handoff): record UOE parser + schema + Edinburgh seed completion"
```

---

## Out of Scope (not in this plan)

- Tests / fixtures — explicitly deferred per user.
- Running `alembic upgrade head` against staging — ops step.
- Running `index_chunks_postgres.py --collection uoe-mece10017 --parser uoe --university uoe` against staging — ops step.
- Manual `UPDATE collections SET community_id = 'edinburgh' WHERE name = 'uoe-mece10017'` — ops step after first ingest.
- Search / study / source-page smoke checks against staging frontend — ops step.
- Adding non-MECE10017 UOE courses — future work; collection rename acceptable per user.
