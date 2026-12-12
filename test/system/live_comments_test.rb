# frozen_string_literal: true

require 'application_system_test_case'

class LiveCommentsTest < ApplicationSystemTestCase
  test 'opening a thread directly shows new comments and edits without a reload' do
    Octobox.config.stubs(:push_notifications).returns(true)
    user = create(:user)
    issue = create(:subject)
    notification = create(:notification, user: user, subject: issue)
    sign_in_as(user)
    visit notification_path(notification, q: 'state:open')

    assert_selector '.discussion-thread' do
      page.evaluate_script('!!App.comments && !App.cable.subscriptions.guarantor.pendingSubscriptions.includes(App.comments)')
    end
    comment = create(:comment, subject: issue, body: 'First draft')
    assert_selector "#comment-#{comment.id}", text: 'First draft'
    comment.update!(body: 'Edited draft')
    assert_selector "#comment-#{comment.id}", text: 'Edited draft', count: 1
  end
end
