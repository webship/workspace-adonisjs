Feature: The AdonisJS plugin on the dashboard
  Once the plugin is activated and installed, the sites folders offer the AdonisJS builder, each
  AI folder lists the items of its kind the plugin ships, and Settings lists the plugin with
  what it ships.

  # Settings lists every plugin that was added; the package and what the plugin ships are on its own page.
  Scenario: Settings lists the plugin, and its own page names its package and what it ships
    Given I am on "/settings"
     Then I should see "AdonisJS"
     When I go to "/settings/plugin/adonisjs"
     Then I should see "@webship.co/workspace-adonisjs"
      And I should see "cmd-adonisjs-project.sh"
      And I should see "adonisjs-site-builder"

  Scenario: A sites folder offers the AdonisJS builder
    Given I am on "/dev"
     Then "option[value='cmd-adonisjs-project.sh']" should be attached

  # The AI folders are searched by name: with every plugin on, a folder lists more than one page of items.
  Scenario: The AI Agents folder lists the agents the plugin ships
    Given I am on "/ai-agents?q=adonisjs-"
     Then I should see "adonisjs-site-builder"
      And I should see "adonisjs-tester"

  Scenario: The AI Skills folder lists the skill the plugin ships
    Given I am on "/ai-skills?q=adonisjs-scenarios"
     Then I should see "adonisjs-scenarios"

  Scenario: The AI Commands folder lists the command the plugin ships
    Given I am on "/ai-commands?q=adonisjs-test"
     Then I should see "adonisjs-test"

  Scenario: The AI Prompts folder lists the prompts the plugin ships
    Given I am on "/ai-prompts?q=adonisjs-"
     Then I should see "adonisjs-build-and-test"
      And I should see "adonisjs-scenarios-for-a-page"
