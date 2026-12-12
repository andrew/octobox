# frozen_string_literal: true

require 'application_system_test_case'

class NotificationUpdatesTest < ApplicationSystemTestCase
  test 'closing an issue updates the Archivable count without an open thread' do
    Octobox.config.stubs(:push_notifications).returns(true)
    user = create(:user)
    issue = create(:subject)
    create(:notification, user: user, subject: issue)
    sign_in_as(user)

    search = find('.pinned_search', text: 'Archivable')
    search.assert_selector '.pinned-search-count', exact_text: '0'
    assert_no_selector '#notification-thread', visible: :all
    assert_selector 'body' do
      page.evaluate_script('App.cable.subscriptions.guarantor.pendingSubscriptions.length === 0 && App.cable.connection.isOpen()')
    end

    issue.update!(state: 'closed')
    search.assert_selector '.pinned-search-count', exact_text: '1'
  end
end
