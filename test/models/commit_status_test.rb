# frozen_string_literal: true
require 'test_helper'

class CommitStatusTest < ActiveSupport::TestCase
  test 'uses the GraphQL endpoint of a GitHub Enterprise host' do
    client = Octokit::Client.new(api_endpoint: 'https://ghe.example/api/v3', access_token: 'token')
    body = { data: { repository: { object: { statusCheckRollup: { state: 'SUCCESS' } } } } }
    request = stub_request(:post, 'https://ghe.example/api/graphql')
      .to_return(body: body.to_json, headers: { 'Content-Type' => 'application/json' })

    assert_equal 'success', CommitStatus.fetch(client, 'octobox/octobox', 'a10867b14bb761a232cd80139fbd4c0d33264240')
    assert_requested request
  end
end
