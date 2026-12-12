# frozen_string_literal: true

require 'application_system_test_case'

class NotificationSubscriptionTest < ApplicationSystemTestCase
  test 'navigating between the inbox and archive keeps one notification subscription' do
    Octobox.config.stubs(:push_notifications).returns(true)
    sign_in_as(create(:user))

    within '.flex-sidebar' do
      click_link 'Archive', exact: true
    end
    assert_selector '.flex-sidebar .active', text: 'Archive'
    within '.flex-sidebar' do
      click_link 'Inbox'
    end
    assert_selector '.flex-sidebar .active', text: 'Inbox'

    assert_equal 1, page.evaluate_script('App.cable.subscriptions.findAll(App.notifications.identifier).length')
  end
end
