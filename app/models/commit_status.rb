# frozen_string_literal: true

class CommitStatus
  QUERY = <<~GRAPHQL
    query($owner: String!, $name: String!, $sha: GitObjectID!) {
      repository(owner: $owner, name: $name) {
        object(oid: $sha) {
          ... on Commit { statusCheckRollup { state } }
        }
      }
    }
  GRAPHQL

  def self.fetch(client, repository, sha)
    commit = fetch_commit(client, repository, sha)
    return legacy_status(client, repository, sha) unless commit

    state = commit.statusCheckRollup&.state
    state == 'EXPECTED' ? 'pending' : state&.downcase
  end

  def self.fetch_commit(client, repository, sha)
    owner, name = repository.split('/', 2)
    endpoint = client.api_endpoint.sub(%r{/api/v3/$}, '/api/')
    # Octokit reserves the symbol :query for URL parameters.
    response = client.post("#{endpoint}graphql", 'query' => QUERY, 'variables' => { owner: owner, name: name, sha: sha })
    response.data&.repository&.object if response.errors.blank?
  rescue Octokit::ClientError
    nil
  end

  def self.legacy_status(client, repository, sha)
    status = client.combined_status(repository, sha)
    status.state unless status.state == 'pending' && status.statuses.empty?
  end
end
