# Finds the connected Item that a finished Link session duplicates, from the
# `onSuccess` metadata, before the public token is exchanged (design §4.2).
#
# Plaid's guidance (plaid.com/docs/link/duplicate-items) is to compare the
# institution and each account's name and mask with the user's Items, and not
# to exchange the token of a duplicate. A duplicate wastes one of the Trial
# plan's Items, and at some banks it breaks the existing connection.
#
# An Item matches when it is at the same institution and shares an account
# with the same name and mask. When Link reports no masks, the institution
# alone decides, which is Plaid's fallback for a single user. Items whose
# institution is not known yet (never synced) cannot match.
module Fork::PlaidDuplicateCheck
  module_function

  def existing_item(family, metadata)
    metadata = normalize(metadata)
    institution_id = metadata.dig("institution", "institution_id").presence
    return if institution_id.nil?

    candidates = family.plaid_items.where(institution_id: institution_id).includes(:plaid_accounts).to_a
    return if candidates.empty?

    incoming = Array(metadata["accounts"]).filter_map do |account|
      account = normalize(account)
      [ account["name"].to_s, account["mask"].to_s ] if account["mask"].present?
    end
    return candidates.first if incoming.empty?

    candidates.find do |item|
      item.plaid_accounts.any? { |account| account.mask.present? && incoming.include?([ account.name.to_s, account.mask.to_s ]) }
    end
  end

  def normalize(value)
    value = value.to_unsafe_h if value.respond_to?(:to_unsafe_h)
    value.is_a?(Hash) ? value.deep_stringify_keys : {}
  end
end
