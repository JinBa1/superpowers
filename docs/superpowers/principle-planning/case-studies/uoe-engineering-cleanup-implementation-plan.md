# UOE Engineering Cleanup Implementation Plan

> **For agentic workers:** This plan is executable. Use it task-by-task, keep
> the acceptance criteria visible while editing, and do not skip tests before
> refactors.

Date: 2026-04-29

Related investigation:
`docs/report/uoe-engineering-post-ship-cleanup.md`

## Goal

Clean up the rushed `uoe-mece10017` ship through the first eight cleanup items:
Alembic reconciliation, privacy-safe ingestion, converter run IDs, tracked UOE
fixtures/tests, metadata schema decoupling, parser boundary cleanup,
marks/footer correctness, and frontend/access smoke validation.

## Scope

In scope:

1. Reconcile the branch migration state before backend redeploy.
2. Make UOE collection community attachment automatic and repeatable.
3. Fix conversion run-id sanitization for UOE-style PDF stems.
4. Add tracked UOE parser, pipeline, metadata, and indexing tests.
5. Add a generic parser-to-schema metadata carrier.
6. Refactor parser shared helpers and formalize the parser interface.
7. Fix UOE marks/footer behavior or hide unreliable marks filters.
8. Run and document frontend/access smoke checks.

Out of scope for this plan:

1. UOE retrieval evals and threshold tuning.
2. Course-title normalization beyond preventing Cambridge alias reliance.
3. Local object-storage procedure polish.
4. Any production data dump, staging DB export, or migration generated from live
   DB state.

## Architecture

The cleanup should preserve the existing Postgres/JSONB metadata architecture:
`collections.metadata_schema` remains the filter contract and `chunks.metadata`
remains the stored per-chunk metadata payload.

The main architectural change is earlier in the pipeline: parsers should emit
native metadata through a generic metadata carrier, and metadata schemas should
be able to read that carrier without forcing UOE values into Cambridge fields
such as `tripos_part` and `topic`.

Private collection access must become part of repeatable ingestion. The UOE
collection should not rely on manual SQL after indexing.

## Tech Stack

- Python 3 with dataclasses, Pydantic, SQLAlchemy, Alembic, pytest, ruff.
- FastAPI backend and Postgres/pgvector retrieval.
- React/Vite frontend with Vitest and Playwright.
- Object storage abstraction under `src/storage`.

## Must-Follows

1. Do not create a second Alembic migration that conflicts with
   `20260426_0010`; reconcile the existing revision.
2. Do not ship any path where `uoe-mece10017` can be recreated as public by
   omitting a remembered manual SQL step.
3. Do not hardcode `uoe-mece10017` inside generic repository code.
4. Do not rely on relabeling Cambridge fields to represent UOE metadata.
5. Do not refactor parser internals before tracked UOE tests exist and fail for
   the current gap being fixed.
6. Do not change deployed chunk-id shape unless the user explicitly accepts a
   reindex/source-link compatibility impact.
7. Do not keep the UOE `marks` filter exposed if marks extraction remains
   materially unreliable after fixture and local-smoke validation.
8. Do not claim frontend/access correctness without either automated frontend
   tests or a documented manual smoke result.
9. Keep commits small: migration gate, converter, collection config/access,
   UOE fixtures, metadata carrier, parser interface/helper refactor,
   marks/footer, frontend/access validation.
10. Before final handoff, run backend formatting/lint/tests and frontend
    typecheck/lint/tests unless environment limitations are documented.

## Acceptance Criteria

### 1. Alembic/Branch Reconciliation

- `src/db/alembic/versions/20260426_0010_edinburgh_community_seed.py` is present
  on the branch intended for backend deploy.
- `conda run -n rag-exam alembic heads` reports one head.
- No new migration revision duplicates the Edinburgh community/domain seed.
- A backend deploy branch without `20260426_0010` is treated as blocked.
- The plan executor records the exact branch and migration-head verification in
  the final handoff.

### 2. Privacy-Safe Ingestion

- `uoe-mece10017` has a repo-owned collection config that declares
  `community_id: "edinburgh"`.
- `scripts/index_chunks_postgres.py` loads that config by collection name unless
  an explicit config path is passed.
- `PgIndexRepository.index_chunks()` can create a collection with
  `community_id`.
- `--recreate-collection` followed by indexing recreates `uoe-mece10017` as
  private to `edinburgh`, not public.
- Existing Cambridge/public indexing still works without a collection config.
- Tests prove a configured private collection is not inserted with
  `community_id IS NULL`.

### 3. Converter Run-ID Sanitization

- A PDF stem like `2019937_MECE10017` produces conversion run id
  `run-2019937-mece10017`.
