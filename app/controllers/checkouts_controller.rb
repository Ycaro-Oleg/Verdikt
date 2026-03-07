class CheckoutsController < ApplicationController
  before_action :authenticate_user!

  def create
    # Find or create Stripe customer
    if current_user.stripe_customer_id.blank?
      customer = Stripe::Customer.create(email: current_user.email)
      current_user.update!(stripe_customer_id: customer.id)
    end

    session = Stripe::Checkout::Session.create(
      customer: current_user.stripe_customer_id,
      mode: "subscription",
      line_items: [{
        price: ENV.fetch("STRIPE_PRO_PRICE_ID"),
        quantity: 1
      }],
      success_url: "#{root_url}dashboard?session_id={CHECKOUT_SESSION_ID}",
      cancel_url: "#{root_url}pricing",
      metadata: { user_id: current_user.id }
    )

    redirect_to session.url, allow_other_host: true
  end
end
