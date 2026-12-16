Feature: The protections every page carries
  As a tester of the app
  I want the security token of its forms, its headers and its session cookie checked
  So that a change that weakens them fails a scenario

  Scenario: Every form that changes data carries a security token
    Given I open "/login"
    Then every form of the page should carry a security token

  Scenario: A form sent with an expired security token is refused
    Given I am a logged in user with the "editor" user
    And I open "/dashboard"
    When I send the form with "Log out" and an expired security token
    Then the form should have been sent back to me
    And I should see the message "Invalid or expired CSRF token"
    And I should be logged in

  Scenario: The pages carry the security headers and a safe session cookie
    Given I am a logged in user with the "administrator" user
    When I go to "/dashboard"
    Then the response header "x-frame-options" should contain the value "DENY"
    And the response header "x-content-type-options" should contain the value "nosniff"
    And the session cookie should be kept from scripts and sent over HTTPS only