- The run id passes `mineru_artifact_key()` validation.
- Existing Cambridge stems such as `y2025p1q7` still produce
  `run-y2025p1q7`.
- Regression tests cover uppercase letters, underscores, repeated separators,
  and an overlong stem.

### 4. Tracked UOE Fixtures/Tests

- A sanitized UOE MinerU fixture is tracked under `tests/data/`.
- Tests cover:
  - UOE cover metadata extraction.
  - Multiple `Question N` sections in one content list.
  - Top-level `a)`/`b)` sub-question splitting.
  - Nested `(i)`/`(ii)` staying inline.
  - UOE marks extraction.
  - UOE footer stripping.
  - Media ownership and sidecar mapping.
  - `run_pipeline(mineru_output_dir=UOE_MINERU_FIXTURES, parser="uoe")`.
  - `index_chunks_postgres.py --parser uoe`.
- The fixture does not contain real unpublished exam content beyond minimal
  synthetic/sanitized text needed for parser behavior.

### 5. Generic Parser-to-Schema Metadata Carrier

- `ParsedQuestion` and `Chunk` support native metadata such as:
  - `course_code`
  - `course_title`
  - `document_id`
- The UOE parser emits those native keys.
- `config/collections/uoe-mece10017.metadata-schema.json` sources UOE metadata
  from the generic carrier, not `chunk.tripos_part` or `chunk.topic`.
- Existing Cambridge metadata schema behavior continues to pass.
- Metadata schema validation rejects unknown carrier paths and type mismatches.
- `build_chunk_metadata()` can read both legacy `chunk.<field>` paths and
  generic metadata paths.

### 6. Parser Boundary Cleanup

- `BaseParser` or an equivalent protocol includes the `parse_with_segments()`
  contract required by `run_pipeline()`.
- `PARSER_REGISTRY` is typed against that contract.
- `src/chunking/pipeline.py` no longer imports `LogicalSegment` or
  `_insert_label_prefix` from the Cambridge parser.
- Shared segment/render helpers live in a parser-neutral module.
- Cambridge parser tests and UOE parser tests both pass after the move.

### 7. UOE Marks/Footer Behavior

- UOE fixture chunk text and render blocks do not contain `END OF PAPER` or
  `Please turn over`.
- Fixture sub-questions with trailing marks retain correct `marks` after footer
  and table/list content is handled.
- If ignored local UOE data is available, run a local smoke check and record:
  - total chunks
  - sub-question chunks
  - chunks with `marks`
  - chunks with `total_marks`
  - footer phrase counts
- If marks coverage remains too weak after the fix, set the UOE `marks` field
  to `"exposed": false` in the UOE metadata schema and document why.

### 8. Frontend/Access Smoke

- Backend `/collections` returns `uoe-mece10017` locked for anonymous users.
- Backend `/collections` returns `uoe-mece10017` accessible for an Edinburgh
  identity or manual override membership path.
- Frontend renders UOE metadata labels from schema without Cambridge labels.
- Frontend collection/search/source flows work for UOE in at least one automated
  test or documented manual smoke.
- Smoke results are written to a report file under `docs/report/`.

## Target File Map

Likely create:

- `config/collections/uoe-mece10017.collection.json`
- `src/collection_config.py`
- `src/chunking/mineru_segments.py`
- `tests/chunking/test_uoe_content_list_parser.py`
- `tests/data/uoe_mineru_fixtures/2019937_MECE10017/hybrid_auto/2019937_MECE10017_content_list.json`
- `tests/data/uoe_mineru_fixtures/2019937_MECE10017/hybrid_auto/images/fig_001.png`
- `docs/report/uoe-engineering-access-smoke.md`

Likely modify:

- `scripts/convert_papers.py`
- `scripts/index_chunks_postgres.py`
- `src/storage/keys.py`
- `src/storage/conversion.py`
- `src/chunking/base_parser.py`
- `src/chunking/models.py`
- `src/chunking/pipeline.py`
- `src/chunking/cambridge_content_list_parser.py`
- `src/chunking/uoe_content_list_parser.py`
- `src/metadata_schema/models.py`
- `src/metadata_schema/mapping.py`
- `src/search/pg_repository.py`
- `config/collections/uoe-mece10017.metadata-schema.json`
- `tests/storage/test_keys.py`
- `tests/scripts/test_convert_papers.py`
- `tests/scripts/test_index_chunks_postgres.py`
- `tests/chunking/test_base_parser.py`
- `tests/chunking/test_pipeline.py`
- `tests/metadata_schema/test_models.py`
- `tests/metadata_schema/test_mapping.py`
- `tests/integration/test_pg_repository.py`
- `frontend/src/test/fixtures/collections.ts`
- `frontend/src/test/unit/filters-popover.spec.tsx`
- `frontend/src/test/unit/chunk-card.spec.tsx`

