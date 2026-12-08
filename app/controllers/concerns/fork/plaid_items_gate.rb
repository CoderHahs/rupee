# Prepended to PlaidItemsController (design §4.2).
#
# `new` is guarded by the Item budget: at the cap it renders the budget
# explanation instead of opening Link (R2.5). Below the cap, where the cap is
# enforced, it first asks the user to confirm, because every new Item uses a
# slot for good, and offers update mode for the banks already connected.
# `edit` is update mode, creates no Item and is never guarded (R2.6).
#
# `create` cannot refuse an Item for the budget: by then Link has finished.
# It does refuse a duplicate of a connected login, before the public token is
# exchanged, as Plaid recommends (Fork::PlaidDuplicateCheck).
module Fork::PlaidItemsGate
  def new
    return render_budget_exhausted if Fork::PlaidItemBudget.blocked?
    return render_link_confirmation if Fork::PlaidItemBudget.enforced? && params[:confirmed].blank?

    super
  end

  def edit
    # Choosing to add accounts answers the "new accounts available" prompt.
    @plaid_item.update!(new_accounts_available_at: nil) if params[:add_accounts] == "true" && @plaid_item.new_accounts_available_at
    super
  end

  def create
    duplicate = Fork::PlaidDuplicateCheck.existing_item(Current.family, params.dig(:plaid_item, :metadata))
    return redirect_to connections_path(duplicate: duplicate.id) if duplicate

    super
  end

  private
    def render_budget_exhausted
      @used = Fork::PlaidItemBudget.used
      @cap = Fork::PlaidItemBudget.cap
      render "fork/plaid_item_budgets/exhausted", layout: false
    end

    def render_link_confirmation
      @remaining = Fork::PlaidItemBudget.remaining
      @cap = Fork::PlaidItemBudget.cap
      @connected_items = Current.family.plaid_items.order(:name).select { |item| item.manageable_by?(Current.user) }
      render "fork/plaid_item_budgets/confirm", layout: false
    end

    # Plaid learns the webhook URL from each link token. Upstream builds it from
    # the request's host, which on a private tailnet is not reachable from the
    # internet, so FORK_PLAID_WEBHOOK_URL names the public route instead (§4.9).
    def plaid_us_webhooks_url
      ENV["FORK_PLAID_WEBHOOK_URL"].presence || super
    end
end
