@chat @attachments @format-boundaries @maker-library
Feature: Chat reports supported and unsupported attachment formats accurately
  Readable text and OCR-capable TIFF sources can provide Chat context. Binary
  image, audio, and video sources are rejected by the current text-ingestion path.

  Background:
    Given Chat mode is open in project "tests/fixtures/context_projects/chat/maker-library"
    And each fixture uses synthetic content

  Scenario: Preserve Unicode text and exact attachment bytes
    Given "docs/design-spec.md" contains UTF-8 text with non-ASCII characters
    When I attach "docs/design-spec.md"
    Then one complete text artifact is created
    And the artifact size and SHA-256 match the original file
    And reading ranges from the artifact preserves valid UTF-8 content

  Scenario Outline: Reject binary media without creating an attachment artifact
    Given a synthetic binary fixture with extension ".<extension>"
    When I attach the fixture to Chat
    Then Chat reports the file type as unsupported for text extraction
    And no artifact is created for the fixture

    Examples:
      | extension |
      | png       |
      | wav       |
      | mp4       |

  Scenario: Explain the per-file size boundary
    Given a text fixture larger than 32 MiB
    When I attach the fixture to Chat
    Then Chat reports that attachments are limited to 32 MiB per original file
    And the fixture is not added to the attachment tray