## Execution Plan

### Task 0: Preflight And Migration Gate

Purpose: establish that implementation is happening on a branch that can safely
be deployed later.

Files:

- Inspect: `src/db/alembic/versions/`
- Inspect: `fly.toml`
- Inspect: `docs/SESSION_HANDOFF.md`

Steps:

1. Check current worktree state.

   ```bash
   git status --short
   git rev-parse --abbrev-ref HEAD
   ```

   Expected: note any pre-existing dirty files. Do not revert user changes.

2. Confirm the Edinburgh migration exists locally.

   ```bash
   test -f src/db/alembic/versions/20260426_0010_edinburgh_community_seed.py
   ```

   Expected: exit code `0`.

3. Confirm Alembic has one head.

   ```bash
   conda run -n rag-exam alembic heads
   ```

   Expected: exactly one head, `20260426_0010`.

4. If the target deploy branch is `main`, confirm `main` contains
   `20260426_0010` before any backend deploy. If it does not, merge or
   cherry-pick the existing migration; do not create a replacement migration.

5. Commit boundary: no commit needed if this is verification only. If a branch
   reconciliation commit is needed, make it before code cleanup begins.

### Task 1: Converter Run-ID Sanitization

Purpose: remove the storage-key workaround for UOE PDF stems.

Files:

- Modify: `src/storage/keys.py`
- Modify: `scripts/convert_papers.py`
- Test: `tests/storage/test_keys.py`
- Test: `tests/scripts/test_convert_papers.py`

Steps:

1. Add failing tests for the shared run-id helper.

   Expected tests:

   ```python
   def test_conversion_run_id_slug_preserves_existing_cambridge_shape() -> None:
       assert conversion_run_id_from_stem("y2025p1q7") == "run-y2025p1q7"


   def test_conversion_run_id_slug_accepts_uoe_uppercase_underscore_stem() -> None:
       run_id = conversion_run_id_from_stem("2019937_MECE10017")

       assert run_id == "run-2019937-mece10017"
       assert (
           mineru_artifact_key(
               conversion_run_id=run_id,
               kind="manifest",
               filename="",
           )
           == "artifacts/mineru/run-2019937-mece10017/manifest.json"
       )


   def test_conversion_run_id_slug_collapses_bad_separators() -> None:
       assert conversion_run_id_from_stem("  ABC__123  ") == "run-abc-123"


   def test_conversion_run_id_slug_rejects_empty_slug() -> None:
       with pytest.raises(InvalidKeyError):
           conversion_run_id_from_stem("___")
   ```

2. Run the targeted failing tests.

   ```bash
   conda run -n rag-exam pytest tests/storage/test_keys.py -q
   ```

   Expected: fails because `conversion_run_id_from_stem` does not exist.

3. Implement `conversion_run_id_from_stem(stem: str) -> str` in
   `src/storage/keys.py`.

   Required behavior:

   - Lowercase.
   - Replace any run of non-`[a-z0-9]` characters with one hyphen.
   - Strip leading/trailing hyphens.
   - Prefix with `run-`.
   - Keep the final value within `_RUN_ID_RE` length rules.
   - Raise `InvalidKeyError` if no valid slug remains.

4. Use the helper in `scripts/convert_papers.py` instead of
   `f"run-{pdf_path.stem}"`.

5. Add or update `tests/scripts/test_convert_papers.py` to assert the local
   manifest for `2019937_MECE10017.pdf` has
   `conversion_run_id == "run-2019937-mece10017"` and artifact keys under
   `artifacts/mineru/run-2019937-mece10017/`.

6. Run:

   ```bash
   conda run -n rag-exam pytest tests/storage/test_keys.py tests/scripts/test_convert_papers.py -q
   ```

   Expected: all pass.

7. Commit:

   ```bash
   git add src/storage/keys.py scripts/convert_papers.py tests/storage/test_keys.py tests/scripts/test_convert_papers.py
   git commit -m "fix: sanitize conversion run ids"
   ```

### Task 2: Privacy-Safe Collection Config And Ingestion

Purpose: make private collection attachment repeatable and remove manual SQL
from the UOE ingest path.

Files:

- Create: `src/collection_config.py`
- Create: `config/collections/uoe-mece10017.collection.json`
- Modify: `scripts/index_chunks_postgres.py`
- Modify: `src/search/pg_repository.py`
- Test: `tests/scripts/test_index_chunks_postgres.py`
- Test: `tests/integration/test_pg_repository.py`

Steps:

