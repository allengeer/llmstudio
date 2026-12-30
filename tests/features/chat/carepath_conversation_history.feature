@chat @conversation-history @carepath-intake
Feature: Chat history can be reopened within its project workspace
  Completed Chat conversations are durable, reopen with their exact turns, and
  remain scoped to the project where they were created.

  Background:
    Given Chat mode is open in project "tests/fixtures/context_projects/chat/carepath-intake"

  Scenario: Reopen the exact completed intake policy conversation
    Given I completed a Chat conversation containing "CEDAR-51"
    And I start a new Chat conversation
    When I open the earlier conversation from Recent Conversations
    Then its original user and assistant turns are restored in order
    And the restored conversation still contains "CEDAR-51"
    And the conversation mode is "chat"

  Scenario: Keep a new conversation separate from completed history
    Given I completed a Chat conversation about optional SMS consent
    When I start a new Chat conversation and ask a new question
    Then the current conversation contains only the new turns
    And the earlier SMS consent conversation remains available in Recent Conversations

  Scenario: Do not reopen another project workspace's conversation
    Given I completed a Chat conversation in the CarePath project
    When I try to open that conversation from the Museum Wayfinding project
    Then the conversation is unavailable in the Museum Wayfinding workspace
    And no CarePath conversation turns are added to the current Chat history

  Scenario: Preserve the system instructions and latest intent when context is trimmed
    Given the conversation has older turns that exceed the model context budget
    And the system instruction says "Use evidence and be concise"
    When I ask "Quote the latest policy conclusion"
    Then the context plan retains the system instruction as a whole turn
    And the context plan retains my latest request as a whole turn
    And any omitted history is reported without changing the latest request
