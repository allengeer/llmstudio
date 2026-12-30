@chat @attachments @document-extraction @museum-wayfinding
Feature: Chat extracts readable text from supported documents
  Chat attachment ingestion stores extracted text with source metadata so the
  attached document can be used as context.

  Background:
    Given Chat mode is open in project "tests/fixtures/context_projects/chat/museum-wayfinding"
    And attachment fixtures are generated in an isolated temporary directory

  Scenario Outline: Extract text from Office documents
    Given a valid "<extension>" fixture contains marker "OFFICE-772"
    When I attach the fixture to Chat
    Then one complete attachment artifact is created
    And its extraction mode is "<extraction_mode>"
    And reading the artifact returns "OFFICE-772"
    And the original file hash is recorded in attachment metadata

    Examples:
      | extension | extraction_mode |
      | docx      | office-docx     |
      | xlsx      | office-xlsx     |
      | pptx      | office-pptx     |

  @requires-native-document-extractor
  Scenario: Read text from a scanned equipment label image in TIFF format
    Given the built-in macOS document extractor is available
    And I use fixture "tests/fixtures/attachments/scanned-label.tiff"
    When I attach the fixture to Chat
    Then the extraction mode is "tiff-ocr"
    And the extracted artifact contains "TRACK-583"
    And the extracted artifact contains "NORTH-17"

  @requires-native-document-extractor
  Scenario: Read page text from a PDF attachment
    Given a PDF fixture with page text "GALLERY-07" is available
    And the built-in macOS document extractor is available
    When I attach the PDF to Chat
    Then the extraction mode is "pdf-text-and-ocr"
    And the extracted artifact contains "GALLERY-07"