1. Add failing unit tests for collection config loading.

   Required behavior:

   ```python
   def test_load_collection_config_returns_defaults_when_missing(tmp_path: Path) -> None:
       config = load_collection_config("cam-cs-tripos", config_dir=tmp_path)

       assert config.name == "cam-cs-tripos"
       assert config.community_id is None


   def test_load_collection_config_reads_private_community(tmp_path: Path) -> None:
       path = tmp_path / "uoe-mece10017.collection.json"
       path.write_text(
           '{"name": "uoe-mece10017", "community_id": "edinburgh"}',
           encoding="utf-8",
       )

       config = load_collection_config("uoe-mece10017", config_dir=tmp_path)

       assert config.name == "uoe-mece10017"
       assert config.community_id == "edinburgh"
   ```

2. Implement `src/collection_config.py`.

   Required model:

   ```python
   class CollectionConfig(BaseModel):
       model_config = ConfigDict(extra="forbid")

       name: str
       community_id: str | None = None
   ```

   Required default path:

   ```python
   config/collections/{collection_name}.collection.json
   ```

3. Add `config/collections/uoe-mece10017.collection.json`.

   Required content:

   ```json
   {
     "name": "uoe-mece10017",
     "community_id": "edinburgh"
   }
   ```

4. Add `--collection-config` to `scripts/index_chunks_postgres.py`.

   Required behavior:

   - If passed, load that exact path.
   - If omitted, load the default collection config path if it exists.
   - If no config exists, proceed with `community_id=None` for existing public
     collections.

5. Pass `community_id` into `PgIndexRepository.index_chunks()`.

   Required repository behavior:

   - New collection: insert `community_id=community_id`.
   - Existing collection with `community_id` already equal: continue.
   - Existing collection with `community_id is None` and provided config:
     update to provided `community_id` before indexing.
   - Existing collection with a different non-null `community_id`: raise a
     clear `ValueError` rather than silently moving a private collection.

6. Add script test using a fake repo proving `index_collection_postgres()` passes
   `community_id="edinburgh"` when indexing `uoe-mece10017`.

7. Add integration test proving `PgIndexRepository.index_chunks()` creates a
   collection row with non-null `community_id` when provided.

8. Add integration test proving `recreate_collection()` followed by
   `index_chunks(collection_name="uoe-mece10017", community_id="edinburgh")`
   does not leave a public row.

9. Run:

   ```bash
   conda run -n rag-exam pytest tests/scripts/test_index_chunks_postgres.py tests/integration/test_pg_repository.py -q
   ```

   Expected: unit tests pass; integration tests run only when
   `TEST_DATABASE_URL` is configured, otherwise are skipped by existing
   integration policy.

10. Commit:

    ```bash
    git add src/collection_config.py config/collections/uoe-mece10017.collection.json scripts/index_chunks_postgres.py src/search/pg_repository.py tests/scripts/test_index_chunks_postgres.py tests/integration/test_pg_repository.py
    git commit -m "feat: make collection community attachment repeatable"
    ```

### Task 3: Add Tracked UOE Fixtures And Baseline Tests

Purpose: create a safety net before metadata and parser refactors.

Files:

- Create: `tests/data/uoe_mineru_fixtures/2019937_MECE10017/hybrid_auto/2019937_MECE10017_content_list.json`
- Create: `tests/data/uoe_mineru_fixtures/2019937_MECE10017/hybrid_auto/images/fig_001.png`
- Create: `tests/chunking/test_uoe_content_list_parser.py`
- Modify: `tests/chunking/test_pipeline.py`
- Modify: `tests/scripts/test_index_chunks_postgres.py`

Steps:

1. Add a sanitized UOE fixture with this structure:

   ```json
   [
     {"type": "text", "text": "THE UNIVERSITY of EDINBURGH", "page_idx": 0},
     {"type": "text", "text": "SCHOOL OF ENGINEERING", "page_idx": 0},
     {"type": "text", "text": "DESIGN OF SURGICAL TOOLS AND IMPLANTED MEDICAL DEVICES MSC", "page_idx": 0},
     {"type": "text", "text": "MECE10017", "page_idx": 0},
     {"type": "text", "text": "May 2019", "page_idx": 0},
     {"type": "text", "text": "Question 1", "page_idx": 1},
     {"type": "text", "text": "a) Explain a synthetic engineering trade-off. (6)", "page_idx": 1},
     {"type": "text", "text": "b) Discuss the following synthetic observations:", "page_idx": 1},
     {"type": "image", "img_path": "images/fig_001.png", "page_idx": 1, "bbox": [10, 20, 30, 40]},
     {"type": "text", "text": "(i) first nested point; (ii) second nested point. (4)", "page_idx": 1},
     {"type": "text", "text": "Please turn over", "page_idx": 1},
     {"type": "text", "text": "Question 2", "page_idx": 2},
     {"type": "text", "text": "a) Give one synthetic design constraint. (5)", "page_idx": 2},
     {"type": "text", "text": "END OF PAPER", "page_idx": 2}
   ]
   ```

   The image file can contain arbitrary small bytes because parser tests only
   need a resolvable file path.

