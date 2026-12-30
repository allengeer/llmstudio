@chat @large-context @garden-coop
Feature: Chat preserves and analyzes large pasted project context
  Large pasted text is stored as a complete source artifact and analyzed across
  bounded context windows.

  Background:
    Given Chat mode is open in project "tests/fixtures/context_projects/chat/garden-coop"
    And the local model is configured to return source markers it receives

  Scenario: Preserve a large paste from its first marker to its tail marker
    Given a UTF-8 paste larger than 32 KiB starts with "BEGIN-🧭" and ends with "END-Ω"
    When I paste it into the Chat composer and ask for a summary of all sections
    Then the paste is stored as one complete attachment artifact
    And the artifact byte count and SHA-256 match the original UTF-8 paste
    And the analysis processes every source window
    And the response can report both "BEGIN-🧭" and "END-Ω"

  Scenario: Report incomplete coverage without presenting a complete summary
    Given the large garden schedule source has multiple analysis windows
    And one source window fails during analysis
    When Chat summarizes the attached schedule
    Then the response states that document analysis is incomplete
    And the response does not present a complete summary of that schedule
    And the response reports the processed and total window counts

  Scenario: Reject a source larger than the attachment limit before storing it
    Given a text file is larger than 32 MiB
    When I attach the file to Chat
    Then attachment ingestion reports the 32 MiB per-file limit
    And no artifact is stored for that file
