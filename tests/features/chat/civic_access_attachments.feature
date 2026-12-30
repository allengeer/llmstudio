@chat @attachments @civic-access
Feature: Chat answers from attached Civic Access project sources
  Chat users can attach multiple readable project sources and ask for a summary
  grounded in those attachments.

  Background:
    Given Chat mode is open in project "tests/fixtures/context_projects/chat/civic-access"
    And the project contains "docs/research-notes.md" and "fixtures/observations.csv"
    And the model response is captured with the submitted attachment references

  Scenario: Summarize two attached sources with their source names preserved
    When I attach "docs/research-notes.md"
    And I attach "fixtures/observations.csv"
    And I ask "What is reported, and which observation is explicitly unverified?"
    Then the request contains two distinct complete attachment artifacts
    And the response has a section for each attached filename
    And the response distinguishes synthetic review notes from confirmed research
    And the response identifies observation "O-3" as unverified

  Scenario: Remove one attachment before sending a question
    Given I have attached "docs/research-notes.md" and "fixtures/observations.csv"
    When I remove "fixtures/observations.csv" from the attachment tray
    And I ask "Summarize the supplied research notes"
    Then only "docs/research-notes.md" is included in the submitted attachment references
    And the response does not claim to have read "fixtures/observations.csv"

  Scenario: Keep attachment artifacts scoped to the current project
    Given I have attached "docs/research-notes.md"
    When I request the attachment artifact from another project workspace
    Then the artifact is unavailable in that other workspace
