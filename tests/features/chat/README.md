# Chat BDD feature files

These Gherkin files describe currently implemented Chat behaviors using the five Chat context projects under `tests/fixtures/context_projects/chat/`.

- `civic_access_attachments.feature` covers multiple attachments, removal from a request, and project-scoped artifacts.
- `museum_document_extraction.feature` covers DOCX, XLSX, PPTX, PDF, and TIFF text extraction. PDF/TIFF scenarios require the built macOS extractor.
- `garden_large_context.feature` covers large paste ingestion, full-window coverage, incomplete analysis, and the 32 MiB file limit.
- `carepath_conversation_history.feature` covers exact conversation reopen, new conversation separation, workspace isolation, and system/latest-intent retention during context trimming.
- `maker_library_attachment_boundaries.feature` covers UTF-8 integrity and unsupported image/audio/video binaries.

The scenarios target app and API behavior already represented by `tests/test_chat_features.py`, `tests/test_api.py`, `tests/test_document_ingest.py`, and the conversation store tests. BDD step definitions have not been added yet. Web fetching is omitted because it is currently an Agent tool, not a Chat attachment or reference feature.