2. Add parser tests in `tests/chunking/test_uoe_content_list_parser.py`.

   Required assertions:

   - `len(parsed_questions) == 2`
   - first question has `year == 2019`
   - first question native metadata includes:
     - `course_code == "MECE10017"`
     - `course_title == "DESIGN OF SURGICAL TOOLS AND IMPLANTED MEDICAL DEVICES MSC"`
     - `document_id == "2019937"`
   - first question has two sub-questions, labels `a` and `b`
   - nested `(i)`/`(ii)` text remains inside sub-question `b`
   - marks for `a` are `6`; marks for `b` are `4`
   - no parsed text includes `Please turn over` or `END OF PAPER`

3. Add pipeline tests for UOE.

   Required call:

   ```python
   chunks = run_pipeline(
       mineru_output_dir=UOE_MINERU_FIXTURES,
       university="uoe",
       parser="uoe",
   )
   ```

   Required assertions:

   - chunk IDs are unique
   - question and sub-question chunks are both present
   - chunk metadata carrier contains UOE native keys
   - media paths are attached and owned by the expected chunk
   - chunk text excludes UOE footer phrases

4. Add an indexing script test with fake embedder/repo using
   `parser_name="uoe"` and `collection_name="uoe-mece10017"`.

   Required assertions:

   - fake repo receives chunks
   - fake repo receives metadata schema
   - fake repo receives `community_id="edinburgh"` after Task 2 is complete
   - sidecar object keys use sanitized run IDs

5. Run:

   ```bash
   conda run -n rag-exam pytest tests/chunking/test_uoe_content_list_parser.py tests/chunking/test_pipeline.py tests/scripts/test_index_chunks_postgres.py -q
   ```

   Expected before implementation: new UOE tests fail where current code lacks
   metadata carrier and footer/marks behavior.

6. Commit only after the implementation tasks make the tests pass.

### Task 4: Generic Parser-To-Schema Metadata Carrier

Purpose: stop squeezing UOE metadata into Cambridge labels.

Files:

- Modify: `src/chunking/models.py`
- Modify: `src/chunking/pipeline.py`
- Modify: `src/chunking/uoe_content_list_parser.py`
- Modify: `src/metadata_schema/models.py`
- Modify: `src/metadata_schema/mapping.py`
- Modify: `config/collections/uoe-mece10017.metadata-schema.json`
- Test: `tests/metadata_schema/test_models.py`
- Test: `tests/metadata_schema/test_mapping.py`
- Test: `tests/chunking/test_uoe_content_list_parser.py`
- Test: `tests/chunking/test_pipeline.py`

Steps:

1. Add failing metadata-schema tests.

   Required schema example:

   ```python
   schema = CollectionMetadataSchema.model_validate(
       {
           "version": 1,
           "fields": [
               {
                   "key": "course_code",
                   "label": "Course Code",
                   "type": "string",
                   "operators": ["eq"],
                   "exposed": True,
                   "source": "chunk.metadata.course_code",
               }
           ],
       }
   )
   ```

   Required mapping assertion:

   ```python
   chunk.metadata = {"course_code": "MECE10017"}
   assert build_chunk_metadata(chunk, schema) == {"course_code": "MECE10017"}
   ```

2. Add metadata fields to dataclasses.

   Required shape:

   ```python
   MetadataScalar = int | bool | str


   @dataclass
   class ParsedQuestion:
       tripos_part: str | None
       year: int | None
       paper: int | None
       question_number: int | None
       topic: str | None
       author: str | None
       preamble: str
       sub_questions: list[SubQuestion]
       total_marks: int | None
       has_code: bool
       has_figure: bool
       has_table: bool
       metadata: dict[str, MetadataScalar] = field(default_factory=dict)


   @dataclass
   class Chunk:
       id: str
       chunk_level: str
       parent_chunk_id: str | None
       text: str
       year: int | None
       paper: int | None
       question_number: int | None
       topic: str | None
       author: str | None
       tripos_part: str | None
       sub_question_label: str | None
       marks: int | None
       total_marks: int | None
       has_code: bool
       has_figure: bool
       has_table: bool
       media: list[MediaRef]
       source_pdf: str
       metadata: dict[str, MetadataScalar] = field(default_factory=dict)
   ```

   Keep existing fields for Cambridge compatibility.

3. Propagate `ParsedQuestion.metadata` to every question and sub-question
   `Chunk` in `_build_chunks()`.

   Required behavior:

   - Copy the dict, do not share mutable state.
   - Sub-question chunks inherit question-level metadata.
   - Existing downloader metadata precedence for legacy fields remains
     unchanged.

