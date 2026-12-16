Feature: The forms and the errors of the server's checks
  As a tester of the app
  I want a refused form to show each field's error and keep what was typed
  So that a person knows what to change

  @critical
  Scenario: An empty login form shows the error of each field
    Given I open "/login"
    When I send the form with "Sign in"
    Then the form should have been sent back to me
    And the fields should show these errors only:
      | field    | error                             |
      | Email    | The email field must be defined    |
      | Password | The password field must be defined |

  Scenario: A wrong password is refused with a one-time message
    When I log in with the email "editor@example.com" and the password "not-the-password"
    Then I should see the message "Invalid user credentials"
    And the field "Email" should still hold "editor@example.com"
    And I should not be logged in

  Scenario: The sign-up form refuses an address already taken
    Given I open "/signup"
    When I fill in "Email" with "administrator@example.com"
    And I fill in "Password" with "a-long-password-1"
    And I fill in "Confirm password" with "a-long-password-2"
    And I send the form with "Create account"
    Then the field "Email" should show the error "The email has already been taken"
    And the field "Confirm password" should show the error "must be the same"
