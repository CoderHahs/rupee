require "test_helper"

class Fork::PlaidItemsGateTest < ActionDispatch::IntegrationTest
  setup do
    sign_in users(:family_admin)
    Fork::PlaidItemLedgerEntry.delete_all
    Fork::PlaidItemBudget.stubs(:enforced?).returns(true)
  end

  def fill_ledger(count)
    count.times { |i| Fork::PlaidItemLedgerEntry.create!(plaid_id: "gate_#{i}", environment: "production") }
  end

  test "new opens Link at 9 Items once confirmed" do
    fill_ledger(9)
    Family.any_instance.expects(:get_link_token).returns("link-token")

    get new_plaid_item_url(accountable_type: "Depository", confirmed: 1)

    assert_response :success
    assert_no_match(/Plaid Item limit reached/, response.body)
  end

  test "new explains the budget at 10 Items and does not request a link token" do
    fill_ledger(10)
    Family.any_instance.expects(:get_link_token).never

    get new_plaid_item_url(accountable_type: "Depository")

    assert_response :success
    assert_match(/10 of 10 Plaid Items are used/, response.body)
  end

  test "new explains the budget at 11 Items" do
    fill_ledger(11)
    Family.any_instance.expects(:get_link_token).never

    get new_plaid_item_url

    assert_match(/Plaid Item limit reached/, response.body)
  end

  test "edit is never guarded" do
    fill_ledger(11)
    PlaidItem.any_instance.expects(:get_update_link_token).returns("update-token")

    get edit_plaid_item_url(plaid_items(:one))

    assert_response :success
  end

  test "edit with add_accounts clears the new accounts prompt" do
    item = plaid_items(:one)
    item.update!(new_accounts_available_at: Time.current)
    PlaidItem.any_instance.stubs(:get_update_link_token).returns("update-token")

    get edit_plaid_item_url(item, add_accounts: true)

    assert_nil item.reload.new_accounts_available_at
  end

  test "new asks to confirm before using an Item and offers update mode for connected banks" do
    fill_ledger(7)
    Family.any_instance.expects(:get_link_token).never

    get new_plaid_item_url(accountable_type: "CreditCard")

    assert_response :success
    assert_match(/3 of 10 Plaid Items are left/, response.body)
    assert_match(/Test Bank/, response.body)
    assert_match(edit_plaid_item_path(plaid_items(:one)), response.body)
    assert_match(/confirmed=1/, response.body)
    assert_match(/accountable_type=CreditCard/, response.body)
  end

  test "new opens Link without asking where the cap is not enforced" do
    Fork::PlaidItemBudget.stubs(:enforced?).returns(false)
    Family.any_instance.expects(:get_link_token).returns("link-token")

    get new_plaid_item_url(accountable_type: "Depository")

    assert_response :success
    assert_no_match(/Connect a new bank\?/, response.body)
  end

  test "new sends FORK_PLAID_WEBHOOK_URL to Plaid when it is set" do
    Family.any_instance.expects(:get_link_token).with { |args| args[:webhooks_url] == "https://rupee.example.ts.net:8443/webhooks/plaid" }.returns("link-token")

    with_env_overrides("FORK_PLAID_WEBHOOK_URL" => "https://rupee.example.ts.net:8443/webhooks/plaid") do
      get new_plaid_item_url(confirmed: 1)
    end

    assert_response :success
  end

  test "create refuses a duplicate of a connected login without exchanging the token" do
    item = plaid_items(:one)
    item.update_columns(institution_id: "ins_dup")
    plaid_accounts(:one).update_columns(mask: "0000")
    Family.any_instance.expects(:create_plaid_item!).never

    post plaid_items_url, params: { plaid_item: {
      public_token: "public-token",
      region: "us",
      metadata: { institution: { institution_id: "ins_dup", name: "Test Bank" }, accounts: [ { name: "Plaid Depository Account", mask: "0000" } ] }
    } }

    assert_redirected_to connections_path(duplicate: item.id)
    follow_redirect!
    assert_match(/Test Bank is already connected/, response.body)
  end

  test "create exchanges the token for a new login" do
    plaid_items(:one).update_columns(institution_id: "ins_dup")
    plaid_accounts(:one).update_columns(mask: "0000")
    Family.any_instance.expects(:create_plaid_item!).returns(plaid_items(:one))

    post plaid_items_url, params: { plaid_item: {
      public_token: "public-token",
      region: "us",
      metadata: { institution: { institution_id: "ins_dup", name: "Test Bank" }, accounts: [ { name: "Joint Checking", mask: "1234" } ] }
    } }

    assert_redirected_to accounts_path
  end
end