4. Update the UOE parser to emit native metadata.

   Required keys:

   ```python
   metadata={
       "course_code": cover_meta["course_code"],
       "course_title": cover_meta["course_title"],
       "document_id": str(paper_id),
   }
   ```

   Omit keys whose value is `None`; do not store nulls.

5. Extend metadata schema source validation.

   Supported source paths after this task:

   - `chunk.year`
   - `chunk.paper`
   - existing dataclass scalar fields
   - `chunk.metadata.<metadata_key>`

   Validation rules:

   - `chunk.<field>` remains statically type-checked against `Chunk`.
   - `chunk.metadata.<metadata_key>` is allowed for any valid metadata key.
   - Runtime mapping validates the actual value type against the schema field
     type.

6. Extend `build_chunk_metadata()`.

   Required behavior:

   - For `chunk.<field>`, keep current `getattr(chunk, field)` behavior.
   - For `chunk.metadata.<key>`, read `chunk.metadata[key]`.
   - If the metadata key is missing or value is `None`, omit the field.
   - If the value type mismatches, raise `ValueError` naming the schema field.

7. Update `config/collections/uoe-mece10017.metadata-schema.json`.

   Required UOE fields:

   ```json
   {"key": "course_code", "label": "Course Code", "type": "string",
    "operators": ["eq"], "exposed": true,
    "source": "chunk.metadata.course_code"}
   ```

   ```json
   {"key": "course_title", "label": "Course Title", "type": "string",
    "operators": ["eq"], "exposed": true,
    "source": "chunk.metadata.course_title"}
   ```

   ```json
   {"key": "document_id", "label": "Document ID", "type": "string",
    "operators": ["eq"], "exposed": false,
    "source": "chunk.metadata.document_id"}
   ```

   Remove UOE schema reliance on `chunk.tripos_part` and `chunk.topic`.

8. Run:

   ```bash
   conda run -n rag-exam pytest tests/metadata_schema/test_models.py tests/metadata_schema/test_mapping.py tests/chunking/test_uoe_content_list_parser.py tests/chunking/test_pipeline.py -q
   ```

   Expected: all pass.

9. Commit:

   ```bash
   git add src/chunking/models.py src/chunking/pipeline.py src/chunking/uoe_content_list_parser.py src/metadata_schema/models.py src/metadata_schema/mapping.py config/collections/uoe-mece10017.metadata-schema.json tests/metadata_schema/test_models.py tests/metadata_schema/test_mapping.py tests/chunking/test_uoe_content_list_parser.py tests/chunking/test_pipeline.py tests/data/uoe_mineru_fixtures
   git commit -m "feat: carry native parser metadata into collection schemas"
   ```

### Task 5: Parser Contract And Cambridge-Coupling Cleanup

Purpose: make parser selection a real interface and remove Cambridge imports
from generic pipeline code.

Files:

- Create: `src/chunking/mineru_segments.py`
- Modify: `src/chunking/base_parser.py`
- Modify: `src/chunking/pipeline.py`
- Modify: `src/chunking/cambridge_content_list_parser.py`
- Modify: `src/chunking/uoe_content_list_parser.py`
- Test: `tests/chunking/test_base_parser.py`
- Test: `tests/chunking/test_pipeline.py`
- Test: `tests/chunking/test_content_list_parser.py`
- Test: `tests/chunking/test_uoe_content_list_parser.py`

Steps:

1. Add failing tests for parser interface.

   Required behavior:

   - A `BaseParser` subclass without `parse_with_segments()` cannot be
     instantiated.
   - `PARSER_REGISTRY` parser classes provide `parse_with_segments()`.
   - Unknown parser names still raise the existing clear `ValueError`.

2. Create `src/chunking/mineru_segments.py`.

   Move parser-neutral pieces there:

   - `LogicalSegment`
   - `_insert_label_prefix`, renamed to `insert_label_prefix`

   Keep parser-specific grammar, metadata extraction, and question splitting in
   the Cambridge/UOE parser modules.

3. Update imports.

   Required:

   - `src/chunking/pipeline.py` imports `LogicalSegment` and
     `insert_label_prefix` from `src.chunking.mineru_segments`.
   - Cambridge and UOE parsers import the same shared definitions when needed.
   - No import from `cambridge_content_list_parser` remains in
     `src/chunking/pipeline.py`.

4. Extend `BaseParser`.

   Required method:

   ```python
   @abstractmethod
   def parse_with_segments(
       self,
       content_list_path: str,
   ) -> tuple[list[ParsedQuestion], list[list[LogicalSegment]]]:
       """Parse questions and parser-preserved logical render segments."""
   ```

5. Type `PARSER_REGISTRY` against the parser contract.

   Required:

   ```python
   PARSER_REGISTRY: dict[str, type[BaseParser]] = {
       "cambridge": CambridgeContentListParser,
       "uoe": UOEContentListParser,
   }
   ```

