require 'test_helper'

class SearchParserTest < ActiveSupport::TestCase
  test 'only free text' do
    query = 'I only contain free text'
    search = SearchParser.new query
    assert_equal search.freetext, query
  end

  test 'after one option' do
    freetext = 'this is an example freetext'
    query = "option1: value #{freetext}"
    search = SearchParser.new query
    assert_equal search.freetext, freetext
  end

  test 'after one option ending with "' do
    freetext = 'this is an example freetext'
    query = "option1: \"a bigger value\" #{freetext}"
    search = SearchParser.new query
    assert_equal search.freetext, freetext
  end

  test 'after one option ending with \'' do
    freetext = 'this is an example freetext'
    query = "option1: \'a bigger value\' #{freetext}"
    search = SearchParser.new query
    assert_equal search.freetext, freetext
  end

  test 'with lots of ending and beginning spaces' do
    freetext = 'this is an example freetext'
    query = "option1: \'a bigger value\'     #{freetext}    "
    search = SearchParser.new query
    assert_equal search.freetext, freetext
  end

  test 'containing : but not as an operator' do
    freetext = 'this is an example with : freetext'
    query = "option1: \'a bigger value\' #{freetext}"
    search = SearchParser.new query
    assert_equal search.freetext, freetext
  end

  test 'before one option' do
    search = SearchParser.new 'fix bug repo:octobox/octobox'
    assert_equal 'fix bug', search.freetext
    assert_equal ['octobox/octobox'], search[:repo]
  end

  test 'before, between and after options' do
    search = SearchParser.new 'one inbox:true two state:open,closed three'
    assert_equal 'one two three', search.freetext
    assert_equal ['true'], search[:inbox]
    assert_equal ['open', 'closed'], search[:state]
  end

  test 'non-ascii text before an option' do
    search = SearchParser.new 'café señor label:"help wanted"'
    assert_equal 'café señor', search.freetext
    assert_equal ['help wanted'], search[:label]
  end

  test 'only one as string' do
    query = 'operator: value'
    search = SearchParser.new query
    assert_equal search[:operator], ['value']
  end

  test 'has one operator with \'' do
    query = 'operator: \'123 is lol\''
    search = SearchParser.new query
    assert_equal search[:operator], ['123 is lol']
  end

  test 'has one operator with "' do
    query = 'operator: "123 is lol"'
    search = SearchParser.new query
    assert_equal search[:operator], ['123 is lol']
  end

  test 'has multiple operators with "' do
    query = 'operator: "123 is lol" otheroperator: "12" operator: "other value"'
    search = SearchParser.new query
    assert_equal search[:operator], ['123 is lol', 'other value']
  end
   #
  test 'has multiple operators with \'' do
    query = 'operator: \'123 is lol\' otheroperator: \'12\' operator: \'other value\''
    search = SearchParser.new query
    assert_equal search[:operator], ['123 is lol', 'other value']
  end

  test 'has multiple operators with \' and "' do
    query = 'operator: \'123 is lol\' otheroperator: \'12\' operator: "other value"'
    search = SearchParser.new query
    assert_equal search[:operator], ["123 is lol", "other value"]
  end

  test 'has multiple operators with \' and " return as array' do
    query = 'operator: \'123 is lol\' otheroperator: \'12\' operator: "other value"'
    values = ['123 is lol', 'other value']
    search = SearchParser.new query
    assert_equal search[:operator], values
  end

  test 'explodes the comma' do
    query = 'user_id: 1,2,3,4'
    search = SearchParser.new query
    assert_equal search[:user_id], ['1','2','3','4']
  end

  test 'explodes the comma between quoted and unquoted values' do
    search = SearchParser.new 'label:"help wanted",bug,\'good first issue\' pagination'
    assert_equal ['help wanted', 'bug', 'good first issue'], search[:label]
    assert_equal 'pagination', search.freetext
  end

  test 'explodes the comma when a quoted value comes last' do
    search = SearchParser.new 'label:bug,"help wanted"'
    assert_equal ['bug', 'help wanted'], search[:label]
    assert_equal '', search.freetext
  end

  test 'keeps a comma inside quotes' do
    search = SearchParser.new 'label:"needs triage, later",bug'
    assert_equal ['needs triage, later', 'bug'], search[:label]
  end

  test 'ignores stray commas around values' do
    search = SearchParser.new 'label:,bug,,docs, state:open'
    assert_equal ['bug', 'docs'], search[:label]
    assert_equal ['open'], search[:state]
    assert_equal '', search.freetext
  end

  test 'allows - in prefix' do
    query = '-repo:octobox/octobox,foo/bar'
    search = SearchParser.new query
    assert_equal search[:'-repo'], ['octobox/octobox','foo/bar']
  end

  test 'allows : within quotes' do
    query = 'label: "kind: bug"'
    search = SearchParser.new query
    assert_equal ['kind: bug'], search[:'label']
  end

  test 'allows - within quotes' do
    query = 'label:"created-by: Next.js team"'
    search = SearchParser.new query
    assert_equal ['created-by: Next.js team'], search[:'label']
  end
  
  test 'gracefully handles empty argument' do
    query = 'inbox:true label:'
    search = SearchParser.new query
    assert_equal [], search[:'label']
  end
end
