class WebhooksController < ActionController::API

  def stripe
    payload = request.body.read
    sig_header = request.env["HTTP_STRIPE_SIGNATURE"]
    endpoint_secret = ENV["STRIPE_WEBHOOK_SECRET"]

    begin
      event = Stripe::Webhook.construct_event(payload, sig_header, endpoint_secret)
    rescue JSON::ParserError
      head :bad_request and return
    rescue Stripe::SignatureVerificationError
      head :bad_request and return
    end

    case event.type
    when "checkout.session.completed"
      handle_checkout_completed(event.data.object)
    when "customer.subscription.deleted"
      handle_subscription_cancelled(event.data.object)
    when "invoice.payment_failed"
      handle_payment_failed(event.data.object)
    end

    head :ok
  end

  private

  def handle_checkout_completed(session)
    user = User.find_by(id: session.metadata["user_id"])
    return unless user

    user.update!(
      plan: "pro",
      stripe_customer_id: session.customer
    )
  end

  def handle_subscription_cancelled(subscription)
    user = User.find_by(stripe_customer_id: subscription.customer)
    return unless user

    user.update!(plan: "free")
  end

  def handle_payment_failed(invoice)
    user = User.find_by(stripe_customer_id: invoice.customer)
    return unless user

    user.update!(plan: "free")
  end
end