6. Run:

   ```bash
   conda run -n rag-exam pytest tests/chunking/test_base_parser.py tests/chunking/test_content_list_parser.py tests/chunking/test_uoe_content_list_parser.py tests/chunking/test_pipeline.py -q
   ```

   Expected: all pass.

7. Commit:

   ```bash
   git add src/chunking/mineru_segments.py src/chunking/base_parser.py src/chunking/pipeline.py src/chunking/cambridge_content_list_parser.py src/chunking/uoe_content_list_parser.py tests/chunking/test_base_parser.py tests/chunking/test_pipeline.py tests/chunking/test_content_list_parser.py tests/chunking/test_uoe_content_list_parser.py
   git commit -m "refactor: formalize parser segment interface"
   ```

### Task 6: UOE Marks And Footer Cleanup

Purpose: make UOE chunk text/filter metadata trustworthy enough for users.

Files:

- Modify: `src/chunking/uoe_content_list_parser.py`
- Modify: `config/collections/uoe-mece10017.metadata-schema.json` if marks must
  be hidden
- Test: `tests/chunking/test_uoe_content_list_parser.py`
- Test: `tests/chunking/test_pipeline.py`
- Test: `tests/metadata_schema/test_mapping.py` if schema exposure changes

Steps:

1. Add failing tests from the UOE fixture.

   Required assertions:

   ```python
   assert "Please turn over" not in chunk.text
   assert "END OF PAPER" not in chunk.text
   assert sub_a.marks == 6
   assert sub_b.marks == 4
   ```

2. Implement explicit UOE non-content phrase stripping.

   Required phrases:

   - `Please turn over`
   - `END OF PAPER`

   Apply stripping before sub-question marks extraction and before render-block
   flattening reaches `Chunk.text`.

3. Improve marks extraction.

   Required behavior:

   - Extract trailing `(N)` before appending table/image/footer-derived text.
   - Strip the mark token from stored sub-question text.
   - Preserve nested roman numerals `(i)` and `(ii)`.
   - Do not treat every parenthesized number inside a sentence as a mark; only
     trailing mark tokens count.

4. Run fixture tests.

   ```bash
   conda run -n rag-exam pytest tests/chunking/test_uoe_content_list_parser.py tests/chunking/test_pipeline.py -q
   ```

   Expected: all pass.

5. If ignored local UOE data exists, run a smoke script equivalent to:

   ```bash
   conda run -n rag-exam python -c "from collections import Counter; from src.chunking.pipeline import run_pipeline; chunks=run_pipeline('data/uoe_mineru_output/engineering', university='uoe', parser='uoe'); print(len(chunks)); print(Counter(c.chunk_level for c in chunks)); print(sum(c.marks is not None for c in chunks)); print(sum(c.total_marks is not None for c in chunks)); print(sum('END OF PAPER' in c.text for c in chunks)); print(sum('Please turn over' in c.text for c in chunks))"
   ```

   Expected:

   - footer counts are `0`
   - marks count is explained in final handoff
   - if marks are still incomplete for reasons not fixed in this pass, hide the
     UOE `marks` field by setting `"exposed": false`

6. Commit:

   ```bash
   git add src/chunking/uoe_content_list_parser.py config/collections/uoe-mece10017.metadata-schema.json tests/chunking/test_uoe_content_list_parser.py tests/chunking/test_pipeline.py tests/metadata_schema/test_mapping.py
   git commit -m "fix: clean UOE marks and footer parsing"
   ```

### Task 7: Indexing And Access Regression Coverage

Purpose: prove the cleaned ingestion path handles UOE metadata, privacy, and
sidecars together.

Files:

- Modify: `tests/scripts/test_index_chunks_postgres.py`
- Modify: `tests/integration/test_pg_repository.py`
- Modify: `tests/integration/test_collections_listing.py`
- Modify: `tests/access/test_service_list_collections.py` if service behavior
  needs non-DB coverage

Steps:

1. Add a script-level test using the tracked UOE fixture.

   Required assertions:

   - `parser_name="uoe"` is passed through to `run_pipeline()`.
   - fake embedder receives embedding text that includes `Course Code: MECE10017`
     and
     `Course Title: DESIGN OF SURGICAL TOOLS AND IMPLANTED MEDICAL DEVICES MSC`.
   - fake repo receives `community_id="edinburgh"`.
   - metadata schema passed to fake repo has keys `course_code`, `course_title`,
     and `document_id`.

2. Add integration coverage for collection listing if database test environment
   is available.

   Required assertions:

   - anonymous listing marks UOE private collection as locked
   - Edinburgh-affiliated or active-member identity sees it accessible
   - locked rows omit metadata schema
   - accessible rows include the UOE metadata schema

