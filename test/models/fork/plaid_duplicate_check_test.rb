require "test_helper"

class Fork::PlaidDuplicateCheckTest < ActiveSupport::TestCase
  setup do
    @family = families(:dylan_family)
    @item = plaid_items(:one)
    @item.update_columns(institution_id: "ins_1")
    plaid_accounts(:one).update_columns(mask: "0000")
  end

  def metadata(institution_id: "ins_1", accounts: [ { name: "Plaid Depository Account", mask: "0000" } ])
    { institution: { institution_id: institution_id, name: "Test Bank" }, accounts: accounts }
  end

  test "matches an Item at the same institution with an account of the same name and mask" do
    assert_equal @item, Fork::PlaidDuplicateCheck.existing_item(@family, metadata)
  end

  test "accepts controller parameters" do
    params = ActionController::Parameters.new(metadata)

    assert_equal @item, Fork::PlaidDuplicateCheck.existing_item(@family, params)
  end

  test "a second login at the same institution with other accounts is not a duplicate" do
    assert_nil Fork::PlaidDuplicateCheck.existing_item(@family, metadata(accounts: [ { name: "Joint Checking", mask: "1234" } ]))
  end

  test "the same mask under another name is not a duplicate" do
    assert_nil Fork::PlaidDuplicateCheck.existing_item(@family, metadata(accounts: [ { name: "Savings", mask: "0000" } ]))
  end

  test "falls back to the institution when Link reports no masks" do
    assert_equal @item, Fork::PlaidDuplicateCheck.existing_item(@family, metadata(accounts: [ { name: "Checking", mask: nil } ]))
  end

  test "another institution is not a duplicate" do
    assert_nil Fork::PlaidDuplicateCheck.existing_item(@family, metadata(institution_id: "ins_2"))
  end

  test "another family's Item is not a duplicate" do
    assert_nil Fork::PlaidDuplicateCheck.existing_item(families(:empty), metadata)
  end

  test "missing metadata matches nothing" do
    assert_nil Fork::PlaidDuplicateCheck.existing_item(@family, nil)
    assert_nil Fork::PlaidDuplicateCheck.existing_item(@family, { accounts: [] })
  end
end