3. Run:

   ```bash
   conda run -n rag-exam pytest tests/scripts/test_index_chunks_postgres.py tests/integration/test_pg_repository.py tests/integration/test_collections_listing.py tests/access/test_service_list_collections.py -q
   ```

   Expected: unit tests pass; integration tests either pass with DB configured
   or skip under existing integration policy.

4. Commit:

   ```bash
   git add tests/scripts/test_index_chunks_postgres.py tests/integration/test_pg_repository.py tests/integration/test_collections_listing.py tests/access/test_service_list_collections.py
   git commit -m "test: cover UOE private indexing path"
   ```

### Task 8: Frontend And Access Smoke Validation

Purpose: validate that the cleaned backend metadata/access behavior is visible
correctly in the UI.

Files:

- Modify: `frontend/src/test/fixtures/collections.ts`
- Modify: `frontend/src/test/unit/filters-popover.spec.tsx`
- Modify: `frontend/src/test/unit/chunk-card.spec.tsx`
- Create: `docs/report/uoe-engineering-access-smoke.md`

Steps:

1. Add a frontend fixture for accessible UOE collection.

   Required schema keys:

   - `year`
   - `course_code`
   - `course_title`
   - `question_number`
   - `marks`, exposed according to Task 6 result
   - `has_code`
   - `has_figure`
   - `has_table`

2. Add frontend unit tests proving:

   - Filters render `Course Code` and `Course Title`.
   - Filters do not render `Tripos Part` for UOE.
   - Chunk cards render UOE metadata labels from schema.
   - Locked collection rows do not expose filters because `metadata_schema` is
     absent.

3. Run frontend checks.

   ```bash
   cd frontend
   pnpm test -- filters-popover chunk-card
   pnpm typecheck
   pnpm lint
   ```

   Expected: all pass.

4. Run backend access smoke through tests or manual local app.

   Minimum backend checks:

   ```bash
   conda run -n rag-exam pytest tests/access tests/search/test_api.py -q
   ```

   Expected: all pass.

5. If a running local/staging app with test auth is available, manually confirm:

   - anonymous user sees UOE locked
   - `ed.ac.uk` user sees UOE accessible
   - non-Edinburgh manual override can access UOE
   - search in UOE returns results
   - citation/source page opens for a UOE result

6. Write smoke evidence to `docs/report/uoe-engineering-access-smoke.md`.

   Required sections:

   - Date
   - Environment
   - Backend commit SHA
   - Frontend commit SHA if different
   - Auth mode used
   - Checks run
   - Pass/fail table
   - Known gaps

7. Commit:

   ```bash
   git add frontend/src/test/fixtures/collections.ts frontend/src/test/unit/filters-popover.spec.tsx frontend/src/test/unit/chunk-card.spec.tsx docs/report/uoe-engineering-access-smoke.md
   git commit -m "test: validate UOE frontend metadata and access"
   ```

## Final Verification

Run after Tasks 0-8 are complete.

Backend:

```bash
conda run -n rag-exam ruff check .
conda run -n rag-exam ruff format --check .
conda run -n rag-exam pytest -q
conda run -n rag-exam pytest -q -rs tests/integration
conda run -n rag-exam alembic heads
```

Frontend:

```bash
cd frontend
pnpm typecheck
pnpm lint
pnpm test
pnpm test:e2e
```

Expected:

- Ruff passes.
- Full pytest passes.
- Integration tests pass when `TEST_DATABASE_URL` is configured, or skip with
  the existing documented reason.
- Alembic has exactly one head.
- Frontend typecheck/lint/unit tests pass.
- E2E tests pass or skip only under the existing `--pass-with-no-tests` policy.

## Final Handoff Requirements

The implementation handoff must include:

1. Exact commits made.
2. Exact verification commands and results.
3. Whether `20260426_0010` is present on the deploy branch.
4. Whether `uoe-mece10017` is protected by collection config and indexed with
   `community_id="edinburgh"`.
5. Whether UOE schema no longer references `chunk.tripos_part` or `chunk.topic`.
6. UOE local-smoke counts if ignored local data was available.
7. Frontend/access smoke evidence path.
8. Any skipped verification and the concrete reason it was skipped.

## Stop Conditions

Stop and ask the user before proceeding if any of these occur:

1. Alembic shows multiple heads or a conflicting `20260426_0010` exists.
2. Implementing privacy-safe ingestion would require changing production data
   directly instead of code/config.
3. UOE chunk IDs must change to remove all internal use of `paper`.
4. UOE marks remain unreliable and the user wants to keep the marks filter
   exposed anyway.
5. Frontend/access smoke requires real user emails or credentials that are not
   already available in the local environment.
